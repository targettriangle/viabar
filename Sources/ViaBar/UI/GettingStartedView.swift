import SwiftUI

/// What to do when ViaBar has no device to show: usually the first run.
struct GettingStartedView: View {
    @EnvironmentObject var hub: DeviceHub

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 8) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 96, height: 96)
                        .accessibilityHidden(true)
                    Text("Connect a keyboard or macro pad")
                        .font(.title.weight(.semibold))
                    Text("ViaBar finds it as soon as you plug it in.")
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 22) {
                    step("cable.connector", "Use a USB cable") {
                        Text("ViaBar works with VIA keyboards and SIDE-KEYBOARD macro pads. Most wireless dongles don't pass settings through, so use the cable while you make changes.")
                    }
                    if !InputMonitoring.isAllowed {
                        step("lock.shield", "Allow Input Monitoring") {
                            InputMonitoringHelp()
                        }
                    }
                    step("doc.badge.plus", "Add your keyboard's definition") {
                        Text("The Epomaker Split 70 and SIDE-KEYBOARD pads work straight away. Any other VIA keyboard needs its VIA definition, a JSON file from the keyboard's maker or the VIA collection.")
                        HStack {
                            Button("Add VIA Keyboard…") { hub.importDefinition() }
                            Link("Browse VIA Definitions",
                                 destination: URL(string: "https://github.com/the-via/keyboards/tree/master/v3")!)
                                .foregroundStyle(.tint)
                        }
                    }
                }
                .frame(maxWidth: 520)
            }
            .padding(40)
            .frame(maxWidth: .infinity)
        }
    }

    private func step(_ symbol: String, _ title: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                content()
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Why Input Monitoring is needed, with buttons to turn it on.
struct InputMonitoringHelp: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("macOS protects everything that belongs to a keyboard, including its settings. ViaBar needs this permission to read and change them. It doesn't record what you type.")
            Text("Turn on ViaBar in the list, then reopen it.")
            HStack {
                Button("Open System Settings") { InputMonitoring.openSettings() }
                Button("Reopen ViaBar") { InputMonitoring.relaunch() }
            }
        }
    }
}
