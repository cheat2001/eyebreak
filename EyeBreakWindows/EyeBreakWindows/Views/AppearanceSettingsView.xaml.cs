using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using EyeBreak.Models;

namespace EyeBreak.Views;

public partial class AppearanceSettingsView : UserControl
{
    private readonly AppSettings _settings = AppSettings.Shared;

    public AppearanceSettingsView()
    {
        InitializeComponent();
        Loaded += (_, _) => BuildAll();
    }

    private void BuildAll()
    {
        BuildGallery(ThemeGallery, null, id =>
        {
            _settings.BreakThemeId = id;
            _settings.AmbientThemeId = id;
            _settings.WaterThemeId = id;
            _settings.Save();
            BuildAll();
        });

        BuildGallery(BreakThemeGallery, _settings.BreakThemeId, id =>
        {
            _settings.BreakThemeId = id;
            _settings.Save();
            BuildAll();
        });
        UpdatePreview(BreakPreview, _settings.BreakTheme);

        BuildGallery(AmbientThemeGallery, _settings.AmbientThemeId, id =>
        {
            _settings.AmbientThemeId = id;
            _settings.Save();
            BuildAll();
        });
        UpdatePreview(AmbientPreview, _settings.AmbientTheme);

        BuildGallery(WaterThemeGallery, _settings.WaterThemeId, id =>
        {
            _settings.WaterThemeId = id;
            _settings.Save();
            BuildAll();
        });
        UpdatePreview(WaterPreview, _settings.WaterTheme);
    }

    private void BuildGallery(WrapPanel panel, string? selectedId, Action<string> onSelect)
    {
        panel.Children.Clear();

        // Standard
        AddSwatch(panel, "standard", "Standard", ColorTheme.Default, selectedId ?? "", onSelect);
        // Random
        AddSwatch(panel, "random", "Random", ColorTheme.Random(), selectedId ?? "", onSelect);

        foreach (var builtIn in BuiltInTheme.All)
            AddSwatch(panel, builtIn.Id, builtIn.Name, builtIn.Theme, selectedId ?? "", onSelect);
    }

    private void AddSwatch(WrapPanel panel, string id, string name, ColorTheme theme, string selectedId, Action<string> onSelect)
    {
        var isSelected = id == selectedId || (string.IsNullOrEmpty(selectedId) && id == "standard");

        var swatch = new Border
        {
            Width = 76, Height = 44,
            CornerRadius = new CornerRadius(8),
            Background = theme.BackgroundGradient,
            BorderThickness = new Thickness(isSelected ? 2.5 : 1),
            BorderBrush = isSelected
                ? (Brush)FindResource("AccentBrush")
                : new SolidColorBrush(Color.FromArgb(30, 0, 0, 0)),
            Margin = new Thickness(0, 0, 8, 0),
            Cursor = System.Windows.Input.Cursors.Hand
        };

        if (id == "random")
        {
            swatch.Background = new LinearGradientBrush(
                new GradientStopCollection
                {
                    new(Colors.Blue, 0), new(Colors.Purple, 0.17), new(Colors.DeepPink, 0.33),
                    new(Colors.Orange, 0.5), new(Colors.Green, 0.67), new(Colors.Blue, 1)
                },
                new Point(0.5, 0), new Point(0.5, 1));
            swatch.Child = new TextBlock
            {
                Text = "",
                FontFamily = new FontFamily("Segoe MDL2 Assets"),
                FontSize = 13, FontWeight = FontWeights.SemiBold,
                Foreground = Brushes.White,
                HorizontalAlignment = HorizontalAlignment.Center,
                VerticalAlignment = VerticalAlignment.Center
            };
        }

        var container = new StackPanel { Margin = new Thickness(0, 0, 4, 10) };
        container.Children.Add(swatch);
        container.Children.Add(new TextBlock
        {
            Text = name,
            FontSize = 11,
            HorizontalAlignment = HorizontalAlignment.Center,
            Foreground = isSelected ? Brushes.Black : (Brush)FindResource("SubtleText"),
            Margin = new Thickness(0, 4, 0, 0)
        });

        swatch.MouseLeftButtonUp += (_, _) => onSelect(id);
        panel.Children.Add(container);
    }

    private static void UpdatePreview(Border preview, ColorTheme theme)
    {
        preview.Background = theme.BackgroundGradient;
    }
}
