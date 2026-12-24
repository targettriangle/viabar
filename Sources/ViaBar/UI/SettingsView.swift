import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: VIADeviceModel
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section("Keyboard definition") {
                if let def = store.definition {
                    LabeledContent("Name", value: def.name)
                    LabeledContent("USB ID", value: String(format: "%04X:%04X", def.vendorID, def.productID))
                    LabeledContent("Key matrix", value: "\(def.matrixRows) rows × \(def.matrixCols) columns")
                    LabeledContent("Custom keycodes", value: "\(def.customKeycodes.count)")
                    if let url = store.definitionURL {
                        LabeledContent("File", value: url.lastPathComponent)
                    }
                } else {
                    Text("No definition loaded").foregroundStyle(.secondary)
                }
            }

            Section("Advanced") {
                if store.isConnected {
                    LabeledContent("VIA protocol", value: "\(store.protocolVersion)"
                                   + (store.protocolVersion >= 12 ? " (QMK 0.19+ keycodes)" : " (classic keycodes)"))
                }
                if store.isConnected, store.protocolVersion < 12 {
                    Picker("Custom keycode base", selection: $store.customKeycodeBase) {
                        Text("0x5F80 (classic VIA)").tag(UInt16(0x5F80))
                        Text("0x7E00 (VIA v1.2)").tag(UInt16(0x7E00))
                        Text("0x7F00 (VIA v2+)").tag(UInt16(0x7F00))
                    }
                    Text("Change this only if the keyboard's special keys show the wrong names.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Button("Reset Keymap to Defaults…", role: .destructive) {
                    confirmReset = true
                }
                .disabled(!store.isConnected)
                .confirmationDialog("Reset the keyboard to its defaults?", isPresented: $confirmReset) {
                    Button("Reset", role: .destructive) { store.resetKeymap() }
                } message: {
                    Text("This erases your changes to every layer on the keyboard. Save a profile first if you want them back later.")
                }
            }

        }
        .formStyle(.grouped)
        .padding(.bottom, 8)
    }
}
