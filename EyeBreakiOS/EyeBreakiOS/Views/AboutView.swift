import SwiftUI

struct AboutView: View {
    @EnvironmentObject var settings: AppSettings

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    Image(systemName: "eye.trianglebadge.exclamationmark")
                        .font(.system(size: 56))
                        .foregroundStyle(.blue)
                        .padding(.bottom, 4)

                    Text("EyeBreak")
                        .font(.system(size: 22, weight: .semibold))

                    Text("Version \(appVersion)")
                        .font(.callout)
                        .foregroundStyle(.secondary)

                    Text("Regular breaks for healthier eyes, built on the 20-20-20 rule:\nevery 20 minutes, look 20 feet away for 20 seconds.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .listRowBackground(Color.clear)

            Section {
                aboutLink(title: "Website", detail: "eyebreak2.web.app", url: "https://eyebreak2.web.app")
                aboutLink(title: "Release Notes", detail: "What's new in each version", url: "https://github.com/cheat2001/eyebreak/releases")
                aboutLink(title: "Source Code", detail: "github.com/cheat2001/eyebreak", url: "https://github.com/cheat2001/eyebreak")
                aboutLink(title: "Report an Issue", detail: "Bugs and feature requests", url: "https://github.com/cheat2001/eyebreak/issues")
            } header: {
                SectionHeaderView(title: "Links", icon: "link", color: .blue)
            }

            Section {
                VStack(spacing: 4) {
                    Text("Free and open source under the MIT License.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Your settings and statistics stay on this device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
                .padding(.vertical, 8)
            }
            .listRowBackground(Color.clear)
        }
        .formStyle(.grouped)
    }

    private func aboutLink(title: String, detail: String, url: String) -> some View {
        if let destination = URL(string: url) {
            return AnyView(
                Link(destination: destination) {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(title)
                                .foregroundStyle(.primary)
                            Text(detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
            )
        }
        return AnyView(EmptyView())
    }
}
