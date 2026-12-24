import SwiftUI

struct ConfigureView: View {
    @EnvironmentObject var store: VIADeviceModel

    var body: some View {
        VStack(spacing: 8) {
            if !store.isConnected {
                KeyboardNotConnectedView()
            } else {
                layerPicker
                KeyboardGridView(unit: keyUnit)
                    .frame(maxWidth: .infinity)
                if let error = store.keymapError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
                Divider()
                if store.selectedKey != nil {
                    KeyEditorView()
                } else {
                    Text("Select a key to change what it does. Changes are saved to the keyboard straight away.")
                        .foregroundStyle(.secondary)
                        .padding(.top, 12)
                }
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { available = $0 }
    }

    @State private var available = CGSize(width: 800, height: 700)

    /// Height kept for the layer picker and the key editor.
    private static let reservedHeight: CGFloat = 370

    /// 1u key size that fits the window and leaves room for the key editor,
    /// between 34 and 72 points.
    private var keyUnit: CGFloat {
        guard let layout = store.definition?.layout else { return 40 }
        let unit = min((available.width - 40) / CGFloat(max(layout.width, 1)),
                       (available.height - Self.reservedHeight) / CGFloat(max(layout.height, 1)))
        return min(72, max(34, unit.rounded(.down)))
    }

    private var layerPicker: some View {
        HStack {
            Text("Layer")
                .font(.subheadline)
            Picker("", selection: $store.selectedLayer) {
                ForEach(0..<max(store.layerCount, 1), id: \.self) { layer in
                    Text("\(layer) · \(store.layerName(layer))").tag(layer)
                }
            }
            .pickerStyle(.segmented)
            .controlSize(.large)
            .frame(maxWidth: 520)
            .labelsHidden()
            Spacer()
            if store.isLoadingKeymap {
                ProgressView()
                    .controlSize(.small)
                Text("Reading keymap…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

/// Shown in place of a tab that needs the keyboard.
struct KeyboardNotConnectedView: View {
    @EnvironmentObject var store: VIADeviceModel

    var body: some View {
        if case .failed(let message) = store.connectionState {
            ContentUnavailableView("Can't reach the keyboard", systemImage: "exclamationmark.triangle",
                                   description: Text(message))
        } else {
            ContentUnavailableView("Keyboard not connected", systemImage: "cable.connector",
                                   description: Text("Plug in the \(store.deviceName) with its USB cable. Most wireless dongles don't pass settings through."))
        }
    }
}
