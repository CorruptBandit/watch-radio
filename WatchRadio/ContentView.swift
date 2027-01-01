import SwiftUI
import WatchKit

struct ContentView: View {
    @StateObject private var radio = Radio()
    @AppStorage("streamURL") private var streamURL = ""
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var isEditingURL: Bool
    /// Goes up each time the crown should go back to the volume.
    @State private var crownRequests = 0

    private var isActive: Bool { radio.state == .connecting || radio.state == .playing }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button {
                    if isActive { radio.stop() } else { radio.play(streamURL) }
                    crownRequests += 1
                } label: {
                    Image(systemName: isActive ? "stop.fill" : "play.fill")
                        .font(.title)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .handGestureShortcut(.primaryAction)

                VolumeControl(crownRequests: crownRequests)
                    .frame(width: 44, height: 44)
            }

            // Plain text only: no spinners or animation while buffering.
            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)

            TextField("Stream URL", text: $streamURL)
                .textContentType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .focused($isEditingURL)
        }
        .padding(.horizontal)
        // Typing a URL, or leaving the app, takes the crown away from the volume.
        .onChange(of: isEditingURL) { _, isEditing in
            if !isEditing { crownRequests += 1 }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { crownRequests += 1 }
        }
    }

    private var status: String {
        switch radio.state {
        case .stopped: streamURL.isEmpty ? "Enter a stream URL" : "Stopped"
        case .connecting: "Connecting…"
        case .playing: "Playing"
        case .failed: "Can't play this URL"
        }
    }
}

/// The system volume, turned with the Digital Crown.
private struct VolumeControl: WKInterfaceObjectRepresentable {
    let crownRequests: Int

    func makeWKInterfaceObject(context: Context) -> WKInterfaceVolumeControl {
        WKInterfaceVolumeControl(origin: .local)
    }

    func updateWKInterfaceObject(_ control: WKInterfaceVolumeControl, context: Context) {
        // It can only take the crown once it is on screen.
        DispatchQueue.main.async { control.focus() }
    }
}
