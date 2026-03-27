import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: SettingsModel

    var body: some View {
        Form {
            Section("Texto") {
                HStack {
                    Text("Tamanho da fonte")
                    Slider(value: $settings.fontSize, in: 10...40, step: 1)
                    Text("\(Int(settings.fontSize))pt")
                        .frame(width: 40)
                }
                ColorPicker("Cor do texto", selection: $settings.textColor)
            }

            Section("Scroll") {
                HStack {
                    Text("Velocidade")
                    Slider(value: $settings.scrollSpeed, in: 0.5...10, step: 0.5)
                    Text(String(format: "%.1f", settings.scrollSpeed))
                        .frame(width: 40)
                }
            }

            Section("Microfone") {
                HStack {
                    Text("Sensibilidade")
                    Slider(value: $settings.micSensitivity, in: 0...1, step: 0.05)
                    Text(String(format: "%.0f%%", settings.micSensitivity * 100))
                        .frame(width: 40)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 400, height: 300)
    }
}
