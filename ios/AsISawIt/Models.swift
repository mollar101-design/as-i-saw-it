import Foundation

/// The ten picture modes Ahmed chose. Raw values are stable identifiers
/// stored with saved gallery photos, so do not rename them casually.
enum PhotoMode: String, CaseIterable, Identifiable, Codable {
    case natural
    case historical
    case cool
    case night
    case cinematic
    case egypt90s
    case goldenHour
    case blackAndWhite
    case funny
    case document

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .natural: return "Natural"
        case .historical: return "Historical"
        case .cool: return "Cool"
        case .night: return "Night"
        case .cinematic: return "Cinematic"
        case .egypt90s: return "Egypt 90s"
        case .goldenHour: return "Golden Hour"
        case .blackAndWhite: return "Black & White"
        case .funny: return "Funny"
        case .document: return "Document"
        }
    }

    var systemImage: String {
        switch self {
        case .natural: return "eye"
        case .historical: return "building.columns"
        case .cool: return "snowflake"
        case .night: return "moon.stars"
        case .cinematic: return "film"
        case .egypt90s: return "camera.aperture"
        case .goldenHour: return "sun.max"
        case .blackAndWhite: return "circle.lefthalf.filled"
        case .funny: return "face.smiling"
        case .document: return "doc.text.viewfinder"
        }
    }

    var summary: String {
        switch self {
        case .natural: return "As your eyes saw it — clean, true color."
        case .historical: return "Sepia and vignette, like an old postcard."
        case .cool: return "Crisp blue tones."
        case .night: return "Deep blue evening mood."
        case .cinematic: return "Movie contrast with letterbox bars."
        case .egypt90s: return "Warm film look with the orange date stamp."
        case .goldenHour: return "Warm sunset glow."
        case .blackAndWhite: return "Classic monochrome."
        case .funny: return "Bright color with playful stickers."
        case .document: return "Sharpened, high contrast, corner guides."
        }
    }
}

/// One photo saved in the in-app gallery.
struct SavedPhoto: Identifiable, Codable, Equatable {
    var id: UUID
    var fileName: String
    var mode: PhotoMode
    var createdAt: Date
}
