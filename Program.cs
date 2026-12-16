namespace NeonDriveTokyo;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        var application = new System.Windows.Application
        {
            ShutdownMode = System.Windows.ShutdownMode.OnMainWindowClose
        };
        application.Run(new MainWindow());
    }
}

