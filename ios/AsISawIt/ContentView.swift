import SwiftUI
import PhotosUI

struct ContentView: View {
    var body: some View {
        TabView {
            CaptureView()
                .tabItem { Label("Capture", systemImage: "camera.viewfinder") }

            GalleryView()
                .tabItem { Label("Gallery", systemImage: "photo.on.rectangle") }

            DevicesView()
                .tabItem { Label("Devices", systemImage: "eyeglasses") }
        }
    }
}

/// Home screen: take a photo with the phone camera, or import one —
/// including AI-glasses photos that synced into the photo library.
struct CaptureView: View {
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var editorImage: IdentifiableImage?
    @State private var importFailed = false

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header

                    Button {
                        showCamera = true
                    } label: {
                        actionCard(
                            title: "Take a photo",
                            subtitle: cameraAvailable
                                ? "Use the iPhone camera, eye-level if you can."
                                : "No camera on this device — import instead.",
                            systemImage: "camera.fill"
                        )
                    }
                    .disabled(!cameraAvailable)
                    .opacity(cameraAvailable ? 1 : 0.5)

                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        actionCard(
                            title: "Import a photo",
                            subtitle: "From your library — including AI-glasses photos that synced to your phone.",
                            systemImage: "photo.on.rectangle.angled"
                        )
                    }

                    modesPreview
                }
                .padding()
            }
            .navigationTitle("As I Saw It")
            .sheet(isPresented: $showCamera) {
                CameraPicker { image in
                    if let image {
                        editorImage = IdentifiableImage(image: image)
                    }
                }
                .ignoresSafeArea()
            }
            .fullScreenCover(item: $editorImage) { item in
                EditorView(original: item.image)
            }
            .alert("Couldn't load that photo", isPresented: $importFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please try a different photo.")
            }
            .onChange(of: pickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        editorImage = IdentifiableImage(image: image)
                    } else {
                        importFailed = true
                    }
                    pickerItem = nil
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "eye")
                .font(.system(size: 44))
                .foregroundStyle(.tint)
            Text("Capture the view the way you saw it.")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("Pick a mode, compare before and after, then save or share. Everything is processed on your phone — photos never leave the device.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private func actionCard(title: String, subtitle: String, systemImage: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(Color.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
    }

    private var modesPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("10 modes")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                ForEach(PhotoMode.allCases) { mode in
                    VStack(spacing: 6) {
                        Image(systemName: mode.systemImage)
                            .font(.title3)
                        Text(mode.displayName)
                            .font(.caption.weight(.medium))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }
}

struct IdentifiableImage: Identifiable {
    let id = UUID()
    let image: UIImage
}
