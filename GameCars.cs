namespace NeonDriveTokyo;

internal sealed record CarDefinition(string Name, string AssetFile, int Horsepower);

internal static class GameCars
{
    public static readonly CarDefinition[] All =
    {
        new("RED METEOR  /  TYPE-01 RED", "RED_METEOR.glb", 410),
        new("YELLOW LIGHTNING  /  TYPE-02 LEMON", "YELLOW_LIGHTNING.glb", 410),
        new("STEALTH SHADOW  /  TYPE-03 MATTE", "STEALTH_SHADOW.glb", 410),
        new("WHITE BLIZZARD  /  TYPE-04 PEARL", "WHITE_BLIZZARD.glb", 410)
    };

    public static CarDefinition Get(int index) => All[Math.Clamp(index, 0, All.Length - 1)];
}

