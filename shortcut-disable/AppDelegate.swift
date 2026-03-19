import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    
    var statusItem: NSStatusItem?
    let blocker = KeyboardBlocker()
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusBar()
        setupGlobalShortcut()
        // L'app démarre INACTIVE — pas de blocage au lancement
    }
    
    // MARK: - Status Bar
    
    func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateUI()
        
        let menu = NSMenu()
        
        let toggleItem = NSMenuItem(title: "Activer le blocage", action: #selector(toggleBlocking), keyEquivalent: "")
        toggleItem.tag = 1
        menu.addItem(toggleItem)
        
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quitter", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        
        statusItem?.menu = menu
    }
    
    func updateUI() {
        guard let button = statusItem?.button else { return }
        
        if blocker.isBlocking {
            button.image = NSImage(systemSymbolName: "keyboard.badge.ellipsis", accessibilityDescription: nil)
            button.contentTintColor = NSColor.systemRed
            statusItem?.menu?.item(withTag: 1)?.title = "Désactiver le blocage"
        } else {
            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
            button.contentTintColor = NSColor.controlTextColor
            statusItem?.menu?.item(withTag: 1)?.title = "Activer le blocage"
        }
        
        button.image?.isTemplate = false
    }
    
    @objc func toggleBlocking() {
        blocker.toggle()
        updateUI()
    }
    
    // MARK: - Raccourci global ⌥⌘J
    
    func setupGlobalShortcut() {
        // Monitor local (quand l'app est au premier plan)
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.isToggleShortcut(event) == true {
                self?.toggleBlocking()
                return nil
            }
            return event
        }
        
        // Monitor global (quand l'app est en arrière-plan)
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.isToggleShortcut(event) == true {
                DispatchQueue.main.async { self?.toggleBlocking() }
            }
        }
    }
    
    private func isToggleShortcut(_ event: NSEvent) -> Bool {
        return event.keyCode == 38
            && event.modifierFlags.contains(.command)
            && event.modifierFlags.contains(.option)
    }
}
