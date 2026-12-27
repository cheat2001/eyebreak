import SwiftUI

struct AppearanceSettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            Section {
                ThemeGallery(selection: settings.sharedThemeChoice, includesCustom: false) { choice in
                    for surface in ThemeSurface.allCases {
                        settings.setThemeChoice(choice, for: surface)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                SectionHeaderView(title: "Theme", icon: "paintpalette", color: .pink)
            } footer: {
                Text("Applies to the break screen and to ambient and water reminders. To give one of them its own look, use the sections below.")
            }

            ForEach(ThemeSurface.allCases) { surface in
                Section {
                    SurfaceThemeEditor(surface: surface)
                } header: {
                    SectionHeaderView(title: surface.title, icon: "square.on.square", color: .blue)
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct SurfaceThemeEditor: View {
    let surface: ThemeSurface
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        let choice = settings.themeChoice(for: surface)

        ThemeGallery(selection: choice, includesCustom: true) { newChoice in
            settings.setThemeChoice(newChoice, for: surface)
        }
        .padding(.vertical, 4)

        ThemePreviewCard(theme: settings.theme(for: surface))

        if choice == .custom {
            CustomThemeEditor(
                theme: Binding(
                    get: { settings.theme(for: surface) },
                    set: { settings.setCustomTheme($0, for: surface) }
                )
            )
        }
    }
}

struct ThemeGallery: View {
    let selection: ThemeChoice?
    let includesCustom: Bool
    let onSelect: (ThemeChoice) -> Void

    private let columns = [GridItem(.adaptive(minimum: 76, maximum: 110), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            swatch(.standard, name: "Standard") {
                ColorTheme.defaultTheme.backgroundGradient()
            }

            swatch(.random, name: "Random") {
                ZStack {
                    AngularGradient(
                        colors: [.blue, .purple, .pink, .orange, .green, .blue],
                        center: .center
                    )
                    .opacity(0.75)
                    Image(systemName: "shuffle")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }

            ForEach(BuiltInTheme.all) { builtIn in
                swatch(.builtIn(builtIn.id), name: builtIn.name) {
                    ZStack(alignment: .bottomTrailing) {
                        builtIn.theme.backgroundGradient()
                        Circle()
                            .fill(builtIn.theme.accentColor)
                            .frame(width: 10, height: 10)
                            .padding(6)
                    }
                }
            }

            if includesCustom {
                swatch(.custom, name: "Custom") {
                    ZStack {
                        Color.primary.opacity(0.08)
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func swatch<Fill: View>(_ choice: ThemeChoice, name: String, @ViewBuilder fill: () -> Fill) -> some View {
        let isSelected = selection == choice
        return Button { onSelect(choice) } label: {
            VStack(spacing: 5) {
                fill()
                    .frame(height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                    )
                    .padding(3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                    )
                Text(name)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ThemePreviewCard: View {
    let theme: ColorTheme

    var body: some View {
        ZStack {
            theme.backgroundGradient()
            VStack(spacing: 8) {
                Text("Preview")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.textGradient())
                Text("This is how your theme looks")
                    .font(.caption)
                    .foregroundColor(theme.secondaryTextColor.opacity(theme.secondaryTextOpacity))
                Circle()
                    .fill(theme.accentColor)
                    .frame(width: 24, height: 24)
            }
            .padding()
        }
        .frame(height: 100)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }
}

struct CustomThemeEditor: View {
    @Binding var theme: ColorTheme

    var body: some View {
        VStack(spacing: 12) {
            ColorPicker("Background Color", selection: Binding(
                get: { theme.backgroundColor },
                set: { newColor in
                    if let hex = newColor.toHex() {
                        theme.backgroundColorHex = hex
                    }
                }
            ))

            HStack {
                Text("Background Opacity")
                Spacer()
                Text("\(Int(theme.backgroundOpacity * 100))%")
                    .foregroundStyle(.secondary)
            }
            Slider(value: $theme.backgroundOpacity, in: 0.3...1.0)

            ColorPicker("Accent Color", selection: Binding(
                get: { theme.accentColor },
                set: { newColor in
                    if let hex = newColor.toHex() {
                        theme.accentColorHex = hex
                    }
                }
            ))
        }
    }
}
