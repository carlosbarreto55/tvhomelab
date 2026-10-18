import AppKit

/// The Dock icon's quick actions, above macOS's own items.
@MainActor
enum DockMenu {
    enum Action: Equatable {
        case setup
        case turnOn
        case turnOff
        case key(RemoteKey)
    }

    enum Entry: Equatable {
        /// A disabled line, such as the TV's status.
        case info(String)
        case separator
        case action(String, Action)
    }

    static func entries(for model: RemoteModel) -> [Entry] {
        guard let settings = model.settings else { return [.action("Configurar TV…", .setup)] }
        var entries: [Entry] = [.info("\(settings.name) — \(model.status.text)"), .separator]
        if model.power == .on {
            guard model.canSendKeys else { return entries.dropLast() }
            entries += [
                .action("Desligar TV", .turnOff),
                .action("Volume +", .key(.volumeUp)),
                .action("Volume −", .key(.volumeDown)),
                .action("Mudo", .key(.mute)),
            ]
        } else if model.canTurnOn {
            entries.append(.action("Ligar TV", .turnOn))
        } else {
            entries.removeLast()
        }
        return entries
    }

    static func make(_ entries: [Entry], perform: @escaping (Action) -> Void) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        for entry in entries {
            switch entry {
            case .info(let title):
                let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
                item.isEnabled = false
                menu.addItem(item)
            case .separator:
                menu.addItem(.separator())
            case .action(let title, let action):
                menu.addItem(ActionItem(title: title) { perform(action) })
            }
        }
        return menu
    }

    /// A menu item that runs a closure; it is its own target, kept alive by the menu.
    private final class ActionItem: NSMenuItem {
        private let handler: () -> Void

        init(title: String, handler: @escaping () -> Void) {
            self.handler = handler
            super.init(title: title, action: #selector(run), keyEquivalent: "")
            target = self
        }

        @available(*, unavailable)
        required init(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        @objc private func run() {
            handler()
        }
    }
}
