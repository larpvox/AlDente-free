//
//  SettingsWindow.swift
//  BatteryScope
//

import AppKit
import SwiftUI

/// The Settings window. Built when opened and thrown away when closed, so
/// its view tree isn't diffing on every refresh for nobody.
@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    static let shared = SettingsWindow()

    private var window: NSWindow?

    func show(monitor: Monitor) {
        if window == nil {
            let w = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 420, height: 620),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            w.title = "BatteryScope Settings"
            w.isReleasedWhenClosed = false
            w.contentViewController = NSHostingController(
                rootView: SettingsView().environmentObject(monitor)
            )
            w.center()
            w.delegate = self
            window = w
        }
        // An accessory app has to bring itself forward, or the window opens
        // behind whatever was active.
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window?.contentViewController = nil
        window = nil
    }
}
