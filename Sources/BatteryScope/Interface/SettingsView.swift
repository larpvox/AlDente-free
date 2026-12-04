//
//  SettingsView.swift
//  BatteryScope
//
//  The set-once options, in their own window so the panel stays short.
//

import Foundation
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var monitor: Monitor

    private var calibrationRunning: Bool {
        monitor.calibrationPhase == .discharging || monitor.calibrationPhase == .charging
    }

    private var lastCalibrationText: String {
        guard let date = monitor.lastCalibration else {
            return "Never run. Worth doing every few weeks if you rarely take the battery through its full range."
        }
        let days = Int(Date().timeIntervalSince(date) / 86400)
        if days == 0 { return "Last run today." }
        if days == 1 { return "Last run yesterday." }
        if days > 30 {
            return "Last run \(days) days ago. A run every few weeks keeps the fuel gauge honest."
        }
        return "Last run \(days) days ago."
    }

    private var sailingStateText: String {
        guard monitor.sailingEnabled else { return "Off" }
        let floor = max(20, monitor.effectiveCeiling - monitor.sailingRange)
        if monitor.sailingHolding {
            return String(format: "Holding, drifting to %.0f%%", floor)
        }
        return String(format: "Charging to %.0f%%", monitor.effectiveCeiling)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Card("Discharge") {
                    Picker("", selection: $monitor.dischargeMethod) {
                        ForEach(DischargeMethod.allCases) { Text($0.label).tag($0) }
                    }
                    .labelsHidden()
                    .pickerStyle(.radioGroup)
                    .disabled(!monitor.chargeControlAvailable)
                    Text(monitor.dischargeMethod.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Toggle("Keep the Mac awake while discharging", isOn: $monitor.keepAwakeWhileDischarging)
                        .font(.callout)
                        .disabled(!monitor.chargeControlAvailable)
                    Toggle("Discharge down to the limit automatically", isOn: $monitor.autoDischargeEnabled)
                        .font(.callout)
                        .disabled(!monitor.chargeLimitEnabled || !monitor.chargeControlAvailable)
                }

                Card("Menu bar") {
                    ForEach(Monitor.MenuBarField.allCases) { field in
                        Toggle(field.label, isOn: monitor.binding(for: field))
                            .font(.callout)
                    }
                }

                Card("Refresh rate", info: "Power: watts, volts, amps and temperature, including the menu bar. Everything else: health, capacity, cycles and the app list, which change slowly.") {
                    HStack {
                        Text("Power")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .frame(width: 100, alignment: .leading)
                        Slider(value: $monitor.refreshSeconds, in: 1...30, step: 1)
                        Text(String(format: "%.0fs", monitor.refreshSeconds))
                            .font(.callout.monospacedDigit())
                            .frame(width: 40, alignment: .trailing)
                    }
                    HStack {
                        Text("Everything else")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .frame(width: 100, alignment: .leading)
                        Slider(value: $monitor.slowSeconds, in: 15...300, step: 15)
                        Text(String(format: "%.0fs", monitor.slowSeconds))
                            .font(.callout.monospacedDigit())
                            .frame(width: 40, alignment: .trailing)
                    }
                    Toggle("With the panel closed, only do what the menu bar needs", isOn: $monitor.idleSlowdown)
                        .font(.callout)
                }

                Card("Calibration", info: "Drains to 15%, then charges to 100% to recalibrate the fuel gauge. Takes most of a day.") {
                    if calibrationRunning {
                        Text(monitor.calibrationMessage ?? "Running")
                            .font(.callout)
                        ProgressView()
                            .progressViewStyle(.linear)
                        Button("Stop calibration") { monitor.cancelCalibration() }
                    } else {
                        if let message = monitor.calibrationMessage {
                            Text(message)
                                .font(.callout)
                                .foregroundStyle(monitor.calibrationPhase == .aborted ? .orange : .secondary)
                        }
                        Text(lastCalibrationText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if monitor.macOSLimit != nil {
                            Text("Turn off Charge Limit in System Settings › Battery first, or calibration can't reach 100%.")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        Button("Start calibration") { monitor.startCalibration() }
                            .disabled(!monitor.chargeControlAvailable || monitor.macOSLimit != nil)
                    }
                }

                Card("Charge control state", info: "What the hardware reports right now, for checking that a pause or a cut actually took. Reset hands charging back to macOS as if BatteryScope weren't installed.") {
                    Row("Charging inhibited", Format.yesNo(monitor.snapshot.chargingInhibited))
                    Row("Adapter disabled", Format.yesNo(monitor.snapshot.adapterDisabled))
                    Row("Sailing", sailingStateText)
                    Row("macOS charge limit", monitor.macOSLimit.map { String(format: "On, %.0f%%", $0) } ?? "Off")
                    Row("Control method", ChargeControl.keySet.rawValue)
                    Button("Reset to stock behaviour") { monitor.resetChargeControl() }
                        .disabled(!monitor.chargeControlAvailable)
                }
            }
            .padding(16)
        }
        .frame(width: 420, height: 620)
    }
}
