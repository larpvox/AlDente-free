//
//  ControlTab.swift
//  BatteryScope
//
//  The controls you reach for day to day. Everything set once and left
//  alone lives in the Settings window instead.
//

import Foundation
import SwiftUI

// MARK: - Control

struct ControlTab: View {
    @EnvironmentObject var monitor: Monitor

    private var ceiling: Double { monitor.effectiveCeiling }

    private var sailingFloor: Double {
        max(20, ceiling - monitor.sailingRange)
    }

    private var calibrationRunning: Bool {
        monitor.calibrationPhase == .discharging || monitor.calibrationPhase == .charging
    }

    /// Hold mode takes over from the limit and Sailing while it's on.
    private var limitsActive: Bool {
        monitor.chargeControlAvailable && !monitor.holdEnabled
    }

    private var limitInfo: String {
        var text = "Sailing charges to the limit, then won't charge again until the battery is below the bottom of the band: one proper charge instead of topping up every time it slips a point.\n\nOn the charger the Mac runs off the outlet and the battery is barely used, so it can sit at the top for days. That's normal: the band only comes into play once the battery is actually used, such as time unplugged."
        if let mac = monitor.macOSLimit {
            text += String(format: "\n\nmacOS's own Charge Limit is %.0f%%. BatteryScope can stop lower; to go higher, change it in System Settings › Battery.", mac)
        }
        return text
    }

    var body: some View {
        if !monitor.helperInstalled {
            Card("Charge control not installed") {
                Text("Needs the helper: run ./make.sh install.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }

        if calibrationRunning {
            Card("Calibration") {
                Text(monitor.calibrationMessage ?? "Running")
                    .font(.callout)
                ProgressView()
                    .progressViewStyle(.linear)
                Button("Stop calibration") { monitor.cancelCalibration() }
            }
        }

        Card("Hold charge", info: "Stops charging and keeps the battery at the level it's at when you switch this on. The Mac runs off the outlet, like a desktop. If a heavy load or time unplugged pulls it 3 points under, it's charged back up to that level.\n\nThe charge limit and Sailing are paused while this is on.") {
            Toggle("Hold at the current charge", isOn: $monitor.holdEnabled)
                .disabled(!monitor.chargeControlAvailable)
            if monitor.holdEnabled, let level = monitor.holdLevel {
                Text(String(format: "Holding at %.0f%%, running off the outlet.", level))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }

        Card("Charge limit and sailing", info: limitInfo) {
            Toggle("Limit charging below full", isOn: $monitor.chargeLimitEnabled)
                .disabled(!limitsActive)
            HStack {
                Slider(value: $monitor.chargeLimit, in: 20...100, step: 1)
                Text(String(format: "%.0f%%", monitor.chargeLimit))
                    .font(.callout.monospacedDigit())
                    .frame(width: 44, alignment: .trailing)
            }
            .disabled(!monitor.chargeLimitEnabled || !limitsActive)

            Toggle("Sailing Mode", isOn: $monitor.sailingEnabled)
                .disabled(!limitsActive)
            HStack {
                Text("Drift band")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(width: 78, alignment: .leading)
                Slider(value: $monitor.sailingRange, in: 2...10, step: 1)
                Text(String(format: "%.0f pts", monitor.sailingRange))
                    .font(.callout.monospacedDigit())
                    .frame(width: 48, alignment: .trailing)
            }
            .disabled(!monitor.sailingEnabled || !limitsActive)
            if monitor.sailingEnabled {
                Text(String(format: "Charges to %.0f%%, then not again until below %.0f%%.", ceiling, sailingFloor))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button(String(format: monitor.topUpArmed ? "Topping up to %.0f%%\u{2026}" : "Top up to %.0f%% once",
                          monitor.macOSLimit ?? 100)) {
                monitor.topUpArmed.toggle()
            }
            .disabled(!monitor.chargeControlAvailable)
        }

        Card("Heat protection", info: String(format: "Pauses charging while the battery is at or above this temperature, and resumes once it has cooled %.0f\u{00B0}C below it.", Monitor.heatResumeMargin)) {
            Toggle("Pause charging when hot", isOn: $monitor.heatProtectionEnabled)
                .disabled(!monitor.chargeControlAvailable)
            HStack {
                Slider(value: $monitor.heatProtectionCelsius, in: 30...45, step: 1)
                Text(String(format: "%.0f\u{00B0}C", monitor.heatProtectionCelsius))
                    .font(.callout.monospacedDigit())
                    .frame(width: 44, alignment: .trailing)
            }
            .disabled(!monitor.heatProtectionEnabled || !monitor.chargeControlAvailable)
        }
    }
}
