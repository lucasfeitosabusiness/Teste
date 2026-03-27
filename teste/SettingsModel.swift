import SwiftUI
import Combine

class SettingsModel: ObservableObject {
    @AppStorage("scriptText")      var scriptText: String = ""
    @AppStorage("fontSize")        var fontSize: Double = 14
    @AppStorage("scrollSpeed")     var scrollSpeed: Double = 0.8
    @AppStorage("micSensitivity")  var micSensitivity: Double = 0.5
    @AppStorage("lineSpacing")     var lineSpacing: Double = 8

    @Published var textColor: Color = .white

    init() {}
}
