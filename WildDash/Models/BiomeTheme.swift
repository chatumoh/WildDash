import SwiftUI
import UIKit

enum BiomeTheme: String, CaseIterable, Identifiable, Codable {
    case jungle
    case mountain
    case wild

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .jungle: return "Emerald Jungle"
        case .mountain: return "Frostpeak Mountain"
        case .wild: return "Wild Canyon"
        }
    }

    var shortName: String {
        switch self {
        case .jungle: return "Jungle"
        case .mountain: return "Mountain"
        case .wild: return "Wild"
        }
    }

    var iconName: String {
        switch self {
        case .jungle: return "leaf.fill"
        case .mountain: return "mountain.2.fill"
        case .wild: return "sun.max.fill"
        }
    }

    var tagline: String {
        switch self {
        case .jungle: return "Rolling logs, spike vines & tiki gates"
        case .mountain: return "Falling boulders, ice spikes & snowdrifts"
        case .wild: return "Bramble walls, canyon arches & tar pits"
        }
    }

    var skyTopColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.18, green: 0.68, blue: 0.72, alpha: 1.0)
        case .mountain: return UIColor(red: 0.28, green: 0.56, blue: 0.88, alpha: 1.0)
        case .wild: return UIColor(red: 0.94, green: 0.45, blue: 0.24, alpha: 1.0)
        }
    }

    var fogColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.52, green: 0.84, blue: 0.72, alpha: 1.0)
        case .mountain: return UIColor(red: 0.78, green: 0.89, blue: 0.97, alpha: 1.0)
        case .wild: return UIColor(red: 0.98, green: 0.74, blue: 0.46, alpha: 1.0)
        }
    }

    var groundColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.46, green: 0.30, blue: 0.18, alpha: 1.0)
        case .mountain: return UIColor(red: 0.84, green: 0.91, blue: 0.97, alpha: 1.0)
        case .wild: return UIColor(red: 0.78, green: 0.40, blue: 0.22, alpha: 1.0)
        }
    }

    var laneStripeColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.32, green: 0.62, blue: 0.26, alpha: 1.0)
        case .mountain: return UIColor(red: 0.60, green: 0.76, blue: 0.90, alpha: 1.0)
        case .wild: return UIColor(red: 0.92, green: 0.62, blue: 0.34, alpha: 1.0)
        }
    }

    var edgeColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.14, green: 0.52, blue: 0.22, alpha: 1.0)
        case .mountain: return UIColor(red: 0.40, green: 0.54, blue: 0.70, alpha: 1.0)
        case .wild: return UIColor(red: 0.56, green: 0.24, blue: 0.14, alpha: 1.0)
        }
    }

    var foliageColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.12, green: 0.66, blue: 0.24, alpha: 1.0)
        case .mountain: return UIColor(red: 0.16, green: 0.46, blue: 0.42, alpha: 1.0)
        case .wild: return UIColor(red: 0.42, green: 0.58, blue: 0.22, alpha: 1.0)
        }
    }

    var obstaclePrimaryColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.44, green: 0.26, blue: 0.12, alpha: 1.0)
        case .mountain: return UIColor(red: 0.48, green: 0.78, blue: 0.98, alpha: 1.0)
        case .wild: return UIColor(red: 0.52, green: 0.22, blue: 0.14, alpha: 1.0)
        }
    }

    var obstacleAccentColor: UIColor {
        switch self {
        case .jungle: return UIColor(red: 0.94, green: 0.34, blue: 0.18, alpha: 1.0)
        case .mountain: return UIColor(red: 0.94, green: 0.98, blue: 1.0, alpha: 1.0)
        case .wild: return UIColor(red: 0.98, green: 0.66, blue: 0.16, alpha: 1.0)
        }
    }

    var swiftUIAccent: Color {
        switch self {
        case .jungle: return Color(red: 0.18, green: 0.80, blue: 0.44)
        case .mountain: return Color(red: 0.35, green: 0.74, blue: 0.98)
        case .wild: return Color(red: 0.98, green: 0.56, blue: 0.22)
        }
    }

    var swiftUIGradient: LinearGradient {
        switch self {
        case .jungle:
            return LinearGradient(colors: [Color(red: 0.08, green: 0.42, blue: 0.28), Color(red: 0.20, green: 0.72, blue: 0.44)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .mountain:
            return LinearGradient(colors: [Color(red: 0.16, green: 0.38, blue: 0.68), Color(red: 0.44, green: 0.78, blue: 0.98)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .wild:
            return LinearGradient(colors: [Color(red: 0.68, green: 0.24, blue: 0.14), Color(red: 0.98, green: 0.62, blue: 0.22)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    var next: BiomeTheme {
        switch self {
        case .jungle: return .mountain
        case .mountain: return .wild
        case .wild: return .jungle
        }
    }

    /// Distance in meters before transitioning to the next biome in expedition mode
    static let transitionDistance: Float = 260.0
}
