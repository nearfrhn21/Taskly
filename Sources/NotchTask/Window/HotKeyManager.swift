import Foundation
import Carbon
import AppKit

public final class HotKeyManager {
    public static let shared = HotKeyManager()

    private var hotKeyRef: EventHotKeyRef?
    public var onHotKeyTriggered: (() -> Void)?

    private init() {}

    public func registerDefault() {
        // Space is 49, optionKey modifier
        register(keyCode: 49, modifiers: UInt32(optionKey))
    }

    public func register(keyCode: UInt32 = 49, modifiers: UInt32 = UInt32(optionKey)) {
        // Unregister existing if any
        unregister()

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let handler: EventHandlerUPP = { _, theEvent, _ -> OSStatus in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                theEvent,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )

            if status == noErr && hotKeyID.signature == OSType(0x4E544348) { // 'NTCH'
                DispatchQueue.main.async {
                    HotKeyManager.shared.onHotKeyTriggered?()
                }
            }
            return noErr
        }

        InstallEventHandler(GetApplicationEventTarget(), handler, 1, &eventType, nil, nil)

        let hotKeyID = EventHotKeyID(signature: OSType(0x4E544348), id: 1)
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status != noErr {
            print("Failed to register global hotkey with status: \(status)")
        }
    }

    public func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }
}
