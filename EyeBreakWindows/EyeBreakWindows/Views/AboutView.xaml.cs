using System.Diagnostics;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;

namespace EyeBreak.Views;

public partial class AboutView : UserControl
{
    public AboutView()
    {
        InitializeComponent();
        var version = Assembly.GetExecutingAssembly().GetName().Version;
        VersionText.Text = $"Version {version?.Major}.{version?.Minor}.{version?.Build}";
    }

    private static void OpenUrl(string url)
    {
        try { Process.Start(new ProcessStartInfo(url) { UseShellExecute = true }); }
        catch { }
    }

    private void Website_Click(object sender, RoutedEventArgs e) =>
        OpenUrl("https://eyebreak2.web.app");

    private void Source_Click(object sender, RoutedEventArgs e) =>
        OpenUrl("https://github.com/cheat2001/eyebreak");

    private void Issues_Click(object sender, RoutedEventArgs e) =>
        OpenUrl("https://github.com/cheat2001/eyebreak/issues");
}
