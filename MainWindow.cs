using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Media3D;
using System.Windows.Shapes;
using System.Windows.Threading;

namespace NeonDriveTokyo;

internal sealed class MainWindow : Window
{
    private enum Page { Menu, Driving, Paused, Garage, Settings }

    private readonly Grid root = new();
    private readonly Viewport3D viewport = new() { ClipToBounds = true };
    private readonly Canvas rainLayer = new() { IsHitTestVisible = false };
    private Border pageCard = new();
    private Border speedCard = new();
    private TextBlock speedText = new();
    private TextBlock gearText = new();
    private TextBlock rpmText = new();
    private TextBlock creditsText = new();
    private TextBlock weatherText = new();
    private TextBlock statusText = new();
    private readonly StackPanel pageContent = new();
    private readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromMilliseconds(16) };
    private readonly HashSet<System.Windows.Input.Key> held = new();
    private readonly Random random = new(42017);
    private readonly List<Line> rainDrops = new();
    private readonly Stopwatch clock = Stopwatch.StartNew();

    private Scene3D scene = null!;
    private GameSettings settings;
    private Page page = Page.Menu;
    private Page returnPage = Page.Menu;
    private int selectedCar;
    private int credits = 2500;
    private int tuneLevel;
    private double carX;
    private double carZ;
    private double heading;
    private double speed;
    private double steering;
    private double nitro = 1;
    private double driftScore;
    private long lastFrame;
    private ComboBox qualityBox = null!;
    private ComboBox resolutionBox = null!;
    private ComboBox frameRateBox = null!;
    private ComboBox timeBox = null!;
    private ComboBox cameraBox = null!;
    private Slider customDetailSlider = null!;
    private CheckBox fullscreenBox = null!;
    private CheckBox rainBox = null!;
    private CheckBox headlightsBox = null!;

    private static readonly CarDefinition[] Cars = GameCars.All;

    public MainWindow()
    {
        settings = GameSettings.Load();
        selectedCar = Math.Clamp(settings.SelectedCar, 0, Cars.Length - 1);
        credits = Math.Max(0, settings.Credits);
        tuneLevel = Math.Clamp(settings.TuneLevel, 0, 5);
        Title = "NEON DRIVE: TOKYO 3D";
        Width = 1440;
        Height = 900;
        MinWidth = 1000;
        MinHeight = 650;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Background = new SolidColorBrush(Color.FromRgb(4, 8, 17));
        Foreground = Brushes.White;
        FontFamily = new FontFamily("Segoe UI");
        ResizeMode = ResizeMode.CanResize;
        BuildVisualTree();
        ApplyResolution(settings.Resolution, false);
        ApplyFullscreen(settings.Fullscreen);
        scene = new Scene3D(viewport);
        scene.Rebuild(settings, selectedCar);
        BuildRain();
        SetPage(Page.Menu);

        timer.Tick += OnFrame;
        timer.Start();
        lastFrame = Stopwatch.GetTimestamp();
        PreviewKeyDown += OnKeyDown;
        PreviewKeyUp += OnKeyUp;
        SizeChanged += (_, _) => ResizeRainLayer();
        Closed += (_, _) => SaveSettings();
    }

    private void BuildVisualTree()
    {
        root.Background = SkyBrush(settings.TimeOfDay);
        Content = root;
        root.Children.Add(viewport);
        root.Children.Add(rainLayer);

        var topBar = new Border
        {
            VerticalAlignment = VerticalAlignment.Top,
            Height = 72,
            Padding = new Thickness(28, 12, 30, 12),
            Background = new SolidColorBrush(Color.FromArgb(218, 6, 12, 24)),
            BorderBrush = new SolidColorBrush(Color.FromArgb(110, 48, 233, 255)),
            BorderThickness = new Thickness(0, 0, 0, 1)
        };
        var top = new DockPanel();
        var brand = new StackPanel { Orientation = Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
        brand.Children.Add(Label("NEON DRIVE", 21, Color.FromRgb(245, 248, 255), true));
        brand.Children.Add(Label("  /  TOKYO 3D", 16, Color.FromRgb(48, 233, 255), true));
        DockPanel.SetDock(brand, Dock.Left);
        top.Children.Add(brand);
        var right = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, VerticalAlignment = VerticalAlignment.Center };
        right.Children.Add(Label("FREE DRIVE", 12, Color.FromRgb(141, 160, 187), true));
        right.Children.Add(Label("     ", 12, Colors.White));
        right.Children.Add(weatherText = Label($"{settings.TimeOfDay.ToUpperInvariant()}  /  {(settings.Rain ? "RAIN" : "CLEAR")}", 12, settings.TimeOfDay == "Day" ? Color.FromRgb(255, 218, 137) : Color.FromRgb(255, 91, 177), true));
        top.Children.Add(right);
        topBar.Child = top;
        root.Children.Add(topBar);

        pageContent.Margin = new Thickness(24);
        pageContent.VerticalAlignment = VerticalAlignment.Stretch;
        pageCard = new Border
        {
            Width = 420,
            MaxHeight = 770,
            HorizontalAlignment = HorizontalAlignment.Left,
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(34, 96, 0, 90),
            Padding = new Thickness(28),
            CornerRadius = new CornerRadius(8),
            Background = new SolidColorBrush(Color.FromArgb(235, 8, 15, 29)),
            BorderBrush = new SolidColorBrush(Color.FromArgb(155, 48, 233, 255)),
            BorderThickness = new Thickness(1),
            Child = pageContent
        };
        root.Children.Add(pageCard);

        var footer = new Border
        {
            VerticalAlignment = VerticalAlignment.Bottom,
            Height = 44,
            Padding = new Thickness(26, 10, 26, 8),
            Background = new SolidColorBrush(Color.FromArgb(188, 6, 12, 24))
        };
        var footerGrid = new Grid();
        footerGrid.ColumnDefinitions.Add(new ColumnDefinition());
        footerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        statusText = Label("WASD / ARROWS  DRIVE    •    SPACE  DRIFT    •    SHIFT  NITRO    •    C  CAMERA    •    ESC  MENU", 11, Color.FromRgb(151, 174, 202));
        footerGrid.Children.Add(statusText);
        creditsText = Label("2,500 CR", 13, Color.FromRgb(255, 202, 97), true);
        Grid.SetColumn(creditsText, 1);
        footerGrid.Children.Add(creditsText);
        footer.Child = footerGrid;
        root.Children.Add(footer);

        speedCard = new Border
        {
            HorizontalAlignment = HorizontalAlignment.Right,
            VerticalAlignment = VerticalAlignment.Bottom,
            Margin = new Thickness(0, 0, 32, 74),
            Padding = new Thickness(22, 16, 22, 15),
            CornerRadius = new CornerRadius(6),
            Background = new SolidColorBrush(Color.FromArgb(224, 8, 15, 29)),
            BorderBrush = new SolidColorBrush(Color.FromArgb(160, 255, 58, 158)),
            BorderThickness = new Thickness(1),
            Child = new StackPanel { HorizontalAlignment = HorizontalAlignment.Right }
        };
        var speedStack = (StackPanel)speedCard.Child;
        speedText = Label("000", 54, Color.FromRgb(244, 249, 255), true);
        gearText = Label("KM/H     GEAR  1", 12, Color.FromRgb(48, 233, 255), true);
        rpmText = Label("RPM  0900     NITRO  100%", 11, Color.FromRgb(173, 189, 212));
        speedStack.Children.Add(speedText);
        speedStack.Children.Add(gearText);
        speedStack.Children.Add(rpmText);
        root.Children.Add(speedCard);
    }

    private void OnFrame(object? sender, EventArgs e)
    {
        var now = Stopwatch.GetTimestamp();
        var dt = Math.Clamp((now - lastFrame) / (double)Stopwatch.Frequency, 0, 0.045);
        lastFrame = now;

        if (page == Page.Driving) UpdateDriving(dt);
        scene.Update(carX, carZ, heading, speed, steering, dt);
        UpdateRain(dt);
        UpdateHud();

        var target = settings.TargetFps;
        var desired = TimeSpan.FromSeconds(1.0 / target);
        if (timer.Interval != desired) timer.Interval = desired;
    }

    private void UpdateDriving(double dt)
    {
        var forward = Held(System.Windows.Input.Key.W, System.Windows.Input.Key.Up);
        var reverse = Held(System.Windows.Input.Key.S, System.Windows.Input.Key.Down);
        var steerLeft = Held(System.Windows.Input.Key.A, System.Windows.Input.Key.Left);
        var steerRight = Held(System.Windows.Input.Key.D, System.Windows.Input.Key.Right);
        var handbrake = held.Contains(System.Windows.Input.Key.Space);
        var boost = held.Contains(System.Windows.Input.Key.LeftShift) || held.Contains(System.Windows.Input.Key.RightShift);

        var acceleration = Cars[selectedCar].Horsepower / 84.0 + tuneLevel * 0.55;
        if (forward) speed += acceleration * dt;
        if (reverse) speed -= (speed > 0 ? 13 : 7) * dt;
        if (!forward && !reverse)
        {
            var drag = 1.15 + (settings.Rain ? 0.4 : 0);
            speed = Approach(speed, 0, drag * dt);
        }
        if (boost && nitro > 0 && forward)
        {
            speed += 15 * dt;
            nitro = Math.Max(0, nitro - dt * 0.18);
        }
        else nitro = Math.Min(1, nitro + dt * 0.06);
        speed = Math.Clamp(speed, -22, 62 + tuneLevel * 3);

        var desiredSteer = (steerRight ? 1 : 0) - (steerLeft ? 1 : 0);
        steering = Approach(steering, desiredSteer, (handbrake ? 3.8 : 2.6) * dt);
        var grip = (settings.Rain ? 0.69 : 1.0) * (handbrake ? 0.34 : 1.0);
        heading += steering * (0.18 + Math.Abs(speed) * 0.018) * grip * dt * (speed < 0 ? -1 : 1);

        var sideSlip = Math.Abs(steering) * Math.Abs(speed) * (handbrake ? 0.28 : 0.055);
        if (handbrake && Math.Abs(speed) > 10) driftScore += sideSlip * dt * 34;
        carX += Math.Sin(heading) * speed * dt;
        carZ += Math.Cos(heading) * speed * dt;
        if (Math.Abs(carX) > 50)
        {
            speed *= 0.88;
            carX = Math.Clamp(carX, -50, 50);
        }
        if (Math.Abs(carZ) > 900) carZ = Math.Sign(carZ) * 900;
    }

    private void OnKeyDown(object sender, System.Windows.Input.KeyEventArgs e)
    {
        held.Add(e.Key);
        if (e.IsRepeat) return;
        if (e.Key == System.Windows.Input.Key.Escape)
        {
            if (page == Page.Driving) SetPage(Page.Paused);
            else if (page == Page.Paused) SetPage(Page.Driving);
            else if (page == Page.Settings) SetPage(returnPage);
            else if (page == Page.Garage) SetPage(Page.Menu);
            e.Handled = true;
        }
        else if (e.Key == System.Windows.Input.Key.C && page == Page.Driving)
        {
            settings.Camera = settings.Camera == "Chase" ? "Bonnet" : "Chase";
            settings.Save();
        }
        else if (e.Key == System.Windows.Input.Key.F && page == Page.Driving)
        {
            settings.Headlights = !settings.Headlights;
            scene.Rebuild(settings, selectedCar);
            settings.Save();
            statusText.Text = settings.Headlights ? "HEADLIGHTS  ON" : "HEADLIGHTS  OFF";
        }
        else if (e.Key == System.Windows.Input.Key.Enter && page == Page.Menu) SetPage(Page.Driving);
        else if ((e.Key == System.Windows.Input.Key.Left || e.Key == System.Windows.Input.Key.A) && page == Page.Garage) CycleCar(-1);
        else if ((e.Key == System.Windows.Input.Key.Right || e.Key == System.Windows.Input.Key.D) && page == Page.Garage) CycleCar(1);
    }

    private void OnKeyUp(object sender, System.Windows.Input.KeyEventArgs e) => held.Remove(e.Key);

    private void SetPage(Page next)
    {
        page = next;
        pageContent.Children.Clear();
        speedText.Visibility = next is Page.Driving or Page.Paused ? Visibility.Visible : Visibility.Collapsed;
        speedCard.Visibility = next is Page.Driving or Page.Paused ? Visibility.Visible : Visibility.Collapsed;
        creditsText.Text = $"{credits:N0} CR";

        switch (next)
        {
            case Page.Menu: BuildMenuPage(); break;
            case Page.Driving:
                pageCard.Visibility = Visibility.Collapsed;
                statusText.Text = "W/S  SPEED    •    A/←  LEFT    •    D/→  RIGHT    •    SPACE  DRIFT    •    SHIFT  NITRO    •    C  CAMERA    •    F  LIGHTS";
                return;
            case Page.Paused: BuildPausePage(); break;
            case Page.Garage: BuildGaragePage(); break;
            case Page.Settings: BuildSettingsPage(); break;
        }
        pageCard.Visibility = Visibility.Visible;
    }

    private void BuildMenuPage()
    {
        pageContent.Children.Add(Label("TOKYO BAY  /  NIGHT RUN", 11, Color.FromRgb(48, 233, 255), true));
        pageContent.Children.Add(Label("THE CITY IS\nYOURS TO DRIVE.", 34, Color.FromRgb(246, 249, 255), true));
        pageContent.Children.Add(Label("Cruise Tokyo in six drivable sports car variants. Pick a paint spec, tune your power, and take the shared chassis out onto the street.", 14, Color.FromRgb(164, 183, 209)));
        pageContent.Children.Add(Spacer(20));
        pageContent.Children.Add(MakeButton("START FREE DRIVE", () => SetPage(Page.Driving), true));
        pageContent.Children.Add(MakeButton("GARAGE  /  CAR SELECT", () => SetPage(Page.Garage), false));
        pageContent.Children.Add(MakeButton("SETTINGS  /  GRAPHICS", () => OpenSettings(Page.Menu), false));
        pageContent.Children.Add(MakeButton("QUIT GAME", Close, false));
        pageContent.Children.Add(Spacer(12));
        pageContent.Children.Add(Label($"CURRENT RIDE   {Cars[selectedCar].Name}", 11, Color.FromRgb(255, 91, 177), true));
        pageContent.Children.Add(Label("FIRST PLAYABLE  •  v0.2.0  •  OFFLINE", 10, Color.FromRgb(112, 132, 160)));
    }

    private void BuildPausePage()
    {
        pageContent.Children.Add(Label("DRIVE PAUSED", 29, Color.FromRgb(245, 248, 255), true));
        pageContent.Children.Add(Label("Take a breath. The city will wait.", 13, Color.FromRgb(164, 183, 209)));
        pageContent.Children.Add(Spacer(20));
        pageContent.Children.Add(MakeButton("RETURN TO DRIVE", () => SetPage(Page.Driving), true));
        pageContent.Children.Add(MakeButton("SETTINGS", () => OpenSettings(Page.Paused), false));
        pageContent.Children.Add(MakeButton("GARAGE", () => SetPage(Page.Garage), false));
        pageContent.Children.Add(MakeButton("RETURN TO TITLE", () => SetPage(Page.Menu), false));
    }

    private void BuildGaragePage()
    {
        pageContent.Children.Add(Label("NEON GARAGE", 12, Color.FromRgb(48, 233, 255), true));
        pageContent.Children.Add(Label("MAKE IT YOURS", 31, Color.FromRgb(245, 248, 255), true));
        pageContent.Children.Add(Label("Choose one of six shared-chassis variants. Two special editions feature two-tone paint. Power tunes improve acceleration and top speed.", 13, Color.FromRgb(164, 183, 209)));
        pageContent.Children.Add(Spacer(13));
        pageContent.Children.Add(Label(Cars[selectedCar].Name, 21, Color.FromRgb(255, 91, 177), true));
        pageContent.Children.Add(Label($"{Cars[selectedCar].Horsepower + tuneLevel * 35} HP  /  SHARED CHASSIS  /  TUNE {tuneLevel}/5", 13, Color.FromRgb(227, 237, 250)));
        pageContent.Children.Add(Spacer(8));
        var row = new StackPanel { Orientation = Orientation.Horizontal };
        row.Children.Add(MakeButton("◀  PREVIOUS", () => CycleCar(-1), false, 174));
        row.Children.Add(MakeButton("NEXT  ▶", () => CycleCar(1), false, 174));
        pageContent.Children.Add(row);
        pageContent.Children.Add(Spacer(8));
        pageContent.Children.Add(MakeButton(tuneLevel < 5 ? $"BUY POWER TUNE  /  900 CR  /  LEVEL {tuneLevel + 1}" : "POWER TUNE MAXED", BuyTune, true));
        pageContent.Children.Add(MakeButton("START DRIVE", () => SetPage(Page.Driving), false));
        pageContent.Children.Add(MakeButton("BACK", () => SetPage(returnPage == Page.Paused ? Page.Paused : Page.Menu), false));
    }

    private void BuildSettingsPage()
    {
        pageContent.Children.Add(Label("SYSTEM / GRAPHICS", 12, Color.FromRgb(48, 233, 255), true));
        pageContent.Children.Add(Label("SETTINGS", 31, Color.FromRgb(245, 248, 255), true));
        pageContent.Children.Add(Label("Apply changes to save them on this PC.", 12, Color.FromRgb(164, 183, 209)));
        pageContent.Children.Add(Spacer(8));

        qualityBox = AddSettingCombo("GRAPHICS PRESET", new[] { "Low", "Medium", "High", "Ultra", "Custom" }, settings.Graphics);
        pageContent.Children.Add(Label("CUSTOM WORLD DETAIL", 10, Color.FromRgb(131, 154, 183), true));
        customDetailSlider = new Slider
        {
            Minimum = 0,
            Maximum = 3,
            Value = Math.Clamp(settings.CustomDetail, 0, 3),
            TickFrequency = 1,
            IsSnapToTickEnabled = true,
            Foreground = new SolidColorBrush(Color.FromRgb(48, 233, 255)),
            Margin = new Thickness(0, 0, 0, 6),
            ToolTip = "Low   •   Medium   •   High   •   Ultra"
        };
        pageContent.Children.Add(customDetailSlider);
        pageContent.Children.Add(Label("LOW  •  MEDIUM  •  HIGH  •  ULTRA", 9, Color.FromRgb(115, 137, 165)));
        resolutionBox = AddSettingCombo("WINDOW RESOLUTION", new[] { "1280 × 720", "1600 × 900", "1920 × 1080" }, settings.Resolution);
        frameRateBox = AddSettingCombo("FRAME RATE LIMIT", new[] { "30 FPS", "60 FPS", "120 FPS" }, settings.FrameLimit);
        timeBox = AddSettingCombo("TIME OF DAY", new[] { "Night", "Sunset", "Day" }, settings.TimeOfDay);
        cameraBox = AddSettingCombo("CAMERA", new[] { "Chase", "Bonnet" }, settings.Camera);
        fullscreenBox = AddSettingCheck("FULLSCREEN", settings.Fullscreen);
        rainBox = AddSettingCheck("RAIN / WET ROAD GRIP", settings.Rain);
        headlightsBox = AddSettingCheck("HEADLIGHTS", settings.Headlights);

        pageContent.Children.Add(Spacer(10));
        pageContent.Children.Add(MakeButton("APPLY & SAVE", ApplySettings, true));
        pageContent.Children.Add(MakeButton("BACK", () => SetPage(returnPage), false));
        pageContent.Children.Add(Label("Quality presets change city detail, illuminated windows, neon props and rain density.", 10, Color.FromRgb(115, 137, 165)));
    }

    private ComboBox AddSettingCombo(string title, string[] options, string selected)
    {
        pageContent.Children.Add(Label(title, 10, Color.FromRgb(131, 154, 183), true));
        var combo = new ComboBox
        {
            ItemsSource = options,
            SelectedItem = options.Contains(selected) ? selected : options[0],
            Height = 34,
            Margin = new Thickness(0, 2, 0, 7),
            Padding = new Thickness(8, 4, 8, 4),
            Foreground = Brushes.White,
            Background = new SolidColorBrush(Color.FromRgb(21, 33, 52)),
            BorderBrush = new SolidColorBrush(Color.FromRgb(54, 75, 105)),
            FontSize = 13
        };
        pageContent.Children.Add(combo);
        return combo;
    }

    private CheckBox AddSettingCheck(string title, bool value)
    {
        var check = new CheckBox
        {
            Content = title,
            IsChecked = value,
            Foreground = new SolidColorBrush(Color.FromRgb(211, 224, 241)),
            FontSize = 12,
            Margin = new Thickness(0, 4, 0, 4),
            VerticalContentAlignment = VerticalAlignment.Center
        };
        pageContent.Children.Add(check);
        return check;
    }

    private void OpenSettings(Page from)
    {
        returnPage = from;
        SetPage(Page.Settings);
    }

    private void ApplySettings()
    {
        settings.Graphics = qualityBox.SelectedItem?.ToString() ?? "High";
        settings.CustomDetail = (int)Math.Round(customDetailSlider.Value);
        settings.Resolution = resolutionBox.SelectedItem?.ToString() ?? "1600 × 900";
        settings.FrameLimit = frameRateBox.SelectedItem?.ToString() ?? "60 FPS";
        settings.TimeOfDay = timeBox.SelectedItem?.ToString() ?? "Day";
        settings.Camera = cameraBox.SelectedItem?.ToString() ?? "Chase";
        settings.Fullscreen = fullscreenBox.IsChecked == true;
        settings.Rain = rainBox.IsChecked == true;
        settings.Headlights = headlightsBox.IsChecked == true;
        settings.SelectedCar = selectedCar;
        ApplyResolution(settings.Resolution, true);
        ApplyFullscreen(settings.Fullscreen);
        root.Background = SkyBrush(settings.TimeOfDay);
        scene.Rebuild(settings, selectedCar);
        BuildRain();
        weatherText.Text = $"{settings.TimeOfDay.ToUpperInvariant()}  /  {(settings.Rain ? "RAIN" : "CLEAR")}";
        weatherText.Foreground = new SolidColorBrush(settings.TimeOfDay == "Day" ? Color.FromRgb(255, 218, 137) : Color.FromRgb(255, 91, 177));
        settings.Save();
        SetPage(Page.Settings);
    }

    private void ApplyResolution(string resolution, bool resize)
    {
        if (!resize) return;
        var parts = resolution.Split('×', StringSplitOptions.TrimEntries);
        if (parts.Length != 2 || !double.TryParse(parts[0], out var width) || !double.TryParse(parts[1], out var height)) return;
        Width = Math.Max(MinWidth, width);
        Height = Math.Max(MinHeight, height);
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
    }

    private void ApplyFullscreen(bool fullscreen)
    {
        if (fullscreen)
        {
            WindowStyle = WindowStyle.None;
            WindowState = WindowState.Maximized;
        }
        else
        {
            WindowState = WindowState.Normal;
            WindowStyle = WindowStyle.SingleBorderWindow;
        }
    }

    private void BuildRain()
    {
        rainLayer.Children.Clear();
        rainDrops.Clear();
        if (!settings.Rain) return;
        var count = settings.RainDensity;
        for (var i = 0; i < count; i++)
        {
            var line = new Line
            {
                X1 = 0, Y1 = 0, X2 = -7, Y2 = 20,
                Stroke = new SolidColorBrush(Color.FromArgb((byte)random.Next(65, 155), 133, 198, 247)),
                StrokeThickness = i % 4 == 0 ? 1.2 : 0.75,
                IsHitTestVisible = false
            };
            rainDrops.Add(line);
            rainLayer.Children.Add(line);
            Canvas.SetLeft(line, random.NextDouble() * Math.Max(1, ActualWidth));
            Canvas.SetTop(line, random.NextDouble() * Math.Max(1, ActualHeight));
        }
    }

    private void ResizeRainLayer()
    {
        foreach (var drop in rainDrops)
        {
            if (Canvas.GetLeft(drop) > ActualWidth) Canvas.SetLeft(drop, random.NextDouble() * ActualWidth);
            if (Canvas.GetTop(drop) > ActualHeight) Canvas.SetTop(drop, random.NextDouble() * ActualHeight);
        }
    }

    private void UpdateRain(double dt)
    {
        if (!settings.Rain || rainDrops.Count == 0) return;
        var width = Math.Max(1, ActualWidth);
        var height = Math.Max(1, ActualHeight);
        foreach (var drop in rainDrops)
        {
            var left = Canvas.GetLeft(drop) - dt * 42;
            var top = Canvas.GetTop(drop) + dt * (470 + random.NextDouble() * 180);
            if (top > height + 24 || left < -24)
            {
                left = random.NextDouble() * width;
                top = -24;
            }
            Canvas.SetLeft(drop, left);
            Canvas.SetTop(drop, top);
        }
    }

    private void UpdateHud()
    {
        var kmh = Math.Abs((int)Math.Round(speed * 3.6));
        speedText.Text = kmh.ToString("000");
        var gear = speed < -0.5 ? "R" : Math.Clamp((int)(Math.Abs(speed) / 11) + 1, 1, 6).ToString();
        gearText.Text = $"KM/H     GEAR  {gear}";
        var rpm = (int)(900 + Math.Abs(speed) * 95 + (held.Contains(System.Windows.Input.Key.W) ? 650 : 0));
        rpmText.Text = $"RPM  {rpm:0000}     NITRO  {(int)(nitro * 100):000}%";
        weatherText.Text = $"{settings.TimeOfDay.ToUpperInvariant()}  /  {(settings.Rain ? "RAIN" : "CLEAR")}";
        creditsText.Text = $"{credits:N0} CR";
    }

    private void CycleCar(int amount)
    {
        selectedCar = (selectedCar + amount + Cars.Length) % Cars.Length;
        settings.SelectedCar = selectedCar;
        scene.Rebuild(settings, selectedCar);
        settings.Save();
        if (page == Page.Garage) SetPage(Page.Garage);
    }

    private void BuyTune()
    {
        if (tuneLevel >= 5 || credits < 900) return;
        credits -= 900;
        tuneLevel++;
        settings.Credits = credits;
        settings.TuneLevel = tuneLevel;
        settings.Save();
        SetPage(Page.Garage);
    }

    private void SaveSettings()
    {
        settings.SelectedCar = selectedCar;
        settings.Credits = credits;
        settings.TuneLevel = tuneLevel;
        settings.Save();
    }

    private static double Approach(double current, double target, double delta)
    {
        if (current < target) return Math.Min(target, current + delta);
        return Math.Max(target, current - delta);
    }

    private bool Held(System.Windows.Input.Key first, System.Windows.Input.Key second) => held.Contains(first) || held.Contains(second);

    private static LinearGradientBrush SkyBrush(string time)
    {
        if (time == "Day")
        {
            var daylight = new LinearGradientBrush { StartPoint = new Point(0.5, 0), EndPoint = new Point(0.5, 1) };
            daylight.GradientStops.Add(new GradientStop(Color.FromRgb(38, 111, 190), 0));
            daylight.GradientStops.Add(new GradientStop(Color.FromRgb(91, 166, 220), 0.34));
            daylight.GradientStops.Add(new GradientStop(Color.FromRgb(177, 214, 231), 0.68));
            daylight.GradientStops.Add(new GradientStop(Color.FromRgb(241, 229, 204), 1));
            daylight.Freeze();
            return daylight;
        }
        var upper = time == "Sunset" ? Color.FromRgb(123, 51, 82) : Color.FromRgb(8, 13, 31);
        var lower = time == "Sunset" ? Color.FromRgb(255, 132, 85) : Color.FromRgb(29, 17, 47);
        return new LinearGradientBrush(upper, lower, 90);
    }

    private static TextBlock Label(string text, double size, Color color, bool bold = false) => new()
    {
        Text = text,
        FontSize = size,
        FontWeight = bold ? FontWeights.SemiBold : FontWeights.Normal,
        Foreground = new SolidColorBrush(color),
        TextWrapping = TextWrapping.Wrap,
        Margin = new Thickness(0, 0, 0, 7)
    };

    private static FrameworkElement Spacer(double height) => new Border { Height = height };

    private static Button MakeButton(string text, Action action, bool primary, double? width = null)
    {
        var button = new Button
        {
            Content = text,
            Height = 45,
            MinWidth = width ?? 330,
            HorizontalContentAlignment = HorizontalAlignment.Left,
            Padding = new Thickness(15, 7, 12, 7),
            Margin = new Thickness(0, 0, 8, 8),
            FontFamily = new FontFamily("Segoe UI Semibold"),
            FontSize = 12,
            Foreground = primary ? new SolidColorBrush(Color.FromRgb(4, 13, 24)) : Brushes.White,
            Background = primary ? new SolidColorBrush(Color.FromRgb(48, 233, 255)) : new SolidColorBrush(Color.FromRgb(18, 30, 48)),
            BorderBrush = primary ? new SolidColorBrush(Color.FromRgb(48, 233, 255)) : new SolidColorBrush(Color.FromRgb(64, 86, 116)),
            BorderThickness = new Thickness(1),
            Cursor = System.Windows.Input.Cursors.Hand
        };
        button.Click += (_, _) => action();
        button.MouseEnter += (_, _) => button.BorderBrush = new SolidColorBrush(Color.FromRgb(255, 58, 158));
        button.MouseLeave += (_, _) => button.BorderBrush = primary ? new SolidColorBrush(Color.FromRgb(48, 233, 255)) : new SolidColorBrush(Color.FromRgb(64, 86, 116));
        return button;
    }
}
