import SwiftUI

/// Honest device states for Phase 1. The phone camera and photo
/// import work now. A live Meta AI glasses connection is NOT faked:
/// it needs registration with Meta's Wearables Device Access Toolkit
/// (an App ID and client token) in a later phase.
struct DevicesView: View {
    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Ready now") {
                    deviceRow(
                        systemImage: "iphone",
                        title: "iPhone camera",
                        detail: cameraAvailable
                            ? "Ready. Take a photo from the Capture tab."
                            : "No camera on this device (for example, the simulator). Import works instead.",
                        status: cameraAvailable ? "Ready" : "Unavailable",
                        statusColor: cameraAvailable ? .green : .orange
                    )

                    deviceRow(
                        systemImage: "photo.on.rectangle.angled",
                        title: "Photo import",
                        detail: "Ready. Import any photo from your library — including AI-glasses photos after they sync to your phone through the glasses' own app.",
                        status: "Ready",
                        statusColor: .green
                    )
                }

                Section("Coming in a later phase") {
                    deviceRow(
                        systemImage: "eyeglasses",
                        title: "Meta AI glasses (live connection)",
                        detail: "Not connected yet. A live connection uses Meta's Wearables Device Access Toolkit and requires registering this app with Meta to get an App ID and client token, then asking the glasses for camera permission. That registration is Phase 3 — this screen will not pretend the glasses are connected before then.",
                        status: "Phase 3",
                        statusColor: .secondary
                    )

                    deviceRow(
                        systemImage: "applewatch",
                        title: "Apple Watch",
                        detail: "Not part of version 1. A watch remote shutter is a possible later addition.",
                        status: "Later",
                        statusColor: .secondary
                    )
                }

                Section {
                    Text("Honest limit: no app can record from your actual eyes. AI glasses capture from an eye-level camera — close to your point of view, and the modes shape the photo to feel the way the moment felt.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Devices")
        }
    }

    private func deviceRow(
        systemImage: String,
        title: String,
        detail: String,
        status: String,
        statusColor: Color
    ) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.headline)
                    Spacer()
                    Text(status)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(statusColor)
                }
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
