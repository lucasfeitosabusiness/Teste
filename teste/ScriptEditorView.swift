import SwiftUI

struct ScriptEditorView: View {
    @EnvironmentObject var settings: SettingsModel

    var body: some View {
        TextEditor(text: $settings.scriptText)
            .font(.system(size: 12))
            .foregroundColor(.white)
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .padding(8)
    }
}
