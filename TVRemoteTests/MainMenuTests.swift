import XCTest
@testable import TVRemote

@MainActor
final class MainMenuTests: XCTestCase {
    private func item(_ menu: String, _ title: String) -> NSMenuItem? {
        MainMenu.make().items.first { $0.title == menu }?.submenu?.items.first { $0.title == title }
    }

    func testMenus() {
        XCTAssertEqual(MainMenu.make().items.map(\.title), ["Controle TV", "Editar", "Janela"])
    }

    func testQuit() {
        let quit = item("Controle TV", "Sair do Controle TV")
        XCTAssertEqual(quit?.keyEquivalent, "q")
        XCTAssertEqual(quit?.action, #selector(NSApplication.terminate(_:)))
    }

    func testPasteForTheAddressField() {
        let paste = item("Editar", "Colar")
        XCTAssertEqual(paste?.keyEquivalent, "v")
        XCTAssertEqual(paste?.keyEquivalentModifierMask, .command)
        XCTAssertNil(paste?.target, "goes to the first responder")
    }

    func testCloseAndMinimize() {
        XCTAssertEqual(item("Janela", "Fechar")?.keyEquivalent, "w")
        XCTAssertEqual(item("Janela", "Minimizar")?.keyEquivalent, "m")
    }
}
