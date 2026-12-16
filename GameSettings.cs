using System.IO;
using System.Text.Json;

namespace NeonDriveTokyo;

internal sealed class GameSettings
{
    private static readonly string SettingsPath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "NeonDriveTokyo",
        "settings.json");

    public string Graphics { get; set; } = "High";
    public string Resolution { get; set; } = "1600 × 900";
    public string FrameLimit { get; set; } = "60 FPS";
    public string TimeOfDay { get; set; } = "Day";
    public int SettingsVersion { get; set; } = 1;
    public string Camera { get; set; } = "Chase";
    public int CustomDetail { get; set; } = 2;
    public int Credits { get; set; } = 2500;
    public int TuneLevel { get; set; }
    public bool Fullscreen { get; set; }
    public bool Rain { get; set; }
    public bool Headlights { get; set; } = true;
    public int SelectedCar { get; set; }

    public static GameSettings Load()
    {
        try
        {
            var json = File.ReadAllText(SettingsPath);
            var settings = JsonSerializer.Deserialize<GameSettings>(json) ?? new GameSettings();
            using var document = JsonDocument.Parse(json);
            var savedVersion = document.RootElement.TryGetProperty(nameof(SettingsVersion), out var version)
                ? version.GetInt32()
                : 0;
            if (savedVersion < 1)
            {
                settings.TimeOfDay = "Day";
                settings.SettingsVersion = 1;
            }
            return settings;
        }
        catch
        {
            return new GameSettings();
        }
    }

    public void Save()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(SettingsPath)!);
        File.WriteAllText(SettingsPath, JsonSerializer.Serialize(this, new JsonSerializerOptions { WriteIndented = true }));
    }

    public int DetailLevel => Graphics switch
    {
        "Low" => 0,
        "Medium" => 1,
        "High" => 2,
        "Ultra" => 3,
        "Custom" => Math.Clamp(CustomDetail, 0, 3),
        _ => 2
    };

    public int MaxBuildings => DetailLevel switch { 0 => 6, 1 => 10, 2 => 16, _ => 24 };
    public int WindowDensity => DetailLevel switch { 0 => 0, 1 => 1, 2 => 2, _ => 3 };
    public int RainDensity => DetailLevel switch { 0 => 35, 1 => 70, 2 => 120, _ => 180 };
    public int TargetFps => FrameLimit switch { "30 FPS" => 30, "120 FPS" => 120, _ => 60 };
}

