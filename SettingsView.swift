import SwiftUI

struct SettingsView: View {
    @AppStorage(AppSettings.fontSizeKey) private var fontSize: Double = 30
    @AppStorage(AppSettings.fontWeightKey) private var fontWeightName: String = "medium"
    @AppStorage(AppSettings.showProviderKey) private var showProvider: Bool = true
    @AppStorage(AppSettings.offsetKey) private var offset: Double = 0
    @AppStorage(AppSettings.accentKey) private var accentName: String = "red"
    @AppStorage(AppSettings.appearanceKey) private var appearanceMode: String = "system"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Accent colour", selection: $accentName) {
                        ForEach(AppSettings.accentNames, id: \.self) { name in
                            Text(AppSettings.accentLabel(for: name)).tag(name)
                        }
                    }
                    Picker("Appearance", selection: $appearanceMode) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                } header: {
                    Text("Appearance")
                } footer: {
                    Text("Accent colour is used for tabs, buttons, sliders, favorites and highlights. Appearance follows the system setting unless Light or Dark is chosen.")
                }

                Section {
                    VStack(alignment: .leading) {
                        Text("Lyrics font size: \(Int(fontSize)) pt")
                        Slider(value: $fontSize, in: 20...44, step: 1)
                    }
                    Picker("Lyrics font weight", selection: $fontWeightName) {
                        Text("Regular").tag("regular")
                        Text("Medium").tag("medium")
                        Text("Semibold").tag("semibold")
                    }
                    Toggle("Show lyrics provider", isOn: $showProvider)
                    VStack(alignment: .leading) {
                        Text("Lyrics timing offset: \(offset, specifier: "%.1f") s")
                        Slider(value: $offset, in: -2.0...2.0, step: 0.1)
                    }
                } header: {
                    Text("Lyrics")
                } footer: {
                    Text("These settings change the lyrics display immediately. A positive offset moves the highlight later.")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
