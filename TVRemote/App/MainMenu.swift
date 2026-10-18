import AppKit

/// The menu bar menus: the app menu, "Editar" (so the address field can cut,
/// copy and paste) and "Janela".
@MainActor
enum MainMenu {
    static let appName = "Controle TV"

    static func make() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(submenu(appName, appMenu()))
        menu.addItem(submenu("Editar", editMenu()))
        let window = windowMenu()
        menu.addItem(submenu("Janela", window))
        NSApp?.windowsMenu = window
        return menu
    }

    private static func appMenu() -> NSMenu {
        let menu = NSMenu(title: appName)
        menu.addItem(item("Sobre o \(appName)", #selector(NSApplication.orderFrontStandardAboutPanel(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Ocultar \(appName)", #selector(NSApplication.hide(_:)), "h"))
        menu.addItem(item("Ocultar Outros", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]))
        menu.addItem(item("Mostrar Tudo", #selector(NSApplication.unhideAllApplications(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Sair do \(appName)", #selector(NSApplication.terminate(_:)), "q"))
        return menu
    }

    private static func editMenu() -> NSMenu {
        let menu = NSMenu(title: "Editar")
        menu.addItem(item("Desfazer", Selector(("undo:")), "z"))
        menu.addItem(item("Refazer", Selector(("redo:")), "z", [.command, .shift]))
        menu.addItem(.separator())
        menu.addItem(item("Recortar", #selector(NSText.cut(_:)), "x"))
        menu.addItem(item("Copiar", #selector(NSText.copy(_:)), "c"))
        menu.addItem(item("Colar", #selector(NSText.paste(_:)), "v"))
        menu.addItem(item("Selecionar Tudo", #selector(NSText.selectAll(_:)), "a"))
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: "Janela")
        menu.addItem(item("Fechar", #selector(NSWindow.performClose(_:)), "w"))
        menu.addItem(item("Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m"))
        return menu
    }

    private static func submenu(_ title: String, _ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    /// An item sent to the first responder.
    private static func item(_ title: String, _ action: Selector, _ key: String = "",
                             _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }
}
