using System.Diagnostics;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Text.Json;

namespace NeonDriveTokyo;

internal sealed class GameForm : Form
{
    private const float RoadSpacing = 560f;
    private const float RoadWidth = 112f;
    private const float WorldLimit = 4480f;
    private static readonly Color Cyan = Color.FromArgb(48, 233, 255);
    private static readonly Color Pink = Color.FromArgb(255, 58, 158);
    private static readonly CarSpec[] Cars =
    {
        new("KUMO R-89", "Street / balanced", Color.FromArgb(230, 46, 90), 212, 7.4f, 930),
        new("AKARI ZX", "Touring / grip", Color.FromArgb(63, 193, 224), 248, 6.1f, 1140),
        new("TOUGE RWD-14", "Drift / high slip", Color.FromArgb(230, 157, 57), 198, 8.6f, 870)
    };
    private static readonly PointF[] Route =
    {
        new(0, -1120), new(1120, -1120), new(1120, 1120), new(0, 1120)
    };
    private static readonly string SavePath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "NeonDriveTokyo", "save.json");

    private readonly System.Windows.Forms.Timer timer = new() { Interval = 16 };
    private readonly Stopwatch clock = Stopwatch.StartNew();
    private readonly HashSet<Keys> down = new();
    private readonly List<TrafficCar> traffic = new();
    private readonly SaveData save;
    private readonly Random random = new(42017);
    private string screen = "menu";
    private int selectedCar;
    private int quality = 2;
    private bool rain = true;
    private bool manual = false;
    private int gear = 1;
    private float playerX;
    private float playerY;
    private float playerHeading;
    private float velocityX;
    private float velocityY;
    private float rpm = 900;
    private float nitro = 1;
    private float raceElapsed;
    private float driftChain;
    private float totalDistance;
    private int checkpoint;
    private bool raceActive;
    private float lastTick;
    private float ambienceTime;
    private int menuHover = -1;

    public GameForm()
    {
        save = LoadSave();
        selectedCar = Math.Clamp(save.SelectedCar, 0, Cars.Length - 1);
        quality = Math.Clamp(save.Quality, 0, 3);
        ClientSize = new Size(1440, 900);
        MinimumSize = new Size(960, 620);
        Text = "NEON DRIVE: TOKYO  |  First Playable";
        BackColor = Color.FromArgb(7, 11, 20);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.Sizable;
        DoubleBuffered = true;
        KeyPreview = true;
        SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer, true);
        for (var i = 0; i < 13; i++)
        {
            var lane = i % 4;
            var row = i / 4;
            traffic.Add(new TrafficCar
            {
                X = lane % 2 == 0 ? -WorldLimit + i * 320 : lane * RoadSpacing,
                Y = lane % 2 == 0 ? row * RoadSpacing - 2 * RoadSpacing : -WorldLimit + i * 220,
                Horizontal = lane % 2 == 0,
                Direction = (i % 3 == 0) ? -1 : 1,
                Speed = 12 + (i % 5) * 2.1f,
                Tint = new[] { Color.FromArgb(75, 156, 185), Color.FromArgb(214, 81, 117), Color.FromArgb(175, 177, 191), Color.FromArgb(92, 178, 133) }[i % 4]
            });
        }
        timer.Tick += (_, _) => TickGame();
        timer.Start();
        lastTick = (float)clock.Elapsed.TotalSeconds;
        KeyDown += OnKeyDown;
        KeyUp += (_, e) => down.Remove(e.KeyCode);
        MouseMove += (_, e) => { menuHover = MenuHit(e.Location); if (screen == "menu") Invalidate(); };
        MouseClick += OnMouseClick;
        FormClosing += (_, _) => SaveNow();
    }

    public void CaptureGameplayFrame(string path)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(path))!);
        screen = "playing";
        playerX = 0;
        playerY = 0;
        playerHeading = 0.18f;
        velocityX = 8.4f;
        velocityY = -27.8f;
        rpm = 4160;
        gear = 3;
        rain = true;
        raceActive = true;
        raceElapsed = 42.6f;
        checkpoint = 1;
        driftChain = 820;
        using var bitmap = new Bitmap(1600, 1000, PixelFormat.Format32bppArgb);
        using (var graphics = Graphics.FromImage(bitmap)) RenderFrame(graphics, bitmap.Size, 12.4f);
        bitmap.Save(path, ImageFormat.Png);
    }

    public static int RunSelfChecks()
    {
        var checks = new (string Name, bool Passed)[]
        {
            ("intersection is road", IsRoad(0, 0)),
            ("vertical lane is road", IsRoad(0, 177)),
            ("horizontal lane is road", IsRoad(-233, 0)),
            ("block interior is off road", !IsRoad(180, 180)),
            ("all garage cars have positive power", Cars.All(car => car.Power > 0)),
            ("route has four checkpoints", Route.Length == 4 && Route.Distinct().Count() == 4)
        };
        foreach (var check in checks) Console.WriteLine($"{(check.Passed ? "PASS" : "FAIL")}  {check.Name}");
        return checks.All(check => check.Passed) ? 0 : 1;
    }

    private static SaveData LoadSave()
    {
        try
        {
            return File.Exists(SavePath)
                ? JsonSerializer.Deserialize<SaveData>(File.ReadAllText(SavePath)) ?? new SaveData()
                : new SaveData();
        }
        catch { return new SaveData(); }
    }

    private void SaveNow()
    {
        try
        {
            save.SelectedCar = selectedCar;
            save.Quality = quality;
            Directory.CreateDirectory(Path.GetDirectoryName(SavePath)!);
            File.WriteAllText(SavePath, JsonSerializer.Serialize(save, new JsonSerializerOptions { WriteIndented = true }));
        }
        catch { /* The game remains playable if a user profile is read-only. */ }
    }

    private void TickGame()
    {
        var now = (float)clock.Elapsed.TotalSeconds;
        var dt = Math.Clamp(now - lastTick, 0, 0.04f);
        lastTick = now;
        ambienceTime += dt;
        if (screen == "playing") UpdateDriving(dt);
        if (raceActive) raceElapsed += dt;
        foreach (var car in traffic)
        {
            var distance = car.Speed * car.Direction * dt;
            if (car.Horizontal) car.X += distance;
            else car.Y += distance;
            if (car.X > WorldLimit) car.X = -WorldLimit;
            if (car.X < -WorldLimit) car.X = WorldLimit;
            if (car.Y > WorldLimit) car.Y = -WorldLimit;
            if (car.Y < -WorldLimit) car.Y = WorldLimit;
        }
        Invalidate();
    }

    private void UpdateDriving(float dt)
    {
        var throttle = (down.Contains(Keys.W) || down.Contains(Keys.Up) ? 1f : 0f)
                     - (down.Contains(Keys.S) || down.Contains(Keys.Down) ? 0.68f : 0f);
        var steering = (down.Contains(Keys.D) || down.Contains(Keys.Right) ? 1f : 0f)
                     - (down.Contains(Keys.A) || down.Contains(Keys.Left) ? 1f : 0f);
        var handbrake = down.Contains(Keys.Space);
        var boost = down.Contains(Keys.ShiftKey) || down.Contains(Keys.Shift);
        var forwardX = MathF.Sin(playerHeading);
        var forwardY = -MathF.Cos(playerHeading);
        var sideX = MathF.Cos(playerHeading);
        var sideY = MathF.Sin(playerHeading);
        var speed = MathF.Sqrt(velocityX * velocityX + velocityY * velocityY);
        var forwardSpeed = velocityX * forwardX + velocityY * forwardY;
        var sideSpeed = velocityX * sideX + velocityY * sideY;
        var onRoad = IsRoad(playerX, playerY);
        var spec = Cars[selectedCar];
        var power = spec.Power + save.Upgrades * 14;
        var grip = (onRoad ? 8.8f : 3.1f) * (10f - spec.Slide) * 0.20f * (rain ? 0.72f : 1f) * (handbrake ? 0.22f : 1f);
        var engineInput = manual && gear < 0 ? -MathF.Abs(throttle) : manual && gear == 0 ? 0 : throttle;
        var gearTorque = manual && gear > 0 ? 1.42f - gear * 0.11f : 1f;
        var acceleration = engineInput >= 0
            ? engineInput * (power / (4.8f + MathF.Abs(forwardSpeed) * 0.12f)) * gearTorque / (spec.Weight / 930f)
            : engineInput * 24f;
        if (boost && nitro > 0.01f && engineInput > 0)
        {
            acceleration += 17f;
            nitro = MathF.Max(0, nitro - dt * 0.27f);
        }
        else nitro = MathF.Min(1, nitro + dt * 0.075f);
        forwardSpeed += acceleration * dt;
        forwardSpeed -= forwardSpeed * MathF.Min(1, (onRoad ? 0.036f : 0.22f) * dt);
        if (MathF.Abs(forwardSpeed) < 0.08f && throttle == 0) forwardSpeed = 0;
        var maxSpeed = (power * 0.205f) + (boost && nitro > 0 ? 24 : 0);
        if (manual && gear > 0) maxSpeed *= 0.30f + gear * 0.116f;
        if (manual && gear < 0) maxSpeed = Math.Min(maxSpeed, 27f);
        forwardSpeed = Math.Clamp(forwardSpeed, -22f, maxSpeed);
        var speedFactor = Math.Clamp(MathF.Abs(forwardSpeed) / 8f, 0, 1.25f);
        playerHeading += steering * (handbrake ? 1.65f : 0.94f) * speedFactor * MathF.Sign(forwardSpeed == 0 ? 1 : forwardSpeed) * dt;
        sideSpeed *= MathF.Exp(-grip * dt);
        velocityX = forwardX * forwardSpeed + sideX * sideSpeed;
        velocityY = forwardY * forwardSpeed + sideY * sideSpeed;
        playerX += velocityX * dt;
        playerY += velocityY * dt;
        if (MathF.Abs(sideSpeed) > 3.3f && speed > 8)
        {
            driftChain += MathF.Abs(sideSpeed) * speed * dt;
            if (driftChain > save.BestDrift) save.BestDrift = (int)driftChain;
        }
        else if (driftChain > 80)
        {
            var reward = Math.Clamp((int)(driftChain / 18), 30, 1800);
            save.Credits += reward;
            driftChain = 0;
        }
        totalDistance += speed * dt;
        if (raceActive)
        {
            var target = Route[checkpoint];
            var dx = target.X - playerX;
            var dy = target.Y - playerY;
            if (dx * dx + dy * dy < 120 * 120)
            {
                checkpoint++;
                if (checkpoint >= Route.Length)
                {
                    checkpoint = 0;
                    raceActive = false;
                    var reward = Math.Max(250, 1400 - (int)(raceElapsed * 4));
                    save.Credits += reward;
                    if (save.BestTime == 0 || raceElapsed < save.BestTime) save.BestTime = raceElapsed;
                    Message = $"ROUTE COMPLETE  +{reward:N0} CR";
                    MessageUntil = ambienceTime + 4.5f;
                    SaveNow();
                }
            }
        }
        var rpmRatio = Math.Clamp(MathF.Abs(forwardSpeed) / Math.Max(18, maxSpeed), 0, 1);
        if (!manual)
        {
            gear = Math.Clamp(1 + (int)(rpmRatio * 6f), 1, 6);
            if (forwardSpeed < 0) gear = -1;
        }
        rpm = 850 + rpmRatio * 5850 + throttle * 480;
        if (!onRoad && speed > 25) forwardSpeed *= 0.996f;
    }

    private string Message { get; set; } = "";
    private float MessageUntil { get; set; }

    private static bool IsRoad(float x, float y)
    {
        var dx = MathF.Abs(x - MathF.Round(x / RoadSpacing) * RoadSpacing);
        var dy = MathF.Abs(y - MathF.Round(y / RoadSpacing) * RoadSpacing);
        return Math.Min(dx, dy) < RoadWidth * 0.5f;
    }

    private void OnKeyDown(object? sender, KeyEventArgs e)
    {
        down.Add(e.KeyCode);
        if (e.KeyCode == Keys.Escape)
        {
            screen = screen == "playing" ? "paused" : screen == "paused" ? "playing" : "menu";
            e.Handled = true;
        }
        if (screen == "menu")
        {
            if (e.KeyCode is Keys.Enter or Keys.Space) StartDrive();
            if (e.KeyCode == Keys.G) screen = "garage";
        }
        else if (screen == "garage")
        {
            if (e.KeyCode is Keys.Left or Keys.A) SelectCar(-1);
            if (e.KeyCode is Keys.Right or Keys.D) SelectCar(1);
            if (e.KeyCode == Keys.U && save.Credits >= 900)
            {
                save.Credits -= 900;
                save.Upgrades = Math.Min(5, save.Upgrades + 1);
                SaveNow();
            }
            if (e.KeyCode is Keys.Enter or Keys.Escape) screen = "menu";
        }
        else if (screen == "playing")
        {
            if (e.KeyCode == Keys.Enter && !raceActive) { raceActive = true; raceElapsed = 0; checkpoint = 0; }
            if (e.KeyCode == Keys.R) rain = !rain;
            if (e.KeyCode == Keys.F2) { quality = (quality + 1) % 4; SaveNow(); }
            if (e.KeyCode == Keys.M) manual = !manual;
            if (manual && e.KeyCode == Keys.E) gear = Math.Min(6, gear + 1);
            if (manual && e.KeyCode == Keys.Q) gear = Math.Max(-1, gear - 1);
        }
        Invalidate();
    }

    private void OnMouseClick(object? sender, MouseEventArgs e)
    {
        if (screen == "menu")
        {
            switch (MenuHit(e.Location))
            {
                case 0: StartDrive(); break;
                case 1: screen = "garage"; break;
                case 2: Close(); break;
            }
        }
        else if (screen == "paused")
        {
            var hit = PauseHit(e.Location);
            if (hit == 0) screen = "playing";
            else if (hit == 1) screen = "menu";
        }
        Invalidate();
    }

    private int PauseHit(Point p)
    {
        var x = ClientSize.Width * 0.36f;
        var y = ClientSize.Height * 0.35f;
        if (new RectangleF(x + 2, y + 145, 260, 46).Contains(p)) return 0;
        if (new RectangleF(x + 2, y + 202, 260, 46).Contains(p)) return 1;
        return -1;
    }

    private int MenuHit(Point p)
    {
        var w = Math.Min(360, ClientSize.Width * 0.38f);
        var x = 56f;
        var y = ClientSize.Height * 0.56f;
        for (var i = 0; i < 3; i++)
            if (new RectangleF(x, y + i * 62, w, 48).Contains(p)) return i;
        return -1;
    }

    private void StartDrive()
    {
        screen = "playing";
        playerX = 0;
        playerY = 0;
        velocityX = velocityY = 0;
        playerHeading = 0;
    }

    private void SelectCar(int direction)
    {
        selectedCar = (selectedCar + direction + Cars.Length) % Cars.Length;
        save.SelectedCar = selectedCar;
        SaveNow();
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        RenderFrame(e.Graphics, ClientSize, ambienceTime);
    }

    private void RenderFrame(Graphics g, Size size, float time)
    {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
        g.Clear(Color.FromArgb(7, 11, 20));
        if (screen is "playing" or "paused") RenderCity(g, size, time);
        else RenderMenuBackdrop(g, size, time);
        if (rain && quality >= 1 && screen is "playing" or "paused") DrawRain(g, size, time);
        if (screen is "playing" or "paused") RenderHud(g, size, time);
        if (screen == "menu") RenderMenu(g, size);
        if (screen == "garage") RenderGarage(g, size, time);
        if (screen == "paused") RenderPause(g, size);
    }

    private void RenderCity(Graphics g, Size size, float time)
    {
        var horizon = new Rectangle(0, 0, size.Width, size.Height);
        using (var sky = new LinearGradientBrush(horizon, Color.FromArgb(17, 26, 48), Color.FromArgb(5, 9, 17), 90)) g.FillRectangle(sky, horizon);
        var state = g.Save();
        g.TranslateTransform(size.Width * 0.5f, size.Height * 0.55f, MatrixOrder.Append);
        g.RotateTransform(-playerHeading * 180f / MathF.PI, MatrixOrder.Append);
        g.TranslateTransform(-playerX, -playerY, MatrixOrder.Append);
        var view = (size.Width + size.Height) * 0.72f;
        using var road = new SolidBrush(Color.FromArgb(27, 35, 48));
        using var sidewalk = new SolidBrush(Color.FromArgb(35, 49, 64));
        using var lane = new Pen(Color.FromArgb(85, 114, 132), 2) { DashPattern = new[] { 10f, 18f } };
        using var edgeCyan = new Pen(Color.FromArgb(120, 35, 201, 224), 2);
        using var edgePink = new Pen(Color.FromArgb(112, 220, 54, 140), 2);
        using var block = new SolidBrush(Color.FromArgb(14, 21, 33));
        using var roofA = new SolidBrush(Color.FromArgb(25, 38, 53));
        using var roofB = new SolidBrush(Color.FromArgb(31, 31, 49));
        var minX = playerX - view; var maxX = playerX + view;
        var minY = playerY - view; var maxY = playerY + view;
        g.FillRectangle(block, minX, minY, view * 2, view * 2);
        var firstGridX = (int)MathF.Floor(minX / RoadSpacing) - 1;
        var lastGridX = (int)MathF.Ceiling(maxX / RoadSpacing) + 1;
        var firstGridY = (int)MathF.Floor(minY / RoadSpacing) - 1;
        var lastGridY = (int)MathF.Ceiling(maxY / RoadSpacing) + 1;
        for (var gx = firstGridX; gx <= lastGridX; gx++)
        {
            var x = gx * RoadSpacing;
            g.FillRectangle(sidewalk, x - RoadWidth / 2 - 9, minY, RoadWidth + 18, view * 2);
            g.FillRectangle(road, x - RoadWidth / 2, minY, RoadWidth, view * 2);
            g.DrawLine(lane, x, minY, x, maxY);
            g.DrawLine(edgeCyan, x - RoadWidth / 2, minY, x - RoadWidth / 2, maxY);
            g.DrawLine(edgePink, x + RoadWidth / 2, minY, x + RoadWidth / 2, maxY);
        }
        for (var gy = firstGridY; gy <= lastGridY; gy++)
        {
            var y = gy * RoadSpacing;
            g.FillRectangle(sidewalk, minX, y - RoadWidth / 2 - 9, view * 2, RoadWidth + 18);
            g.FillRectangle(road, minX, y - RoadWidth / 2, view * 2, RoadWidth);
            g.DrawLine(lane, minX, y, maxX, y);
            g.DrawLine(edgePink, minX, y - RoadWidth / 2, maxX, y - RoadWidth / 2);
            g.DrawLine(edgeCyan, minX, y + RoadWidth / 2, maxX, y + RoadWidth / 2);
        }
        var bx0 = (int)MathF.Floor(minX / RoadSpacing) - 1; var bx1 = (int)MathF.Ceiling(maxX / RoadSpacing) + 1;
        var by0 = (int)MathF.Floor(minY / RoadSpacing) - 1; var by1 = (int)MathF.Ceiling(maxY / RoadSpacing) + 1;
        for (var bx = bx0; bx <= bx1; bx++)
        for (var by = by0; by <= by1; by++)
        {
            var seed = unchecked((uint)(bx * 73856093 ^ by * 19349663));
            var jitter = (int)(seed % 96) - 48;
            var width = 294 + (int)(seed % 95);
            var height = 302 + (int)((seed >> 8) % 95);
            var rect = new RectangleF(bx * RoadSpacing + 280 + jitter * 0.3f, by * RoadSpacing + 280 - jitter * 0.2f, width, height);
            using var shadow = new SolidBrush(Color.FromArgb(120, 0, 0, 0));
            using var roof = new SolidBrush((seed & 2) == 0 ? roofA.Color : roofB.Color);
            g.FillRectangle(shadow, rect.X + 13, rect.Y + 17, rect.Width, rect.Height);
            g.FillRectangle(roof, rect);
            using var facade = new Pen((seed & 1) == 0 ? Color.FromArgb(68, 87, 107) : Color.FromArgb(81, 66, 94), 2);
            g.DrawRectangle(facade, rect.X, rect.Y, rect.Width, rect.Height);
            if (quality >= 1)
            {
                var winPen = new Pen((seed % 3) == 0 ? Color.FromArgb(150, 252, 83, 169) : Color.FromArgb(145, 62, 215, 241), 3);
                for (var wx = rect.X + 28; wx < rect.Right - 18; wx += 38)
                {
                    g.DrawLine(winPen, wx, rect.Y + 22, wx + 8, rect.Y + 22);
                    g.DrawLine(winPen, wx, rect.Bottom - 20, wx + 8, rect.Bottom - 20);
                }
                winPen.Dispose();
                using var roofMark = new SolidBrush(Color.FromArgb(65, (seed & 3) == 1 ? Pink : Cyan));
                g.FillRectangle(roofMark, rect.X + 24, rect.Y + 42, 42, 5);
            }
        }
        RenderStreetLabels(g, time, minX, maxX, minY, maxY);
        foreach (var car in traffic)
        {
            var heading = car.Horizontal ? (car.Direction > 0 ? MathF.PI / 2 : -MathF.PI / 2) : (car.Direction > 0 ? MathF.PI : 0);
            DrawCar(g, car.X, car.Y, heading, car.Tint, 0.7f, false);
        }
        DrawCar(g, playerX, playerY, playerHeading, Cars[selectedCar].Color, 1, true);
        if (raceActive)
        {
            var target = Route[checkpoint];
            using var marker = new Pen(Color.FromArgb(180, Cyan), 5);
            g.DrawEllipse(marker, target.X - 30, target.Y - 30, 60, 60);
        }
        g.Restore(state);
        using var vignette = new PathGradientBrush(new[] { new Point(0, 0), new Point(size.Width, 0), new Point(size.Width, size.Height), new Point(0, size.Height) })
        { CenterColor = Color.Transparent, SurroundColors = new[] { Color.FromArgb(100, 0, 0, 0), Color.FromArgb(100, 0, 0, 0), Color.FromArgb(155, 0, 0, 0), Color.FromArgb(155, 0, 0, 0) } };
        g.FillRectangle(vignette, 0, 0, size.Width, size.Height);
    }

    private void RenderStreetLabels(Graphics g, float time, float minX, float maxX, float minY, float maxY)
    {
        using var font = new Font("Segoe UI", 18, FontStyle.Bold, GraphicsUnit.Pixel);
        using var glow = new SolidBrush(Color.FromArgb(90, Pink));
        using var ink = new SolidBrush(Color.FromArgb(220, 214, 230, 245));
        var labels = new (string Name, float X, float Y)[]
        {
            ("SHINJUKU  /  04", -640, -1680), ("渋谷  SHIBUYA", 730, 780), ("AKIHABARA", -1780, 1960),
            ("C1 EXPRESSWAY", 1960, -280), ("MIDNIGHT GARAGE", -1110, 1360)
        };
        foreach (var label in labels)
        {
            if (label.X < minX || label.X > maxX || label.Y < minY || label.Y > maxY) continue;
            g.DrawString(label.Name, font, glow, label.X + 2, label.Y + 2);
            g.DrawString(label.Name, font, ink, label.X, label.Y);
        }
    }

    private void DrawCar(Graphics g, float x, float y, float heading, Color color, float scale, bool player)
    {
        var state = g.Save();
        g.TranslateTransform(x, y, MatrixOrder.Append);
        g.RotateTransform(heading * 180f / MathF.PI, MatrixOrder.Append);
        g.ScaleTransform(scale, scale, MatrixOrder.Append);
        using var shadow = new SolidBrush(Color.FromArgb(155, 0, 0, 0));
        using var body = new SolidBrush(color);
        using var dark = new SolidBrush(Color.FromArgb(18, 24, 34));
        using var glass = new SolidBrush(Color.FromArgb(127, 196, 224, 232));
        using var wheel = new SolidBrush(Color.FromArgb(9, 13, 19));
        using var cyan = new SolidBrush(Color.FromArgb(230, Cyan));
        using var red = new SolidBrush(Color.FromArgb(210, 255, 42, 92));
        g.FillRoundedRectangle(shadow, -23, -35, 46, 77, 12);
        g.FillRoundedRectangle(wheel, -20, -35, 9, 16, 3); g.FillRoundedRectangle(wheel, 11, -35, 9, 16, 3);
        g.FillRoundedRectangle(wheel, -20, 17, 9, 16, 3); g.FillRoundedRectangle(wheel, 11, 17, 9, 16, 3);
        g.FillRoundedRectangle(body, -17, -38, 34, 72, 10);
        g.FillRoundedRectangle(glass, -13, -17, 26, 19, 6);
        g.FillRoundedRectangle(dark, -13, 5, 26, 13, 4);
        g.FillRectangle(cyan, -15, -36, 8, 3); g.FillRectangle(cyan, 7, -36, 8, 3);
        g.FillRectangle(red, -15, 29, 8, 3); g.FillRectangle(red, 7, 29, 8, 3);
        if (player)
        {
            using var outline = new Pen(Color.FromArgb(185, Cyan), 2);
            g.DrawRoundedRectangle(outline, -19, -40, 38, 78, 12);
        }
        g.Restore(state);
    }

    private void RenderHud(Graphics g, Size size, float time)
    {
        using var panel = new SolidBrush(Color.FromArgb(200, 8, 14, 25));
        using var stroke = new Pen(Color.FromArgb(130, Cyan), 1.4f);
        using var title = new Font("Segoe UI", 16, FontStyle.Bold, GraphicsUnit.Pixel);
        using var label = new Font("Segoe UI", 12, FontStyle.Regular, GraphicsUnit.Pixel);
        using var number = new Font("Bahnschrift SemiCondensed", 42, FontStyle.Bold, GraphicsUnit.Pixel);
        using var small = new Font("Segoe UI", 11, FontStyle.Bold, GraphicsUnit.Pixel);
        using var white = new SolidBrush(Color.FromArgb(235, 239, 247));
        using var muted = new SolidBrush(Color.FromArgb(150, 175, 190, 207));
        using var cyanBrush = new SolidBrush(Cyan);
        using var pinkBrush = new SolidBrush(Pink);
        using var hudText = new SolidBrush(Color.FromArgb(190, 230, 235, 244));
        using var barBack = new SolidBrush(Color.FromArgb(70, 180, 191, 208));
        var speed = (int)(MathF.Sqrt(velocityX * velocityX + velocityY * velocityY) * 3.6f);
        var x = size.Width - 278f; var y = size.Height - 188f;
        g.FillRectangle(panel, x, y, 246, 145); g.DrawRectangle(stroke, x, y, 246, 145);
        g.DrawString("KM/H", small, cyanBrush, x + 20, y + 15);
        g.DrawString(speed.ToString("000"), number, white, x + 16, y + 36);
        g.DrawString("GEAR", small, muted, x + 155, y + 23);
        g.DrawString(gear < 0 ? "R" : gear == 0 ? "N" : gear.ToString(), title, white, x + 158, y + 46);
        g.DrawString($"{(int)rpm:0000} RPM", label, muted, x + 20, y + 94);
        g.FillRectangle(barBack, x + 20, y + 119, 205, 7);
        g.FillRectangle(cyanBrush, x + 20, y + 119, 205 * Math.Clamp((rpm - 800) / 6000f, 0, 1), 7);

        g.FillRectangle(panel, 28, 28, 300, 103); g.DrawRectangle(stroke, 28, 28, 300, 103);
        g.DrawString("NEON DRIVE  /  TOKYO NIGHT", title, white, 45, 43);
        g.DrawString(Cars[selectedCar].Name + "   ·   " + (rain ? "RAIN" : "CLEAR"), label, cyanBrush, 45, 75);
        g.DrawString("CREDITS", small, muted, size.Width - 244, 36);
        g.DrawString($"{save.Credits:N0} CR", title, white, size.Width - 244, 56);
        var controls = "WASD / ARROWS  DRIVE    SPACE  HANDBRAKE    SHIFT  NITRO    R  WEATHER    ENTER  ROUTE";
        g.DrawString(controls, label, hudText, 30, size.Height - 36);
        var mini = new RectangleF(28, size.Height - 182, 180, 132);
        g.FillRectangle(panel, mini); g.DrawRectangle(stroke, mini.X, mini.Y, mini.Width, mini.Height);
        for (var i = -3; i <= 3; i++)
        {
            var mapX = mini.X + mini.Width / 2 + i * 23;
            var mapY = mini.Y + mini.Height / 2 + i * 18;
            g.DrawLine(Pens.SlateGray, mapX, mini.Y + 8, mapX, mini.Bottom - 8);
            g.DrawLine(Pens.SlateGray, mini.X + 8, mapY, mini.Right - 8, mapY);
        }
        using var dot = new SolidBrush(Pink); g.FillEllipse(dot, mini.X + mini.Width / 2 - 4, mini.Y + mini.Height / 2 - 4, 8, 8);
        g.DrawString("SHINJUKU", small, muted, mini.X + 10, mini.Y + 8);
        if (raceActive)
        {
            g.FillRectangle(panel, size.Width / 2f - 145, 28, 290, 76);
            g.DrawRectangle(stroke, size.Width / 2f - 145, 28, 290, 76);
            g.DrawString($"ROUTE  0{checkpoint + 1} / 04", title, pinkBrush, size.Width / 2f - 118, 40);
            g.DrawString($"{raceElapsed:0.0}s     NEXT CHECKPOINT", label, white, size.Width / 2f - 118, 68);
        }
        if (driftChain > 0)
        {
            g.DrawString($"DRIFT  {driftChain:0} PTS", title, pinkBrush, size.Width / 2f + 150, size.Height * 0.70f);
        }
        if (MessageUntil > time) g.DrawString(Message, title, cyanBrush, size.Width / 2f - 120, size.Height * 0.32f);
    }

    private void RenderMenuBackdrop(Graphics g, Size size, float time)
    {
        var citySize = size;
        var old = screen;
        screen = "playing";
        var oldX = playerX; var oldY = playerY; var oldH = playerHeading;
        playerX = -120; playerY = 0; playerHeading = MathF.Sin(time * 0.2f) * 0.06f;
        RenderCity(g, citySize, time);
        playerX = oldX; playerY = oldY; playerHeading = oldH; screen = old;
    }

    private void RenderMenu(Graphics g, Size size)
    {
        using var shade = new SolidBrush(Color.FromArgb(170, 4, 8, 15));
        g.FillRectangle(shade, 0, 0, size.Width * 0.48f, size.Height);
        using var title = new Font("Bahnschrift SemiBold", Math.Max(44, size.Width / 23), FontStyle.Bold, GraphicsUnit.Pixel);
        using var sub = new Font("Segoe UI", 17, FontStyle.Bold, GraphicsUnit.Pixel);
        using var caption = new Font("Segoe UI", 14, FontStyle.Regular, GraphicsUnit.Pixel);
        using var whiteBrush = new SolidBrush(Color.White);
        using var cyanBrush = new SolidBrush(Cyan);
        using var subtitleBrush = new SolidBrush(Color.FromArgb(225, 238, 241, 249));
        using var captionBrush = new SolidBrush(Color.FromArgb(175, 199, 211, 227));
        using var footerBrush = new SolidBrush(Color.FromArgb(145, 174, 186, 203));
        using var buttonLabel = new SolidBrush(Color.FromArgb(190, 215, 225, 239));
        g.DrawString("NEON DRIVE", title, whiteBrush, 56, size.Height * 0.18f);
        g.DrawString("TOKYO", title, cyanBrush, 56, size.Height * 0.18f + title.Size * 0.95f);
        using var line = new Pen(Pink, 3); g.DrawLine(line, 57, size.Height * 0.18f + title.Size * 2.18f, 250, size.Height * 0.18f + title.Size * 2.18f);
        g.DrawString("MIDNIGHT BELONGS TO THE BOLD", sub, subtitleBrush, 58, size.Height * 0.47f);
        g.DrawString("A native driving prototype through a neon-lit Tokyo district.", caption, captionBrush, 58, size.Height * 0.51f);
        var labels = new[] { "START DRIVING", "GARAGE  /  CAR SELECT", "EXIT" };
        var x = 56f; var y = size.Height * 0.56f; var w = Math.Min(360, size.Width * 0.38f);
        for (var i = 0; i < labels.Length; i++)
        {
            var rect = new RectangleF(x, y + i * 62, w, 48);
            using var fill = new SolidBrush(menuHover == i ? Color.FromArgb(58, 48, 120, 151) : Color.FromArgb(191, 12, 21, 35));
            using var edge = new Pen(i == 0 ? Cyan : Color.FromArgb(100, 146, 174, 193), i == 0 ? 2 : 1);
            g.FillRectangle(fill, rect); g.DrawRectangle(edge, rect.X, rect.Y, rect.Width, rect.Height);
            g.DrawString(labels[i], sub, i == 0 ? whiteBrush : buttonLabel, rect.X + 20, rect.Y + 13);
        }
        g.DrawString("FIRST PLAYABLE  ·  SINGLE PLAYER  ·  BUILD 0.1.0", caption, footerBrush, 58, size.Height - 45);
    }

    private void RenderGarage(Graphics g, Size size, float time)
    {
        using var shade = new SolidBrush(Color.FromArgb(227, 7, 11, 20)); g.FillRectangle(shade, 0, 0, size.Width, size.Height);
        using var title = new Font("Bahnschrift SemiBold", 43, FontStyle.Bold, GraphicsUnit.Pixel);
        using var sub = new Font("Segoe UI", 18, FontStyle.Bold, GraphicsUnit.Pixel);
        using var body = new Font("Segoe UI", 15, FontStyle.Regular, GraphicsUnit.Pixel);
        using var cyanBrush = new SolidBrush(Cyan);
        using var pinkBrush = new SolidBrush(Pink);
        using var whiteBrush = new SolidBrush(Color.White);
        using var copyBrush = new SolidBrush(Color.FromArgb(210, 220, 231, 244));
        using var labelBrush = new SolidBrush(Color.FromArgb(180, 197, 211, 227));
        using var carTitle = new Font("Bahnschrift SemiBold", 30, FontStyle.Bold, GraphicsUnit.Pixel);
        g.DrawString("NIGHT GARAGE", title, cyanBrush, 64, 54);
        g.DrawString("ORIGINAL STREET MACHINES  /  NO LICENSED BRANDS", body, labelBrush, 68, 111);
        var spec = Cars[selectedCar];
        var cx = size.Width * 0.59f; var cy = size.Height * 0.48f;
        using var glow = new SolidBrush(Color.FromArgb(44, spec.Color)); g.FillEllipse(glow, cx - 240, cy - 125, 480, 250);
        DrawCar(g, cx, cy, -MathF.PI / 2, spec.Color, 2.45f, false);
        g.DrawString(spec.Name, carTitle, whiteBrush, 65, 204);
        g.DrawString(spec.Class, sub, pinkBrush, 68, 250);
        g.DrawString($"POWER  {spec.Power + save.Upgrades * 14} HP     HANDLING  {10 - spec.Slide:0.0}/10", body, copyBrush, 68, 305);
        g.DrawString($"CREDITS  {save.Credits:N0} CR     ENGINE TUNE  {save.Upgrades}/5", body, copyBrush, 68, 345);
        g.DrawString("A / D  SWITCH CAR          U  ENGINE TUNE  (900 CR)          ENTER  BACK", body, cyanBrush, 68, size.Height - 73);
        g.DrawString("←   " + spec.Name + "   →", sub, whiteBrush, cx - 120, cy + 112);
    }

    private void RenderPause(Graphics g, Size size)
    {
        using var dim = new SolidBrush(Color.FromArgb(178, 3, 5, 10)); g.FillRectangle(dim, 0, 0, size.Width, size.Height);
        using var title = new Font("Bahnschrift SemiBold", 44, FontStyle.Bold, GraphicsUnit.Pixel);
        using var body = new Font("Segoe UI", 17, FontStyle.Regular, GraphicsUnit.Pixel);
        using var cyanBrush = new SolidBrush(Cyan);
        using var noteBrush = new SolidBrush(Color.FromArgb(190, 209, 219, 234));
        var x = size.Width * 0.36f; var y = size.Height * 0.35f;
        g.DrawString("PAUSED", title, cyanBrush, x, y);
        g.DrawString("ESC  RESUME     ·     R  WET ROAD     ·     F2  VISUAL QUALITY", body, noteBrush, x + 2, y + 62);
        RenderButton(g, new RectangleF(x + 2, y + 145, 260, 46), "RESUME DRIVE", true);
        RenderButton(g, new RectangleF(x + 2, y + 202, 260, 46), "RETURN TO MENU", false);
    }

    private void DrawRain(Graphics g, Size size, float time)
    {
        using var rainPen = new Pen(Color.FromArgb(55, 144, 196, 225), 1);
        var count = quality == 0 ? 48 : quality == 1 ? 110 : quality == 2 ? 190 : 300;
        for (var i = 0; i < count; i++)
        {
            var x = (i * 197 + (int)(time * (130 + i % 5 * 24))) % size.Width;
            var y = (i * 97 + (int)(time * (230 + i % 7 * 30))) % size.Height;
            g.DrawLine(rainPen, x, y, x - 5, y + 18);
        }
    }

    private static void RenderButton(Graphics g, RectangleF rect, string text, bool active)
    {
        using var fill = new SolidBrush(active ? Color.FromArgb(55, 48, 233, 255) : Color.FromArgb(185, 12, 21, 35));
        using var edge = new Pen(active ? Cyan : Color.FromArgb(100, 146, 174, 193), 1.5f);
        using var font = new Font("Segoe UI", 16, FontStyle.Bold, GraphicsUnit.Pixel);
        g.FillRectangle(fill, rect); g.DrawRectangle(edge, rect.X, rect.Y, rect.Width, rect.Height);
        g.DrawString(text, font, Brushes.White, rect.X + 18, rect.Y + 12);
    }
}

internal sealed record CarSpec(string Name, string Class, Color Color, int Power, float Slide, int Weight);
internal sealed class TrafficCar
{
    public float X { get; set; } public float Y { get; set; } public float Speed { get; set; }
    public bool Horizontal { get; set; } public int Direction { get; set; } public Color Tint { get; set; }
}
internal sealed class SaveData
{
    public int Credits { get; set; } = 2500;
    public int SelectedCar { get; set; }
    public int Upgrades { get; set; }
    public int Quality { get; set; } = 2;
    public int BestDrift { get; set; }
    public float BestTime { get; set; }
}

internal static class GraphicsExtensions
{
    public static void FillRoundedRectangle(this Graphics graphics, Brush brush, float x, float y, float width, float height, float radius)
    {
        using var path = new GraphicsPath();
        var d = radius * 2;
        path.AddArc(x, y, d, d, 180, 90); path.AddArc(x + width - d, y, d, d, 270, 90);
        path.AddArc(x + width - d, y + height - d, d, d, 0, 90); path.AddArc(x, y + height - d, d, d, 90, 90);
        path.CloseFigure(); graphics.FillPath(brush, path);
    }
    public static void DrawRoundedRectangle(this Graphics graphics, Pen pen, float x, float y, float width, float height, float radius)
    {
        using var path = new GraphicsPath();
        var d = radius * 2;
        path.AddArc(x, y, d, d, 180, 90); path.AddArc(x + width - d, y, d, d, 270, 90);
        path.AddArc(x + width - d, y + height - d, d, d, 0, 90); path.AddArc(x, y + height - d, d, d, 90, 90);
        path.CloseFigure(); graphics.DrawPath(pen, path);
    }
}
