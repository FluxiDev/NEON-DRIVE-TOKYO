namespace NeonDriveTokyo;

internal static class Program
{
    [STAThread]
    private static void Main(string[] args)
    {
        if (args.Length == 1 && args[0].Equals("--self-check", StringComparison.OrdinalIgnoreCase))
        {
            Environment.ExitCode = GameForm.RunSelfChecks();
            return;
        }
        ApplicationConfiguration.Initialize();
        using var game = new GameForm();
        if (args.Length == 2 && args[0].Equals("--capture", StringComparison.OrdinalIgnoreCase))
        {
            game.CaptureGameplayFrame(args[1]);
            return;
        }

        Application.Run(game);
    }
}
