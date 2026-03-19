import Cocoa
import ApplicationServices

class KeyboardBlocker {
    
    var isBlocking = false
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    
    private static let eventCallback: CGEventTapCallBack = { proxy, type, event, refcon in
        guard let refcon else { return Unmanaged.passRetained(event) }
        
        let blocker = Unmanaged<KeyboardBlocker>.fromOpaque(refcon).takeUnretainedValue()
        guard blocker.isBlocking else { return Unmanaged.passRetained(event) }
        
        let flags   = event.flags
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        
        // Toujours laisser passer ⌥⌘J
        if keyCode == 38 && flags.contains(.maskAlternate) && flags.contains(.maskCommand) {
            return Unmanaged.passRetained(event)
        }
        
        // Bloquer uniquement les combos avec Cmd, Ctrl ou Option
        if flags.contains(.maskCommand) || flags.contains(.maskControl) || flags.contains(.maskAlternate) {
            return nil
        }
        
        return Unmanaged.passRetained(event)
    }
    
    func startBlocking() {
        guard !isBlocking else { return }
        guard AXIsProcessTrusted() else {
            requestPermission()
            return
        }
        
        // Créer le tap seulement si pas déjà créé
        if eventTap == nil {
            let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.flagsChanged.rawValue)
            
            eventTap = CGEvent.tapCreate(
                tap: .cghidEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: CGEventMask(mask),
                callback: KeyboardBlocker.eventCallback,
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            )
            
            if let tap = eventTap {
                runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
                CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
            }
        }
        
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
            isBlocking = true
            print("✅ Blocage activé")
        }
    }
    
    func stopBlocking() {
        guard isBlocking, let tap = eventTap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        isBlocking = false
        print("✅ Blocage désactivé")
    }
    
    func toggle() {
        isBlocking ? stopBlocking() : startBlocking()
    }
    
    private func requestPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }
}
