import SwiftUI

/// Photos saved inside the app. Tap one to view/share, swipe or
/// long-press to delete.
struct GalleryView: View {
    @EnvironmentObject private var gallery: GalleryStore
    @State private var selected: SavedPhoto?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            Group {
                if gallery.photos.isEmpty {
                    ContentUnavailableView(
                        "No saved photos yet",
                        systemImage: "photo.on.rectangle",
                        description: Text("Take or import a photo, pick a mode, then tap “Save to app gallery.”")
                    )
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(gallery.photos) { photo in
                                cell(for: photo)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Gallery")
            .sheet(item: $selected) { photo in
                GalleryDetailView(photo: photo)
            }
        }
    }

    private func cell(for photo: SavedPhoto) -> some View {
        Button {
            selected = photo
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                if let image = gallery.image(for: photo) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 150)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 150)
                        .overlay {
                            Image(systemName: "photo")
                                .foregroundStyle(.secondary)
                        }
                }
                Text(photo.mode.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(photo.createdAt, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                gallery.delete(photo)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

struct GalleryDetailView: View {
    let photo: SavedPhoto

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var gallery: GalleryStore
    @State private var showShare = false
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let image = gallery.image(for: photo) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    ContentUnavailableView(
                        "Photo unavailable",
                        systemImage: "exclamationmark.triangle",
                        description: Text("This file could not be loaded.")
                    )
                }

                Text("\(photo.mode.displayName) · \(photo.createdAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    Button {
                        showShare = true
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
            .navigationTitle(photo.mode.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(isPresented: $showShare) {
                if let image = gallery.image(for: photo) {
                    ShareSheet(items: [image])
                }
            }
            .confirmationDialog(
                "Delete this photo from the app gallery?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    gallery.delete(photo)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
