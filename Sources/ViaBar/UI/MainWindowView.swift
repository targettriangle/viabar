import SwiftUI

/// The main window: devices in a sidebar, the selected device's configuration on the right.
struct MainWindowView: View {
    @EnvironmentObject var hub: DeviceHub

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(
                get: { hub.selectedDeviceID == MainWindow.actionsID ? MainWindow.actionsID : hub.selectedDevice?.id },
                set: { hub.selectedDeviceID = $0 }
            )) {
                Section("Devices") {
                    if hub.devices.isEmpty {
                        Text("None connected")
                            .foregroundStyle(.secondary)
                            .selectionDisabled()
                    }
                    ForEach(hub.devices) { device in
                        DeviceRow(device: device)
                            .tag(device.id)
                    }
                }
                Section("Automation") {
                    Label("Actions", systemImage: "bolt.fill")
                        .padding(.vertical, 4)
                        .tag(MainWindow.actionsID)
                }
            }
            .navigationSplitViewColumnWidth(min: 245, ideal: 260)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    if !hub.statusMessage.isEmpty {
                        Text(hub.statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        hub.importDefinition()
                    } label: {
                        Label("Add VIA Keyboard…", systemImage: "plus")
                    }
                    .buttonStyle(.borderless)
                    .help("Import a VIA definition JSON for another keyboard")
                    Text("ViaBar \(AppInfo.version)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
            }
        } detail: {
            VStack(spacing: 0) {
            if !hub.fileWarnings.isEmpty {
                FileWarningsBanner(warnings: hub.fileWarnings)
            }
            if hub.needsInputMonitoring, hub.selectedDevice != nil, hub.selectedDeviceID != MainWindow.actionsID {
                Banner(symbol: "lock.shield.fill") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Allow Input Monitoring").font(.headline)
                        InputMonitoringHelp()
                    }
                }
            }
            Group {
                if hub.selectedDeviceID == MainWindow.actionsID {
                    ActionsView()
                } else {
                switch hub.selectedDevice {
                case .via(let keyboard):
                    VIADeviceView()
                        .environmentObject(keyboard)
                        .id(keyboard.id)
                case .pad(let pad):
                    PadDeviceView(pad: pad)
                        .id(pad.id)
                case nil:
                    GettingStartedView()
                }
                }
            }
            .frame(minWidth: 780, minHeight: 620)
            }
        }
        .onAppear {
            // Show in the Dock and Cmd-Tab while the window is open.
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        }
        .onDisappear {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

private struct DeviceRow: View {
    let device: AnyDevice

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: device.symbol)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(device.name)
                    .lineLimit(1)
                Text(device.isConnected ? "Connected" : "Not connected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Circle()
                .fill(device.isConnected ? Color.green : Color.secondary.opacity(0.4))
                .frame(width: 7, height: 7)
        }
        .padding(.vertical, 2)
    }
}

/// Files under ~/.config/viabar that couldn't be read (usually a hand-editing mistake).
private struct FileWarningsBanner: View {
    @EnvironmentObject var hub: DeviceHub
    let warnings: [String]

    var body: some View {
        Banner(symbol: "exclamationmark.triangle.fill") {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(warnings, id: \.self) { Text($0) }
                }
                .textSelection(.enabled)
                Spacer()
                Button("Show Folder") { hub.revealConfigFolder() }
            }
        }
    }
}

/// An orange strip across the top of the window for something that needs attention.
private struct Banner<Content: View>: View {
    let symbol: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(.orange)
            content
                .font(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
    }
}
