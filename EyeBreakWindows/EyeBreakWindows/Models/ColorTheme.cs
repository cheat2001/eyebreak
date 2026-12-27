using System.Windows.Media;

namespace EyeBreak.Models;

public class ColorTheme
{
    public string BackgroundColorHex { get; set; } = "#5B7FCF";
    public double BackgroundOpacity { get; set; } = 0.75;
    public string TextColorHex { get; set; } = "#FFFFFF";
    public double TextOpacity { get; set; } = 0.95;
    public string SecondaryTextColorHex { get; set; } = "#FFFFFF";
    public double SecondaryTextOpacity { get; set; } = 0.75;
    public string AccentColorHex { get; set; } = "#5DADE2";
    public double AccentOpacity { get; set; } = 0.8;

    public Color BackgroundColor => ParseHex(BackgroundColorHex);
    public Color TextColor => ParseHex(TextColorHex);
    public Color SecondaryTextColor => ParseHex(SecondaryTextColorHex);
    public Color AccentColor => ParseHex(AccentColorHex);

    public SolidColorBrush BackgroundBrush => new(BackgroundColor) { Opacity = BackgroundOpacity };
    public SolidColorBrush TextBrush => new(TextColor) { Opacity = TextOpacity };
    public SolidColorBrush SecondaryTextBrush => new(SecondaryTextColor) { Opacity = SecondaryTextOpacity };
    public SolidColorBrush AccentBrush => new(AccentColor) { Opacity = AccentOpacity };

    public LinearGradientBrush BackgroundGradient => new(
        new GradientStopCollection
        {
            new(Color.FromArgb((byte)(BackgroundOpacity * 255), BackgroundColor.R, BackgroundColor.G, BackgroundColor.B), 0),
            new(Color.FromArgb((byte)(BackgroundOpacity * 0.85 * 255), BackgroundColor.R, BackgroundColor.G, BackgroundColor.B), 0.5),
            new(Color.FromArgb((byte)(BackgroundOpacity * 0.9 * 255), BackgroundColor.R, BackgroundColor.G, BackgroundColor.B), 1)
        },
        new System.Windows.Point(0, 0),
        new System.Windows.Point(1, 1)
    );

    public static ColorTheme Default => new()
    {
        BackgroundColorHex = "#5B7FCF",
        BackgroundOpacity = 0.75,
        TextColorHex = "#FFFFFF",
        TextOpacity = 0.95,
        SecondaryTextColorHex = "#FFFFFF",
        SecondaryTextOpacity = 0.75,
        AccentColorHex = "#5DADE2",
        AccentOpacity = 0.8
    };

    public static ColorTheme WaterDefault => new()
    {
        BackgroundColorHex = "#4D99CC",
        BackgroundOpacity = 0.75,
        TextColorHex = "#FFFFFF",
        TextOpacity = 0.95,
        SecondaryTextColorHex = "#FFFFFF",
        SecondaryTextOpacity = 0.75,
        AccentColorHex = "#66CCFF",
        AccentOpacity = 0.85
    };

    public static ColorTheme Random()
    {
        var palette = RandomColorPalette.Generate();
        return new ColorTheme
        {
            BackgroundColorHex = palette.Primary,
            BackgroundOpacity = 0.75,
            TextColorHex = "#FFFFFF",
            TextOpacity = 0.95,
            SecondaryTextColorHex = "#FFFFFF",
            SecondaryTextOpacity = 0.75,
            AccentColorHex = palette.Accent,
            AccentOpacity = 0.85
        };
    }

    private static Color ParseHex(string hex)
    {
        hex = hex.TrimStart('#');
        if (hex.Length == 6)
        {
            return Color.FromRgb(
                Convert.ToByte(hex[..2], 16),
                Convert.ToByte(hex[2..4], 16),
                Convert.ToByte(hex[4..6], 16)
            );
        }
        return Colors.White;
    }
}

public class BuiltInTheme
{
    public string Id { get; }
    public string Name { get; }
    public ColorTheme Theme { get; }

    private BuiltInTheme(string id, string name, string background, string accent)
    {
        Id = id;
        Name = name;
        Theme = new ColorTheme
        {
            BackgroundColorHex = background,
            BackgroundOpacity = 0.78,
            TextColorHex = "#FFFFFF",
            TextOpacity = 0.96,
            SecondaryTextColorHex = "#FFFFFF",
            SecondaryTextOpacity = 0.76,
            AccentColorHex = accent,
            AccentOpacity = 0.9
        };
    }

    public static readonly BuiltInTheme[] All =
    [
        new("ocean", "Ocean", "#1F6FB2", "#6FCBF2"),
        new("forest", "Forest", "#1E7A4C", "#7FDCA4"),
        new("sunset", "Sunset", "#C2543A", "#F7B267"),
        new("lavender", "Lavender", "#6A4BB5", "#C3B1F7"),
        new("rose", "Rose", "#B33A6B", "#F7B2CB"),
        new("sand", "Sand", "#8A6A45", "#EDD09C"),
        new("midnight", "Midnight", "#1B2440", "#8AA6FF"),
        new("graphite", "Graphite", "#2B2F36", "#B4BECC")
    ];

    public static BuiltInTheme? Named(string id) =>
        All.FirstOrDefault(t => t.Id == id);
}

public class RandomColorPalette
{
    public string Primary { get; init; } = "";
    public string Accent { get; init; } = "";

    private static readonly (string primary, string accent)[] Palettes =
    [
        ("#FF6B6B", "#4ECDC4"),
        ("#6C5CE7", "#FD79A8"),
        ("#00B894", "#FDCB6E"),
        ("#0984E3", "#00CEC9"),
        ("#E17055", "#74B9FF"),
        ("#FD7272", "#FFA502"),
        ("#FF7979", "#FDCB6E"),
        ("#FF6348", "#FF9FF3"),
        ("#FF6B9D", "#FFC312"),
        ("#5F27CD", "#00D2D3"),
        ("#341F97", "#54A0FF"),
        ("#2C3E50", "#3498DB"),
        ("#1B9CFC", "#55E6C1"),
        ("#6C5CE7", "#A29BFE"),
        ("#00B894", "#55EFC4"),
        ("#0984E3", "#74B9FF"),
        ("#FF7675", "#FD79A8"),
        ("#27AE60", "#F39C12"),
        ("#16A085", "#E67E22"),
        ("#2ECC71", "#F1C40F"),
        ("#1ABC9C", "#E74C3C")
    ];

    private static readonly Random _rng = new();

    public static RandomColorPalette Generate()
    {
        var p = Palettes[_rng.Next(Palettes.Length)];
        return new RandomColorPalette { Primary = p.primary, Accent = p.accent };
    }
}
