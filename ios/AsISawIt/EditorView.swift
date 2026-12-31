import SwiftUI
import Photos

/// Mode picker + preview. Hold the photo to see the original
/// (before/after compare), then save to Photos, save to the in-app
/// gallery, or share.
struct EditorView: View {
    let original: UIImage

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var gallery: GalleryStore

    @State private var mode: PhotoMode = .natural
    @State private var processed: UIImage?
    @State private var isComparing = false
    @State private var isProcessing = false
    @State private var showShare = false
    @State private var statusMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                preview
                modeSummary
                modePicker
                actionButtons
            }
            .padding()
            .navigationTitle(mode.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(isPresented: $showShare) {
                if let processed {
                    ShareSheet(items: [processed])
                }
            }
            .alert(
                "As I Saw It",
                isPresented: Binding(
                    get: { statusMessage != nil },
                    set: { if !$0 { statusMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { statusMessage = nil }
            } message: {
                Text(statusMessage ?? "")
            }
            .task(id: mode) {
                await reprocess()
            }
        }
    }

    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.secondary.opacity(0.12))

            if isComparing {
                Image(uiImage: original)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                badge("Original")
            } else if let processed {
                Image(uiImage: processed)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                ProgressView("Applying \(mode.displayName)…")
            }

            if isProcessing && !isComparing {
                ProgressView()
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
        .frame(maxHeight: 460)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isComparing = true }
                .onEnded { _ in isComparing = false }
        )
        .accessibilityLabel("Photo preview. Touch and hold to see the original.")
    }

    private func badge(_ text: String) -> some View {
        VStack {
            HStack {
                Text(text)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                Spacer()
            }
            Spacer()
        }
        .padding(12)
    }

    private var modeSummary: some View {
        VStack(spacing: 2) {
            Text(mode.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("Hold the photo to compare with the original.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    private var modePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(PhotoMode.allCases) { candidate in
                    Button {
                        mode = candidate
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: candidate.systemImage)
                                .font(.title3)
                            Text(candidate.displayName)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            candidate == mode
                                ? Color.accentColor.opacity(0.2)
                                : Color.secondary.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(
                                    candidate == mode ? Color.accentColor : Color.clear,
                                    lineWidth: 2
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(candidate == mode ? .isSelected : [])
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    saveToPhotos()
                } label: {
                    Label("Save to Photos", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    showShare = true
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Button {
                saveToGallery()
            } label: {
                Label("Save to app gallery", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .disabled(processed == nil || isProcessing)
    }

    // MARK: - Actions

    private func reprocess() async {
        isProcessing = true
        let source = original
        let selectedMode = mode
        let result = await Task.detached(priority: .userInitiated) {
            ImageProcessor.process(source, mode: selectedMode)
        }.value
        // Ignore stale results if the user switched modes mid-processing.
        guard selectedMode == mode else { return }
        processed = result
        isProcessing = false
    }

    private func saveToGallery() {
        guard let processed else { return }
        if gallery.save(processed, mode: mode) {
            statusMessage = "Saved to your app gallery with the \(mode.displayName) mode."
        } else {
            statusMessage = "Couldn't save to the gallery. Please try again."
        }
    }

    private func saveToPhotos() {
        guard let processed else { return }
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                statusMessage = "Photo access is off. You can turn it on in Settings > Privacy & Security > Photos > As I Saw It."
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAsset(from: processed)
                }
                statusMessage = "Saved to your Photos with the \(mode.displayName) mode."
            } catch {
                statusMessage = "Couldn't save to Photos. Please try again."
            }
        }
    }
}
