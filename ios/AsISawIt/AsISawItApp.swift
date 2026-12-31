import SwiftUI

@main
struct AsISawItApp: App {
    @StateObject private var gallery = GalleryStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gallery)
        }
    }
}
