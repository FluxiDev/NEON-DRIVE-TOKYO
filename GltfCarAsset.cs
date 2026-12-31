using System.Buffers.Binary;
using System.IO;
using System.Numerics;
using System.Reflection;
using System.Text.Json;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Media.Media3D;
using Quaternion = System.Numerics.Quaternion;

namespace NeonDriveTokyo;

internal sealed record WheelMotion(AxisAngleRotation3D Spin, AxisAngleRotation3D Steering);

internal sealed class ImportedCar
{
    public required Model3DGroup Model { get; init; }
    public required IReadOnlyList<WheelMotion> Wheels { get; init; }
}

internal static class GltfCarAsset
{
    private static readonly string[] WheelNames = { "FRONT_LEFT", "FRONT_RIGHT", "REAR_LEFT", "REAR_RIGHT" };

    public static ImportedCar Load(CarDefinition car)
    {
        var resourceName = $"NeonDriveTokyo.Assets.Cars.{car.AssetFile}";
        using var resource = Assembly.GetExecutingAssembly().GetManifestResourceStream(resourceName)
            ?? throw new InvalidDataException($"Embedded vehicle asset not found: {resourceName}");
        using var buffer = new MemoryStream();
        resource.CopyTo(buffer);
        var bytes = buffer.ToArray();
        if (bytes.Length < 20 || BinaryPrimitives.ReadUInt32LittleEndian(bytes.AsSpan(0, 4)) != 0x46546C67)
            throw new InvalidDataException($"'{car.AssetFile}' is not a valid GLB file.");

        var jsonLength = BinaryPrimitives.ReadInt32LittleEndian(bytes.AsSpan(12, 4));
        if (jsonLength <= 0 || 20 + jsonLength + 8 > bytes.Length)
            throw new InvalidDataException($"'{car.AssetFile}' has an invalid GLB header.");
        using var document = JsonDocument.Parse(bytes.AsMemory(20, jsonLength));
        var binaryChunkHeader = 20 + jsonLength;
        var binaryLength = BinaryPrimitives.ReadInt32LittleEndian(bytes.AsSpan(binaryChunkHeader, 4));
        if (binaryLength < 0 || binaryChunkHeader + 8 + binaryLength > bytes.Length)
            throw new InvalidDataException($"'{car.AssetFile}' has an invalid binary chunk.");
        var binary = bytes.AsMemory(binaryChunkHeader + 8, binaryLength);

        var root = document.RootElement;
        var bufferViews = root.GetProperty("bufferViews");
        var accessors = root.GetProperty("accessors");
        var meshDefinitions = root.GetProperty("meshes");
        var nodes = root.GetProperty("nodes");
        var materialInfo = ReadMaterials(root, bufferViews, binary, car.Finish);
        var alternatePaintIndex = -1;
        if (car.Finish != CarFinish.Factory)
        {
            alternatePaintIndex = materialInfo.Length;
            var alternate = car.Finish == CarFinish.Sakura ? Color.FromRgb(64, 28, 55) : Color.FromRgb(21, 35, 62);
            var factor = new Vector4(alternate.ScR, alternate.ScG, alternate.ScB, 1);
            var paint = MakeMaterial(alternate, 0.62, 0.22, 1, null, factor, null);
            Array.Resize(ref materialInfo, materialInfo.Length + 1);
            materialInfo[alternatePaintIndex] = new MaterialInfo(paint, UvTransform.Identity);
        }
        var materials = materialInfo.Select(x => x.Material).ToArray();
        var defaultMaterial = MakeMaterial(Color.FromRgb(175, 187, 200), 0.1, 0.7, 1, null, Vector4.One, null);

        var chassis = new Model3DGroup();
        var assemblies = new Dictionary<string, WheelAssembly>(StringComparer.Ordinal);
        var centers = FindWheelCenters(nodes);
        foreach (var wheelName in WheelNames)
        {
            if (!centers.TryGetValue(wheelName, out var center))
                throw new InvalidDataException($"'{car.AssetFile}' is missing the {wheelName} wheel hub.");

            var spin = new AxisAngleRotation3D(new Vector3D(0, 0, 1), 0);
            var steering = new AxisAngleRotation3D(new Vector3D(0, 1, 0), 0);
            var rolling = new Model3DGroup { Transform = PivotTransform(center, spin) };
            var fixedParts = new Model3DGroup();
            var steeringAssembly = new Model3DGroup { Transform = PivotTransform(center, steering) };
            steeringAssembly.Children.Add(rolling);
            steeringAssembly.Children.Add(fixedParts);
            chassis.Children.Add(steeringAssembly);
            assemblies.Add(wheelName, new WheelAssembly(rolling, fixedParts, spin, steering));
        }

        var surfaces = new Dictionary<SurfaceKey, MeshGeometry3D>();
        var sceneIndex = GetInt(root, "scene", 0);
        var scenes = root.GetProperty("scenes");
        var sceneRoots = scenes[sceneIndex].GetProperty("nodes");
        foreach (var rootNode in sceneRoots.EnumerateArray())
            VisitNode(rootNode.GetInt32(), Matrix4x4.Identity);

        foreach (var entry in surfaces)
        {
            var material = entry.Key.Material >= 0 && entry.Key.Material < materials.Length
                ? materials[entry.Key.Material]
                : defaultMaterial;
            var model = new GeometryModel3D(entry.Value, material) { BackMaterial = material };
            switch (entry.Key.WheelLayer)
            {
                case WheelLayer.Rolling:
                    assemblies[entry.Key.WheelName!].Rolling.Children.Add(model);
                    break;
                case WheelLayer.Fixed:
                    assemblies[entry.Key.WheelName!].Fixed.Children.Add(model);
                    break;
                default:
                    chassis.Children.Add(model);
                    break;
            }
        }

        return new ImportedCar
        {
            Model = chassis,
            Wheels = assemblies.Values.Select(x => new WheelMotion(x.Spin, x.Steering)).ToArray()
        };

        void VisitNode(int nodeIndex, Matrix4x4 parent)
        {
            var node = nodes[nodeIndex];
            var world = GetNodeTransform(node) * parent;
            if (node.TryGetProperty("mesh", out var meshIndexValue))
            {
                var name = NormalizeWheelName(node.TryGetProperty("name", out var nameValue) ? nameValue.GetString() ?? string.Empty : string.Empty);
                var (wheelName, layer) = ClassifyWheelPart(name);
                var mesh = meshDefinitions[meshIndexValue.GetInt32()];
                foreach (var primitive in mesh.GetProperty("primitives").EnumerateArray())
                {
                    if (GetInt(primitive, "mode", 4) != 4) continue;
                    var attributes = primitive.GetProperty("attributes");
                    if (!attributes.TryGetProperty("POSITION", out var positionAccessor)) continue;
                    var positions = ReadVector3(accessors[positionAccessor.GetInt32()], bufferViews, binary);
                    if (positions.Length == 0) continue;

                    var materialIndex = GetInt(primitive, "material", -1);
                    if (alternatePaintIndex >= 0 && materialIndex >= 0 && materialIndex < alternatePaintIndex &&
                        (name.StartsWith("HOOD__REPLACEABLE_PANEL", StringComparison.Ordinal) ||
                         name.StartsWith("ROOF__CROWN_PANEL", StringComparison.Ordinal)) &&
                        root.GetProperty("materials")[materialIndex].GetProperty("name").GetString() is string materialName &&
                        materialName.EndsWith("__BODY", StringComparison.Ordinal))
                        materialIndex = alternatePaintIndex;
                    var uvTransform = materialIndex >= 0 && materialIndex < materialInfo.Length
                        ? materialInfo[materialIndex].UvTransform
                        : UvTransform.Identity;
                    var hasNormals = attributes.TryGetProperty("NORMAL", out var normalAccessor);
                    var normals = hasNormals ? ReadVector3(accessors[normalAccessor.GetInt32()], bufferViews, binary) : Array.Empty<Vector3>();
                    var hasUvs = attributes.TryGetProperty("TEXCOORD_0", out var uvAccessor);
                    var uvs = hasUvs ? ReadVector2(accessors[uvAccessor.GetInt32()], bufferViews, binary) : Array.Empty<Vector2>();
                    var indices = primitive.TryGetProperty("indices", out var indexAccessor)
                        ? ReadIndices(accessors[indexAccessor.GetInt32()], bufferViews, binary)
                        : Enumerable.Range(0, positions.Length).ToArray();

                    var key = new SurfaceKey(wheelName, layer, materialIndex);
                    if (!surfaces.TryGetValue(key, out var target))
                    {
                        target = new MeshGeometry3D();
                        surfaces.Add(key, target);
                    }

                    var normalMatrix = Matrix4x4.Invert(world, out var inverse) ? Matrix4x4.Transpose(inverse) : Matrix4x4.Identity;
                    var vertexOffset = target.Positions.Count;
                    for (var i = 0; i < positions.Length; i++)
                    {
                        var p = Vector3.Transform(positions[i], world);
                        target.Positions.Add(new Point3D(p.X, p.Y, p.Z));

                        if (i < normals.Length)
                        {
                            var n = Vector3.TransformNormal(normals[i], normalMatrix);
                            if (n.LengthSquared() > 0.000001f) n = Vector3.Normalize(n);
                            target.Normals.Add(new Vector3D(n.X, n.Y, n.Z));
                        }

                        if (hasUvs && i < uvs.Length)
                        {
                            var uv = uvTransform.Apply(uvs[i]);
                            target.TextureCoordinates.Add(new System.Windows.Point(uv.X, uv.Y));
                        }
                    }

                    for (var i = 0; i + 2 < indices.Length; i += 3)
                    {
                        target.TriangleIndices.Add(vertexOffset + indices[i]);
                        target.TriangleIndices.Add(vertexOffset + indices[i + 1]);
                        target.TriangleIndices.Add(vertexOffset + indices[i + 2]);
                    }
                }
            }

            if (node.TryGetProperty("children", out var children))
                foreach (var child in children.EnumerateArray()) VisitNode(child.GetInt32(), world);
        }
    }

    private static MaterialInfo[] ReadMaterials(JsonElement root, JsonElement bufferViews, ReadOnlyMemory<byte> binary, CarFinish finish)
    {
        var images = new List<BitmapSource?>();
        if (root.TryGetProperty("images", out var imageArray))
        {
            foreach (var image in imageArray.EnumerateArray())
            {
                if (!image.TryGetProperty("bufferView", out var viewIndex))
                {
                    images.Add(null);
                    continue;
                }

                var view = bufferViews[viewIndex.GetInt32()];
                var offset = GetInt(view, "byteOffset", 0);
                var length = GetInt(view, "byteLength", 0);
                if (offset < 0 || length <= 0 || offset + length > binary.Length)
                {
                    images.Add(null);
                    continue;
                }

                try
                {
                    var bitmap = new BitmapImage();
                    using var stream = new MemoryStream(binary.Slice(offset, length).ToArray());
                    bitmap.BeginInit();
                    bitmap.CacheOption = BitmapCacheOption.OnLoad;
                    bitmap.StreamSource = stream;
                    bitmap.EndInit();
                    bitmap.Freeze();
                    images.Add(bitmap);
                }
                catch (NotSupportedException)
                {
                    images.Add(null);
                }
            }
        }

        var textureImages = new List<int>();
        if (root.TryGetProperty("textures", out var textureArray))
            foreach (var texture in textureArray.EnumerateArray()) textureImages.Add(GetInt(texture, "source", -1));

        var result = new List<MaterialInfo>();
        if (!root.TryGetProperty("materials", out var materials)) return Array.Empty<MaterialInfo>();
        foreach (var definition in materials.EnumerateArray())
        {
            var pbr = definition.TryGetProperty("pbrMetallicRoughness", out var pbrValue) ? pbrValue : default;
            var factor = ReadVector4(pbr, "baseColorFactor", new Vector4(1, 1, 1, 1));
            var metallic = GetFloat(pbr, "metallicFactor", 1);
            var roughness = GetFloat(pbr, "roughnessFactor", 1);
            var name = definition.TryGetProperty("name", out var nameValue) ? nameValue.GetString() ?? string.Empty : string.Empty;
            var specialColor = SpecialColor(finish, name);
            if (specialColor is Color color)
            {
                factor = new Vector4(color.ScR, color.ScG, color.ScB, 1);
                if (name.EndsWith("__BODY", StringComparison.Ordinal))
                {
                    metallic = 0.62f;
                    roughness = 0.22f;
                }
            }
            var uvTransform = UvTransform.Identity;
            BitmapSource? bitmap = null;

            if (pbr.ValueKind == JsonValueKind.Object && pbr.TryGetProperty("baseColorTexture", out var baseTexture))
            {
                var textureIndex = GetInt(baseTexture, "index", -1);
                if (textureIndex >= 0 && textureIndex < textureImages.Count)
                {
                    var imageIndex = textureImages[textureIndex];
                    if (imageIndex >= 0 && imageIndex < images.Count) bitmap = images[imageIndex];
                }

                if (baseTexture.TryGetProperty("extensions", out var textureExtensions) &&
                    textureExtensions.TryGetProperty("KHR_texture_transform", out var transform))
                {
                    var offset = ReadVector2(transform, "offset", Vector2.Zero);
                    var scale = ReadVector2(transform, "scale", Vector2.One);
                    var rotation = GetFloat(transform, "rotation", 0);
                    uvTransform = new UvTransform(offset, scale, rotation);
                }
            }

            var baseColor = Color.FromScRgb(
                Math.Clamp(factor.W, 0, 1), Math.Clamp(factor.X, 0, 1),
                Math.Clamp(factor.Y, 0, 1), Math.Clamp(factor.Z, 0, 1));
            var emissiveFactor = ReadVector3(definition, "emissiveFactor", Vector3.Zero);
            var emissiveStrength = 1f;
            if (definition.TryGetProperty("extensions", out var materialExtensions) &&
                materialExtensions.TryGetProperty("KHR_materials_emissive_strength", out var strengthExtension))
                emissiveStrength = GetFloat(strengthExtension, "emissiveStrength", 1);
            Color? emissive = emissiveFactor.LengthSquared() > 0
                ? Color.FromScRgb(1, Math.Clamp(emissiveFactor.X * emissiveStrength, 0, 1),
                    Math.Clamp(emissiveFactor.Y * emissiveStrength, 0, 1), Math.Clamp(emissiveFactor.Z * emissiveStrength, 0, 1))
                : null;
            var material = MakeMaterial(baseColor, metallic, roughness, factor.W, bitmap, factor, emissive);
            result.Add(new MaterialInfo(material, uvTransform));
        }
        return result.ToArray();
    }

    private static Color? SpecialColor(CarFinish finish, string name)
    {
        if (finish == CarFinish.Factory) return null;
        var sakura = finish == CarFinish.Sakura;
        if (name.EndsWith("__BODY", StringComparison.Ordinal))
            return sakura ? Color.FromRgb(217, 76, 133) : Color.FromRgb(8, 127, 147);
        if (name.EndsWith("__ACCENT", StringComparison.Ordinal) || name.EndsWith("__STITCH", StringComparison.Ordinal))
            return sakura ? Color.FromRgb(246, 199, 121) : Color.FromRgb(147, 114, 255);
        if (name.EndsWith("__CALIPER", StringComparison.Ordinal))
            return sakura ? Color.FromRgb(246, 199, 121) : Color.FromRgb(147, 114, 255);
        return null;
    }

    private static Material MakeMaterial(Color baseColor, double metallic, double roughness, double alpha, BitmapSource? bitmap, Vector4 factor, Color? emissive)
    {
        Brush diffuseBrush;
        if (bitmap is not null)
        {
            diffuseBrush = new ImageBrush(bitmap)
            {
                Opacity = Math.Clamp(alpha, 0, 1),
                Stretch = Stretch.Fill,
                TileMode = TileMode.Tile,
                Viewport = new System.Windows.Rect(0, 0, 1, 1),
                ViewportUnits = BrushMappingMode.RelativeToBoundingBox
            };
        }
        else diffuseBrush = new SolidColorBrush(baseColor);

        var group = new MaterialGroup();
        group.Children.Add(new DiffuseMaterial(diffuseBrush));
        if (metallic > 0.02 || roughness < 0.72)
        {
            var strength = Math.Clamp(0.08 + metallic * 0.72, 0.08, 0.9);
            var specular = Color.FromScRgb(1,
                Math.Clamp(factor.X * (float)strength, 0, 1),
                Math.Clamp(factor.Y * (float)strength, 0, 1),
                Math.Clamp(factor.Z * (float)strength, 0, 1));
            group.Children.Add(new SpecularMaterial(new SolidColorBrush(specular), Math.Clamp((1 - roughness) * 112, 6, 112)));
        }

        if (emissive is not null) group.Children.Add(new EmissiveMaterial(new SolidColorBrush(emissive.Value)));
        return group;
    }

    private static Dictionary<string, Vector3> FindWheelCenters(JsonElement nodes)
    {
        var result = new Dictionary<string, Vector3>(StringComparer.Ordinal);
        var children = new HashSet<int>();
        foreach (var node in nodes.EnumerateArray())
            if (node.TryGetProperty("children", out var list))
                foreach (var child in list.EnumerateArray()) children.Add(child.GetInt32());
        for (var index = 0; index < nodes.GetArrayLength(); index++)
            if (!children.Contains(index)) Visit(index, Matrix4x4.Identity);
        return result;

        void Visit(int index, Matrix4x4 parent)
        {
            var node = nodes[index];
            var world = GetNodeTransform(node) * parent;
            var name = NormalizeWheelName(node.TryGetProperty("name", out var value) ? value.GetString() ?? string.Empty : string.Empty);
            if (name.Contains("__10_SPOKE_HUB", StringComparison.Ordinal))
            {
                foreach (var wheel in WheelNames)
                    if (name.StartsWith(wheel + "__", StringComparison.Ordinal))
                        result[wheel] = Vector3.Transform(Vector3.Zero, world);
            }
            if (node.TryGetProperty("children", out var list))
                foreach (var child in list.EnumerateArray()) Visit(child.GetInt32(), world);
        }
    }

    private static string NormalizeWheelName(string name)
    {
        foreach (var wheel in WheelNames)
        {
            if (name.StartsWith(wheel + "__", StringComparison.Ordinal)) return name;
            var index = name.IndexOf("__" + wheel + "__", StringComparison.Ordinal);
            if (index >= 0) return name[(index + 2)..];
        }
        return name;
    }

    private static (string? WheelName, WheelLayer Layer) ClassifyWheelPart(string name)
    {
        foreach (var wheel in WheelNames)
        {
            if (!name.StartsWith(wheel + "__", StringComparison.Ordinal)) continue;
            var fixedPart = name.Contains("CALIPER", StringComparison.OrdinalIgnoreCase) ||
                            name.Contains("WHEEL_WELL", StringComparison.OrdinalIgnoreCase);
            return (wheel, fixedPart ? WheelLayer.Fixed : WheelLayer.Rolling);
        }
        return (null, WheelLayer.Body);
    }

    private static Transform3D PivotTransform(Vector3 center, AxisAngleRotation3D rotation)
    {
        var transform = new Transform3DGroup();
        transform.Children.Add(new TranslateTransform3D(-center.X, -center.Y, -center.Z));
        transform.Children.Add(new RotateTransform3D(rotation));
        transform.Children.Add(new TranslateTransform3D(center.X, center.Y, center.Z));
        return transform;
    }

    private static Vector3[] ReadVector3(JsonElement accessor, JsonElement views, ReadOnlyMemory<byte> binary)
    {
        var count = GetInt(accessor, "count", 0);
        var values = new Vector3[count];
        ReadAttribute(accessor, views, binary, 3, (i, a, b, c) => values[i] = new Vector3(a, b, c));
        return values;
    }

    private static Vector2[] ReadVector2(JsonElement accessor, JsonElement views, ReadOnlyMemory<byte> binary)
    {
        var count = GetInt(accessor, "count", 0);
        var values = new Vector2[count];
        ReadAttribute(accessor, views, binary, 2, (i, a, b, _) => values[i] = new Vector2(a, b));
        return values;
    }

    private static void ReadAttribute(JsonElement accessor, JsonElement views, ReadOnlyMemory<byte> binary, int components, Action<int, float, float, float> assign)
    {
        if (GetInt(accessor, "componentType", 0) != 5126) throw new InvalidDataException("Only float GLB vertex attributes are supported.");
        var count = GetInt(accessor, "count", 0);
        var view = views[GetInt(accessor, "bufferView", -1)];
        var offset = GetInt(view, "byteOffset", 0) + GetInt(accessor, "byteOffset", 0);
        var stride = GetInt(view, "byteStride", components * 4);
        if (offset < 0 || count < 0 || stride < components * 4 || offset + (long)Math.Max(0, count - 1) * stride + components * 4 > binary.Length)
            throw new InvalidDataException("A GLB vertex accessor points outside its binary buffer.");

        var span = binary.Span;
        for (var i = 0; i < count; i++)
        {
            var item = offset + i * stride;
            var a = BitConverter.ToSingle(span.Slice(item, 4));
            var b = BitConverter.ToSingle(span.Slice(item + 4, 4));
            var c = components > 2 ? BitConverter.ToSingle(span.Slice(item + 8, 4)) : 0;
            assign(i, a, b, c);
        }
    }

    private static int[] ReadIndices(JsonElement accessor, JsonElement views, ReadOnlyMemory<byte> binary)
    {
        var count = GetInt(accessor, "count", 0);
        var componentType = GetInt(accessor, "componentType", 0);
        var size = componentType switch { 5121 => 1, 5123 => 2, 5125 => 4, _ => throw new InvalidDataException("Unsupported GLB index format.") };
        var view = views[GetInt(accessor, "bufferView", -1)];
        var offset = GetInt(view, "byteOffset", 0) + GetInt(accessor, "byteOffset", 0);
        var stride = GetInt(view, "byteStride", size);
        if (offset < 0 || stride < size || offset + (long)Math.Max(0, count - 1) * stride + size > binary.Length)
            throw new InvalidDataException("A GLB index accessor points outside its binary buffer.");

        var indices = new int[count];
        var span = binary.Span;
        for (var i = 0; i < count; i++)
        {
            var item = offset + i * stride;
            indices[i] = componentType switch
            {
                5121 => span[item],
                5123 => BinaryPrimitives.ReadUInt16LittleEndian(span.Slice(item, 2)),
                5125 => checked((int)BinaryPrimitives.ReadUInt32LittleEndian(span.Slice(item, 4))),
                _ => 0
            };
        }
        return indices;
    }

    private static Matrix4x4 GetNodeTransform(JsonElement node)
    {
        if (node.TryGetProperty("matrix", out var matrix))
        {
            var m = matrix.EnumerateArray().Select(x => x.GetSingle()).ToArray();
            if (m.Length != 16) throw new InvalidDataException("Invalid GLB node matrix.");
            return new Matrix4x4(m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7],
                m[8], m[9], m[10], m[11], m[12], m[13], m[14], m[15]);
        }

        var translation = ReadVector3(node, "translation", Vector3.Zero);
        var scale = ReadVector3(node, "scale", Vector3.One);
        var rotation = Quaternion.Identity;
        if (node.TryGetProperty("rotation", out var rotationArray))
        {
            var q = rotationArray.EnumerateArray().Select(x => x.GetSingle()).ToArray();
            if (q.Length == 4) rotation = Quaternion.Normalize(new Quaternion(q[0], q[1], q[2], q[3]));
        }
        return Matrix4x4.CreateScale(scale) * Matrix4x4.CreateFromQuaternion(rotation) * Matrix4x4.CreateTranslation(translation);
    }

    private static Vector3 ReadVector3(JsonElement item, string property, Vector3 fallback)
    {
        if (!item.TryGetProperty(property, out var array)) return fallback;
        var values = array.EnumerateArray().Select(x => x.GetSingle()).ToArray();
        return values.Length == 3 ? new Vector3(values[0], values[1], values[2]) : fallback;
    }

    private static Vector2 ReadVector2(JsonElement item, string property, Vector2 fallback)
    {
        if (!item.TryGetProperty(property, out var array)) return fallback;
        var values = array.EnumerateArray().Select(x => x.GetSingle()).ToArray();
        return values.Length == 2 ? new Vector2(values[0], values[1]) : fallback;
    }

    private static Vector4 ReadVector4(JsonElement item, string property, Vector4 fallback)
    {
        if (!item.TryGetProperty(property, out var array)) return fallback;
        var values = array.EnumerateArray().Select(x => x.GetSingle()).ToArray();
        return values.Length == 4 ? new Vector4(values[0], values[1], values[2], values[3]) : fallback;
    }

    private static int GetInt(JsonElement item, string property, int fallback) =>
        item.ValueKind == JsonValueKind.Object && item.TryGetProperty(property, out var value) && value.TryGetInt32(out var number) ? number : fallback;

    private static float GetFloat(JsonElement item, string property, float fallback) =>
        item.ValueKind == JsonValueKind.Object && item.TryGetProperty(property, out var value) && value.TryGetSingle(out var number) ? number : fallback;

    private sealed record MaterialInfo(Material Material, UvTransform UvTransform);
    private sealed record WheelAssembly(Model3DGroup Rolling, Model3DGroup Fixed, AxisAngleRotation3D Spin, AxisAngleRotation3D Steering);
    private readonly record struct SurfaceKey(string? WheelName, WheelLayer WheelLayer, int Material);
    private enum WheelLayer { Body, Rolling, Fixed }

    private readonly record struct UvTransform(Vector2 Offset, Vector2 Scale, float Rotation)
    {
        public static UvTransform Identity => new(Vector2.Zero, Vector2.One, 0);

        public Vector2 Apply(Vector2 uv)
        {
            var x = uv.X * Scale.X;
            var y = uv.Y * Scale.Y;
            var cos = MathF.Cos(Rotation);
            var sin = MathF.Sin(Rotation);
            return new Vector2(x * cos - y * sin + Offset.X, x * sin + y * cos + Offset.Y);
        }
    }
}
