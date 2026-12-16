using System.Windows.Media;
using System.Windows.Media.Media3D;
using System.Windows.Controls;

namespace NeonDriveTokyo;

internal sealed class Scene3D
{
    private static readonly MeshGeometry3D UnitCube = MakeCube();
    private readonly ModelVisual3D cityVisual = new();
    private readonly ModelVisual3D carVisual = new();
    private readonly Model3DGroup carModel = new();
    private readonly List<AxisAngleRotation3D> wheelRotations = new();
    private readonly List<AxisAngleRotation3D> wheelSteering = new();
    private readonly List<(double X, double Z, double Speed, double Phase)> traffic = new();
    private readonly List<ModelVisual3D> trafficVisuals = new();
    private GameSettings settings = new();
    private Model3DGroup city = new();
    private double carX;
    private double carZ;
    private double carHeading;
    private double carSpeed;

    public PerspectiveCamera Camera { get; } = new()
    {
        FieldOfView = 63,
        Position = new Point3D(0, 7, -15),
        LookDirection = new Vector3D(0, -4, 25),
        UpDirection = new Vector3D(0, 1, 0),
        NearPlaneDistance = 0.1,
        FarPlaneDistance = 900
    };

    public ModelVisual3D CarVisual => carVisual;

    public Scene3D(Viewport3D viewport)
    {
        viewport.Camera = Camera;
        cityVisual.Content = city;
        carVisual.Content = carModel;
        viewport.Children.Add(cityVisual);
        viewport.Children.Add(carVisual);
    }

    public void Rebuild(GameSettings nextSettings, int selectedCar)
    {
        settings = nextSettings;
        cityVisual.Children.Clear();
        city = new Model3DGroup();
        wheelRotations.Clear();
        wheelSteering.Clear();
        city.Children.Add(new AmbientLight(settings.TimeOfDay == "Day"
            ? Color.FromRgb(154, 171, 187)
            : settings.TimeOfDay == "Sunset" ? Color.FromRgb(64, 46, 75) : Color.FromRgb(30, 39, 61)));
        city.Children.Add(new DirectionalLight(settings.TimeOfDay == "Day"
            ? Color.FromRgb(255, 249, 235)
            : settings.TimeOfDay == "Sunset" ? Color.FromRgb(255, 166, 112) : Color.FromRgb(118, 144, 210),
            new Vector3D(-0.48, -1, 0.28)));
        if (settings.TimeOfDay == "Day") AddDaySun();

        BuildStreet();
        BuildBuildings();
        BuildStreetFurniture();
        BuildTraffic();
        cityVisual.Content = city;
        carVisual.Content = BuildCar(selectedCar);
        Update(carX, carZ, carHeading, carSpeed, 0, 0);
    }

    public void Update(double x, double z, double heading, double speed, double steering, double dt)
    {
        carX = x;
        carZ = z;
        carHeading = heading;
        carSpeed = speed;
        var transform = new Transform3DGroup();
        transform.Children.Add(new RotateTransform3D(new AxisAngleRotation3D(new Vector3D(0, 1, 0), heading * 180 / Math.PI)));
        transform.Children.Add(new TranslateTransform3D(x, 0, z));
        carVisual.Transform = transform;

        var spin = speed * dt * 155;
        foreach (var rotation in wheelRotations) rotation.Angle += spin;
        foreach (var rotation in wheelSteering) rotation.Angle = steering * 23;

        var forwardX = Math.Sin(heading);
        var forwardZ = Math.Cos(heading);
        var chase = settings.Camera == "Chase";
        var distance = chase ? 13.5 : 2.8;
        var height = chase ? 6.8 : 1.28;
        var lookHeight = chase ? 1.1 : 1.15;
        Camera.Position = new Point3D(x - forwardX * distance, height, z - forwardZ * distance);
        Camera.LookDirection = new Vector3D(forwardX * (chase ? 32 : 46), -height + lookHeight, forwardZ * (chase ? 32 : 46));

        for (var i = 0; i < traffic.Count; i++)
        {
            var (tx, tz, trafficSpeed, phase) = traffic[i];
            tz += dt * trafficSpeed;
            if (tz > carZ + 880) tz = carZ - 880 + phase;
            traffic[i] = (tx, tz, trafficSpeed, phase);
            var trafficTransform = new Transform3DGroup();
            trafficTransform.Children.Add(new TranslateTransform3D(tx, 0, tz));
            trafficVisuals[i].Transform = trafficTransform;
        }
    }

    public IReadOnlyList<(double X, double Z, double Speed, double Phase)> Traffic => traffic;

    private void BuildStreet()
    {
        var day = settings.TimeOfDay == "Day";
        var asphalt = MakeMaterial(day ? Color.FromRgb(62, 70, 76) : Color.FromRgb(28, 35, 48), false, day ? 0.24 : 0.42);
        var wet = MakeMaterial(day ? Color.FromRgb(66, 79, 91) : Color.FromRgb(39, 50, 67), false, settings.Rain ? 0.98 : 0.28);
        AddBox(city, 0, -0.5, 0, 17, 1, 1900, settings.Rain ? wet : asphalt);
        var pavement = MakeMaterial(day ? Color.FromRgb(170, 174, 169) : Color.FromRgb(91, 98, 111), false, day ? 0.28 : 0.2);
        AddBox(city, -9.5, -0.18, 0, 2, 0.35, 1900, pavement);
        AddBox(city, 9.5, -0.18, 0, 2, 0.35, 1900, pavement);
        AddBox(city, 0, -1.3, 0, 240, 1.2, 1900, MakeMaterial(day ? Color.FromRgb(108, 139, 128) : Color.FromRgb(17, 29, 42)));

        var lane = MakeMaterial(day ? Color.FromRgb(236, 229, 203) : Color.FromRgb(181, 190, 195), !day);
        for (var z = -920; z <= 920; z += 22)
        {
            AddBox(city, 0, 0.012, z, 0.12, 0.025, 8.5, lane);
            AddBox(city, -4.25, 0.012, z, 0.08, 0.025, 6, lane);
            AddBox(city, 4.25, 0.012, z, 0.08, 0.025, 6, lane);
        }

        var crosswalk = MakeMaterial(day ? Color.FromRgb(237, 237, 229) : Color.FromRgb(214, 218, 223), !day);
        for (var z = -800; z <= 800; z += 160)
        {
            AddBox(city, 0, 0.022, z, 17, 0.02, 0.35, asphalt);
            for (var x = -7.5; x <= 7.5; x += 2.5)
                AddBox(city, x, 0.035, z + 6, 1.25, 0.025, 2.6, crosswalk);
        }

        var rail = MakeMaterial(Color.FromRgb(43, 61, 81), false, 0.45);
        AddBox(city, -10.6, 0.7, 0, 0.16, 1.3, 1900, rail);
        AddBox(city, 10.6, 0.7, 0, 0.16, 1.3, 1900, rail);
    }

    private void BuildBuildings()
    {
        var random = new Random(7331 + settings.DetailLevel * 47);
        var rows = settings.MaxBuildings;
        var neonColors = new[] { Color.FromRgb(34, 225, 255), Color.FromRgb(255, 54, 166), Color.FromRgb(255, 196, 74), Color.FromRgb(119, 111, 255) };
        for (var row = 0; row < rows; row++)
        {
            var z = -760 + row * (1520.0 / Math.Max(1, rows - 1));
            for (var side = -1; side <= 1; side += 2)
            {
                var width = 15 + random.Next(0, 7);
                var depth = 14 + random.Next(0, 10);
                var height = 14 + random.Next(4, 52);
                var x = side * (13.5 + width / 2.0 + random.Next(0, 8));
                var day = settings.TimeOfDay == "Day";
                var daylightWalls = new[]
                {
                    Color.FromRgb(190, 196, 194), Color.FromRgb(205, 196, 179),
                    Color.FromRgb(157, 177, 187), Color.FromRgb(181, 187, 174),
                    Color.FromRgb(212, 207, 194), Color.FromRgb(145, 164, 170)
                };
                var color = day
                    ? daylightWalls[random.Next(daylightWalls.Length)]
                    : Color.FromRgb((byte)random.Next(24, 55), (byte)random.Next(30, 68), (byte)random.Next(48, 88));
                var buildingMaterial = MakeMaterial(color, false, day ? 0.42 : 0.3);
                AddBox(city, x, height / 2.0, z, width, height, depth, buildingMaterial);

                var faceX = x - side * (width / 2.0 + 0.08);
                var windowRows = Math.Max(1, (int)(height / 4.5));
                var windowCols = settings.WindowDensity switch { 0 => 2, 1 => 3, 2 => 4, _ => 5 };
                for (var wy = 0; wy < windowRows; wy++)
                for (var wz = 0; wz < windowCols; wz++)
                {
                    if (random.Next(100) < 33) continue;
                    var glow = day
                        ? Color.FromRgb(107, 163, 194)
                        : random.Next(4) == 0 ? neonColors[random.Next(neonColors.Length)] : Color.FromRgb(255, 183, 105);
                    var window = MakeMaterial(glow, !day && random.Next(4) != 0, day ? 0.92 : 0);
                    var zWindow = z - depth * 0.38 + wz * (depth * 0.76 / Math.Max(1, windowCols - 1));
                    var yWindow = 2.5 + wy * 4.1;
                    AddBox(city, faceX, yWindow, zWindow, 0.09, 1.35, 1.8, window);
                }

                var signColor = neonColors[(row + (side > 0 ? 1 : 0)) % neonColors.Length];
                AddBox(city, faceX, Math.Min(height - 3, 7 + row % 3 * 2), z + 2.2, 0.22, 1.5, Math.Min(8, depth * 0.58), MakeMaterial(day ? Color.FromRgb(61, 93, 116) : signColor, !day));
                if (settings.DetailLevel >= 2)
                {
                    AddBox(city, x, height + 0.3, z, width * 0.42, 0.6, depth * 0.35, MakeMaterial(day ? Color.FromRgb(129, 158, 165) : signColor, !day));
                    AddBox(city, faceX, height - 2, z - 3, 0.14, 0.11, depth * 0.65, MakeMaterial(day ? Color.FromRgb(124, 169, 180) : Color.FromRgb(41, 218, 255), !day));
                }
            }
        }

        var mountain = MakeMaterial(settings.TimeOfDay == "Day" ? Color.FromRgb(110, 150, 145) : Color.FromRgb(18, 37, 61));
        for (var i = 0; i < 10; i++)
        {
            var z = -720 + i * 165;
            AddMountain(city, -90 - i % 3 * 18, z, 40 + i % 4 * 13, 30 + i % 5 * 9, mountain);
            AddMountain(city, 100 + i % 4 * 14, z + 55, 45 + i % 3 * 14, 40 + i % 4 * 8, mountain);
        }
    }

    private void BuildStreetFurniture()
    {
        var day = settings.TimeOfDay == "Day";
        var pole = MakeMaterial(day ? Color.FromRgb(103, 116, 121) : Color.FromRgb(73, 82, 98), false, 0.45);
        var lamp = MakeMaterial(day ? Color.FromRgb(226, 220, 199) : Color.FromRgb(80, 225, 255), !day, day ? 0.5 : 0);
        var sign = MakeMaterial(day ? Color.FromRgb(165, 92, 130) : Color.FromRgb(255, 51, 160), !day);
        for (var z = -760; z <= 760; z += 70)
        for (var side = -1; side <= 1; side += 2)
        {
            AddBox(city, side * 11.6, 3.2, z, 0.14, 6.4, 0.14, pole);
            AddBox(city, side * 10.8, 6.25, z, 1.7, 0.14, 0.14, pole);
            AddBox(city, side * 10.15, 6.08, z, 0.48, 0.22, 0.55, lamp);
            if (settings.DetailLevel >= 2 && z % 140 == 0)
            {
                AddBox(city, side * 12.0, 4.3, z + 7, 0.23, 2.2, 0.23, pole);
                AddBox(city, side * 12.0, 5.55, z + 7, 0.32, 0.28, 0.32, sign);
            }
        }
    }

    private void AddDaySun()
    {
        var sun = MakeSphere(24, 14, 22);
        var material = new EmissiveMaterial(new SolidColorBrush(Color.FromRgb(255, 244, 211)));
        material.Freeze();
        var disc = new GeometryModel3D(sun, material) { BackMaterial = material };
        disc.Transform = new TranslateTransform3D(-142, 175, 650);
        city.Children.Add(disc);
        var halo = MakeSphere(33, 12, 18);
        var haloMaterial = new EmissiveMaterial(new SolidColorBrush(Color.FromArgb(70, 255, 225, 168)));
        haloMaterial.Freeze();
        var glow = new GeometryModel3D(halo, haloMaterial) { BackMaterial = haloMaterial };
        glow.Transform = new TranslateTransform3D(-142, 175, 650);
        city.Children.Add(glow);
    }

    private void BuildTraffic()
    {
        traffic.Clear();
        trafficVisuals.Clear();
        var colors = new[] { Color.FromRgb(57, 193, 214), Color.FromRgb(236, 67, 117), Color.FromRgb(229, 163, 63), Color.FromRgb(138, 113, 231) };
        var count = settings.DetailLevel switch { 0 => 2, 1 => 3, 2 => 4, _ => 6 };
        for (var i = 0; i < count; i++)
        {
            var x = i % 2 == 0 ? -3.1 : 3.1;
            var z = -280 + i * 147;
            var speed = 9 + i % 3 * 3.5;
            var visual = new ModelVisual3D { Content = BuildTrafficCar(colors[i % colors.Length]) };
            trafficVisuals.Add(visual);
            cityVisual.Children.Add(visual);
            traffic.Add((x, z, speed, i * 45));
            var transform = new Transform3DGroup();
            transform.Children.Add(new TranslateTransform3D(x, 0, z));
            visual.Transform = transform;
        }
    }

    private static Model3DGroup BuildTrafficCar(Color color)
    {
        var group = new Model3DGroup();
        var body = MakeMaterial(color, false, 0.6);
        var glass = MakeMaterial(Color.FromRgb(23, 45, 70), false, 0.6);
        var tire = MakeMaterial(Color.FromRgb(10, 12, 17));
        var lamps = MakeMaterial(Color.FromRgb(255, 55, 121), true);
        AddBox(group, 0, 0.57, 0, 1.7, 0.45, 3.65, body);
        AddBox(group, 0, 0.84, -0.15, 1.42, 0.42, 1.55, glass);
        AddBox(group, -0.55, 0.68, -1.87, 0.28, 0.18, 0.07, lamps);
        AddBox(group, 0.55, 0.68, -1.87, 0.28, 0.18, 0.07, lamps);
        foreach (var x in new[] { -0.88, 0.88 })
        foreach (var z in new[] { -1.12, 1.12 })
        {
            var wheel = new GeometryModel3D(CreateCylinderX(0.39, 0.26, 12), tire) { BackMaterial = tire };
            wheel.Transform = new TranslateTransform3D(x, 0.42, z);
            group.Children.Add(wheel);
        }
        return group;
    }

    private Model3DGroup BuildCar(int selectedCar)
    {
        carModel.Children.Clear();
        var paints = new[]
        {
            Color.FromRgb(27, 129, 210), Color.FromRgb(236, 70, 116), Color.FromRgb(242, 154, 52), Color.FromRgb(156, 100, 235)
        };
        var paint = MakeMaterial(paints[selectedCar % paints.Length], false, 0.8);
        var dark = MakeMaterial(Color.FromRgb(10, 17, 28), false, 0.55);
        var glass = MakeMaterial(Color.FromRgb(25, 62, 86), false, 0.95);
        var tire = MakeMaterial(Color.FromRgb(11, 14, 20), false, 0.22);
        var hub = MakeMaterial(Color.FromRgb(146, 178, 200), false, 0.86);
        var headLamp = MakeMaterial(settings.Headlights ? Color.FromRgb(118, 239, 255) : Color.FromRgb(33, 48, 62), settings.Headlights);
        var tailLamp = MakeMaterial(Color.FromRgb(255, 45, 114), true);

        AddBox(carModel, 0, 0.57, 0, 1.86, 0.48, 4.15, paint);
        AddBox(carModel, 0, 0.82, 1.03, 1.72, 0.21, 1.63, paint);
        AddBox(carModel, 0, 0.81, -1.5, 1.7, 0.2, 0.85, paint);
        AddCabin(carModel, paint, glass);
        AddBox(carModel, 0, 0.34, 2.12, 1.68, 0.14, 0.17, dark);
        AddBox(carModel, 0, 0.34, -2.12, 1.72, 0.14, 0.18, dark);
        AddBox(carModel, 0, 0.95, -2.13, 1.25, 0.12, 0.15, paint);
        AddBox(carModel, -0.63, 0.7, 2.12, 0.34, 0.18, 0.08, headLamp);
        AddBox(carModel, 0.63, 0.7, 2.12, 0.34, 0.18, 0.08, headLamp);
        AddBox(carModel, -0.63, 0.68, -2.11, 0.38, 0.2, 0.08, tailLamp);
        AddBox(carModel, 0.63, 0.68, -2.11, 0.38, 0.2, 0.08, tailLamp);

        foreach (var x in new[] { -0.98, 0.98 })
        foreach (var z in new[] { -1.35, 1.3 })
        {
            var wheel = new GeometryModel3D(CreateCylinderX(0.47, 0.3, 16), tire) { BackMaterial = tire };
            var spin = new AxisAngleRotation3D(new Vector3D(1, 0, 0), 0);
            var steer = new AxisAngleRotation3D(new Vector3D(0, 1, 0), 0);
            var wheelTransform = new Transform3DGroup();
            wheelTransform.Children.Add(new RotateTransform3D(spin));
            if (z > 0) wheelTransform.Children.Add(new RotateTransform3D(steer));
            wheelTransform.Children.Add(new TranslateTransform3D(x, 0.46, z));
            wheel.Transform = wheelTransform;
            carModel.Children.Add(wheel);
            wheelRotations.Add(spin);
            if (z > 0) wheelSteering.Add(steer);

            var centerHub = new GeometryModel3D(CreateCylinderX(0.19, 0.315, 12), hub) { BackMaterial = hub };
            centerHub.Transform = new TranslateTransform3D(x, 0.46, z);
            carModel.Children.Add(centerHub);
        }
        return carModel;
    }

    private static void AddCabin(Model3DGroup group, Material paint, Material glass)
    {
        var a = new Point3D(-0.73, 0.83, 0.65);
        var b = new Point3D(0.73, 0.83, 0.65);
        var c = new Point3D(0.57, 1.35, 0.08);
        var d = new Point3D(-0.57, 1.35, 0.08);
        var e = new Point3D(-0.7, 0.83, -1.32);
        var f = new Point3D(0.7, 0.83, -1.32);
        var g = new Point3D(0.55, 1.35, -0.92);
        var h = new Point3D(-0.55, 1.35, -0.92);
        AddQuad(group, a, b, c, d, new Vector3D(0, 0.7, 0.7), paint);
        AddQuad(group, e, h, g, f, new Vector3D(0, 0.5, -0.8), paint);
        AddQuad(group, d, c, g, h, new Vector3D(0, 1, 0), paint);
        AddQuad(group, a, d, h, e, new Vector3D(-1, 0, 0), paint);
        AddQuad(group, b, f, g, c, new Vector3D(1, 0, 0), paint);
        AddQuad(group, b, a, e, f, new Vector3D(0, 0, -1), glass);
        AddQuad(group, a, d, h, e, new Vector3D(-1, 0, 0), glass);
        AddQuad(group, b, f, g, c, new Vector3D(1, 0, 0), glass);
    }

    private static void AddMountain(Model3DGroup group, double x, double z, double radius, double height, Material material)
    {
        var mesh = new MeshGeometry3D();
        var points = new[]
        {
            new Point3D(x - radius, 0, z - radius), new Point3D(x + radius, 0, z - radius),
            new Point3D(x + radius, 0, z + radius), new Point3D(x - radius, 0, z + radius),
            new Point3D(x + radius * 0.13, height, z + radius * 0.12)
        };
        AddFace(mesh, points[0], points[1], points[4], points[4], new Vector3D(0, 0, -1));
        AddFace(mesh, points[1], points[2], points[4], points[4], new Vector3D(1, 0, 0));
        AddFace(mesh, points[2], points[3], points[4], points[4], new Vector3D(0, 0, 1));
        AddFace(mesh, points[3], points[0], points[4], points[4], new Vector3D(-1, 0, 0));
        group.Children.Add(new GeometryModel3D(mesh, material) { BackMaterial = material });
    }

    private static void AddBox(Model3DGroup group, double x, double y, double z, double width, double height, double depth, Material material)
    {
        var model = new GeometryModel3D(UnitCube, material) { BackMaterial = material };
        var transform = new Transform3DGroup();
        transform.Children.Add(new ScaleTransform3D(width, height, depth));
        transform.Children.Add(new TranslateTransform3D(x, y, z));
        model.Transform = transform;
        group.Children.Add(model);
    }

    private static void AddQuad(Model3DGroup group, Point3D a, Point3D b, Point3D c, Point3D d, Vector3D normal, Material material)
    {
        var mesh = new MeshGeometry3D();
        AddFace(mesh, a, b, c, d, normal);
        group.Children.Add(new GeometryModel3D(mesh, material) { BackMaterial = material });
    }

    private static void AddFace(MeshGeometry3D mesh, Point3D a, Point3D b, Point3D c, Point3D d, Vector3D targetNormal)
    {
        var n = Vector3D.CrossProduct(b - a, c - a);
        if (n.LengthSquared < 0.0001) n = targetNormal;
        n.Normalize();
        if (Vector3D.DotProduct(n, targetNormal) < 0)
        {
            (b, d) = (d, b);
            n = -n;
        }
        var start = mesh.Positions.Count;
        mesh.Positions.Add(a); mesh.Positions.Add(b); mesh.Positions.Add(c); mesh.Positions.Add(d);
        for (var i = 0; i < 4; i++) mesh.Normals.Add(n);
        mesh.TriangleIndices.Add(start); mesh.TriangleIndices.Add(start + 1); mesh.TriangleIndices.Add(start + 2);
        mesh.TriangleIndices.Add(start); mesh.TriangleIndices.Add(start + 2); mesh.TriangleIndices.Add(start + 3);
    }

    private static MeshGeometry3D MakeCube()
    {
        var mesh = new MeshGeometry3D();
        var p = new[]
        {
            new Point3D(-0.5, -0.5, -0.5), new Point3D(0.5, -0.5, -0.5),
            new Point3D(0.5, 0.5, -0.5), new Point3D(-0.5, 0.5, -0.5),
            new Point3D(-0.5, -0.5, 0.5), new Point3D(0.5, -0.5, 0.5),
            new Point3D(0.5, 0.5, 0.5), new Point3D(-0.5, 0.5, 0.5)
        };
        AddFace(mesh, p[4], p[5], p[6], p[7], new Vector3D(0, 0, 1));
        AddFace(mesh, p[1], p[0], p[3], p[2], new Vector3D(0, 0, -1));
        AddFace(mesh, p[0], p[4], p[7], p[3], new Vector3D(-1, 0, 0));
        AddFace(mesh, p[5], p[1], p[2], p[6], new Vector3D(1, 0, 0));
        AddFace(mesh, p[3], p[7], p[6], p[2], new Vector3D(0, 1, 0));
        AddFace(mesh, p[0], p[1], p[5], p[4], new Vector3D(0, -1, 0));
        return mesh;
    }

    private static MeshGeometry3D MakeSphere(double radius, int rings, int segments)
    {
        var mesh = new MeshGeometry3D();
        for (var ring = 0; ring <= rings; ring++)
        {
            var latitude = Math.PI * ring / rings;
            var y = Math.Cos(latitude);
            var ringRadius = Math.Sin(latitude);
            for (var segment = 0; segment <= segments; segment++)
            {
                var longitude = 2 * Math.PI * segment / segments;
                var normal = new Vector3D(ringRadius * Math.Cos(longitude), y, ringRadius * Math.Sin(longitude));
                mesh.Positions.Add(new Point3D(normal.X * radius, normal.Y * radius, normal.Z * radius));
                mesh.Normals.Add(normal);
            }
        }
        for (var ring = 0; ring < rings; ring++)
        for (var segment = 0; segment < segments; segment++)
        {
            var a = ring * (segments + 1) + segment;
            var b = a + segments + 1;
            mesh.TriangleIndices.Add(a); mesh.TriangleIndices.Add(b); mesh.TriangleIndices.Add(a + 1);
            mesh.TriangleIndices.Add(a + 1); mesh.TriangleIndices.Add(b); mesh.TriangleIndices.Add(b + 1);
        }
        mesh.Freeze();
        return mesh;
    }

    private static MeshGeometry3D CreateCylinderX(double radius, double width, int segments)
    {
        var mesh = new MeshGeometry3D();
        var half = width / 2;
        for (var i = 0; i < segments; i++)
        {
            var a0 = i * Math.PI * 2 / segments;
            var a1 = (i + 1) * Math.PI * 2 / segments;
            var y0 = Math.Cos(a0) * radius; var z0 = Math.Sin(a0) * radius;
            var y1 = Math.Cos(a1) * radius; var z1 = Math.Sin(a1) * radius;
            var start = mesh.Positions.Count;
            var n0 = new Vector3D(0, Math.Cos(a0), Math.Sin(a0));
            var n1 = new Vector3D(0, Math.Cos(a1), Math.Sin(a1));
            mesh.Positions.Add(new Point3D(-half, y0, z0)); mesh.Normals.Add(n0);
            mesh.Positions.Add(new Point3D(half, y0, z0)); mesh.Normals.Add(n0);
            mesh.Positions.Add(new Point3D(half, y1, z1)); mesh.Normals.Add(n1);
            mesh.Positions.Add(new Point3D(-half, y1, z1)); mesh.Normals.Add(n1);
            mesh.TriangleIndices.Add(start); mesh.TriangleIndices.Add(start + 1); mesh.TriangleIndices.Add(start + 2);
            mesh.TriangleIndices.Add(start); mesh.TriangleIndices.Add(start + 2); mesh.TriangleIndices.Add(start + 3);
            AddCapTriangle(mesh, new Point3D(-half, 0, 0), new Point3D(-half, y1, z1), new Point3D(-half, y0, z0), new Vector3D(-1, 0, 0));
            AddCapTriangle(mesh, new Point3D(half, 0, 0), new Point3D(half, y0, z0), new Point3D(half, y1, z1), new Vector3D(1, 0, 0));
        }
        return mesh;
    }

    private static void AddCapTriangle(MeshGeometry3D mesh, Point3D a, Point3D b, Point3D c, Vector3D n)
    {
        var i = mesh.Positions.Count;
        mesh.Positions.Add(a); mesh.Positions.Add(b); mesh.Positions.Add(c);
        mesh.Normals.Add(n); mesh.Normals.Add(n); mesh.Normals.Add(n);
        mesh.TriangleIndices.Add(i); mesh.TriangleIndices.Add(i + 1); mesh.TriangleIndices.Add(i + 2);
    }

    private static Material MakeMaterial(Color color, bool emissive = false, double gloss = 0)
    {
        var group = new MaterialGroup();
        group.Children.Add(new DiffuseMaterial(new SolidColorBrush(color)));
        if (emissive)
            group.Children.Add(new EmissiveMaterial(new SolidColorBrush(Color.FromArgb(150, color.R, color.G, color.B))));
        else if (gloss > 0)
            group.Children.Add(new SpecularMaterial(new SolidColorBrush(Color.FromArgb((byte)(Math.Clamp(gloss, 0, 1) * 145), 205, 230, 255)), gloss * 100));
        group.Freeze();
        return group;
    }
}

