//
//  Header.swift
//  BatteryScope
//

import Foundation
import SwiftUI

// MARK: - Header

struct Header: View {
    @EnvironmentObject var monitor: Monitor

    var body: some View {
        let snap = monitor.snapshot
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: monitor.stateSymbol)
                .font(.system(size: 26))
                .foregroundStyle(tint)

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(percentText)
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    if let other = otherPercent {
                        Text(other)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Text("v\(Updater.shared.currentVersion)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .help("BatteryScope version")
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var percentText: String {
        guard let p = monitor.effectivePercent else { return "--" }
        // Only show a decimal when the source actually has one. A battery
        // management system reporting whole numbers shouldn't look precise.
        return p == p.rounded()
            ? String(format: "%.0f%%", p)
            : String(format: "%.1f%%", p)
    }

    /// Whichever figure isn't currently on display, shown small beside it.
    private var otherPercent: String? {
        let snap = monitor.snapshot
        if monitor.useHardwarePercent {
            guard let shown = snap.displayedPercent else { return nil }
            return String(format: "macOS says %.0f%%", shown)
        }
        guard let hardware = snap.hardwarePercent,
              let shown = snap.displayedPercent,
              abs(hardware - shown) >= 0.5 else { return nil }
        return String(format: "battery reports %.0f%%", hardware)
    }

    /// One line that says what is actually happening: where the power is
    /// coming from and what the battery is doing, then why, if there's a reason.
    private var subtitle: String {
        var parts = statusParts
        if let note = monitor.lastHelperMessage { parts.append(note) }
        return parts.joined(separator: " · ")
    }

    private var statusParts: [String] {
        let snap = monitor.snapshot
        guard snap.batteryInstalled else { return ["No battery"] }
        let left = monitor.estimatedMinutesLeft.map { "\(Format.duration($0)) left" }

        // A cut adapter reads as unplugged on newer macOS; say why.
        if snap.adapterDisabled == true {
            return ["On battery, charger cut"] + [left].compactMap { $0 }
        }
        guard snap.isPluggedIn else {
            return ["On battery"] + [left].compactMap { $0 }
        }
        if snap.isCharging {
            var parts = ["Charging"]
            if let m = monitor.estimatedMinutesToFull {
                let target = monitor.chargeTarget
                parts.append("\(Format.duration(m)) to " + (target >= 100 ? "full" : String(format: "%.0f%%", target)))
            }
            if let w = snap.batteryWatts, w >= 0.5 {
                parts.append(String(format: "%.0f W into battery", w))
            }
            return parts
        }
        let holding = monitor.holdEnabled || monitor.sailingHolding || snap.chargingInhibited == true
        if holding, let p = monitor.effectivePercent {
            return [String(format: "Holding at %.0f%%", p), "running on the charger"]
        }
        return [snap.fullyCharged ? "Charged" : "Not charging", "running on the charger"]
    }

    private var tint: Color {
        let snap = monitor.snapshot
        if snap.isCharging { return .green }
        if snap.isPluggedIn { return .blue }
        if let p = monitor.effectivePercent, p < 20 { return .red }
        return .primary
    }
}
