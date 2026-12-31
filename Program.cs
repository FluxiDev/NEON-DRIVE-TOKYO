using System.IO;

namespace NeonDriveTokyo;

internal static class Program
{
    [STAThread]
    private static void Main(string[] args)
    {
        if (args.Length == 2 && args[0] == "--self-test")
        {
            try
            {
                var lines = new List<string>();
                foreach (var car in GameCars.All)
                {
                    var imported = GltfCarAsset.Load(car);
                    if (imported.Model.Bounds.IsEmpty || imported.Wheels.Count != 4)
                        throw new InvalidDataException($"Invalid model: {car.Name}");
                    lines.Add($"{car.Name}: OK, bounds {imported.Model.Bounds}");
                }
                File.WriteAllLines(args[1], lines);
            }
            catch (Exception error)
            {
                File.WriteAllText(args[1], error.ToString());
                Environment.ExitCode = 1;
            }
            return;
        }
        var application = new System.Windows.Application
        {
            ShutdownMode = System.Windows.ShutdownMode.OnMainWindowClose
        };
        application.Run(new MainWindow());
    }
}

