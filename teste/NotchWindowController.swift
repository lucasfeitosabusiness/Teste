import AppKit
import SwiftUI

class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

class NotchWindowController: NSWindowController {
    private let settingsModel: SettingsModel

    static let panelWidth: CGFloat = 180
    static let panelHeight: CGFloat = 110

    init(settingsModel: SettingsModel) {
        self.settingsModel = settingsModel

        guard let screen = NSScreen.main else {
            let panel = NotchPanel()
            super.init(window: panel)
            return
        }

        let screenFrame = screen.frame
        let x = screenFrame.midX - NotchWindowController.panelWidth / 2
        // Y=0 in Figma = topo da tela; AppKit tem origem no canto inferior esquerdo
        let y = screenFrame.maxY - NotchWindowController.panelHeight

        let panel = NotchPanel(
            contentRect: NSRect(x: x, y: y, width: NotchWindowController.panelWidth, height: NotchWindowController.panelHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isFloatingPanel = true
        panel.level = .mainMenu + 1
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.sharingType = .none
        panel.ignoresMouseEvents = false

        let contentView = NotchContentView()
            .environmentObject(settingsModel)

        panel.contentView = NSHostingView(rootView: contentView)

        super.init(window: panel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        window?.orderFrontRegardless()
    }
}

struct NotchContentView: View {
    @EnvironmentObject var settings: SettingsModel

    var body: some View {
        ZStack {
            // Cantos superiores retos, cantos inferiores arredondados (17pt) — igual ao Figma
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 17,
                bottomTrailingRadius: 17,
                topTrailingRadius: 0
            )
            .fill(Color.black.opacity(0.88))

            TeleprompterView()
                .environmentObject(settings)
        }
        .frame(width: NotchWindowController.panelWidth, height: NotchWindowController.panelHeight)
    }
}
