import SwiftUI
import UIKit

enum SpecialAbility: String, Codable, CaseIterable {
    case spinBoost = "Spin Boost"
    case skyGlide = "Double Jump"
    case vineShield = "Vine Shield"
    case earthSmash = "Boulder Smash"
    case acornMagnet = "Acorn Pull"

    var iconName: String {
        switch self {
        case .spinBoost: return "tornado"
        case .skyGlide: return "wind"
        case .vineShield: return "shield.lefthalf.filled"
        case .earthSmash: return "bolt.fill"
        case .acornMagnet: return "dot.radiowaves.left.and.right"
        }
    }

    var shortDescription: String {
        switch self {
        case .spinBoost: return "Burst forward invincible for 3.5s"
        case .skyGlide: return "Extra air jump & longer hang time"
        case .vineShield: return "Wrap in an energy shield that absorbs 1 hit"
        case .earthSmash: return "Shatter obstacles in your lane for bonus pts"
        case .acornMagnet: return "Pull nearby acorns & speed rings automatically"
        }
    }

    var chargeDuration: TimeInterval {
        switch self {
        case .spinBoost: return 11.0
        case .skyGlide: return 8.0
        case .vineShield: return 13.0
        case .earthSmash: return 12.0
        case .acornMagnet: return 10.0
        }
    }

    var activeDuration: TimeInterval {
        switch self {
        case .spinBoost: return 3.5
        case .skyGlide: return 5.0
        case .vineShield: return 7.0
        case .earthSmash: return 4.0
        case .acornMagnet: return 5.5
        }
    }
}

enum AnimalSpecies: String, Codable {
    case fox
    case squirrel
    case gecko
    case bear
    case hawk
}

struct AnimalCharacter: Identifiable, Hashable {
    let id: String
    let name: String
    let title: String
    let species: AnimalSpecies
    let ability: SpecialAbility
    let unlockCost: Int

    /// Normalized stats from 1...5 for display and subtle physics tuning
    let speedStat: Int
    let jumpStat: Int
    let staminaStat: Int

    /// Physics multipliers
    let speedMultiplier: Float
    let jumpMultiplier: Float
    let bonusHearts: Int

    /// Palette (RGB 0...1)
    let primaryRGB: (CGFloat, CGFloat, CGFloat)
    let secondaryRGB: (CGFloat, CGFloat, CGFloat)
    let accentRGB: (CGFloat, CGFloat, CGFloat)
    let shoeRGB: (CGFloat, CGFloat, CGFloat)

    var primaryUIColor: UIColor {
        UIColor(red: primaryRGB.0, green: primaryRGB.1, blue: primaryRGB.2, alpha: 1.0)
    }

    var secondaryUIColor: UIColor {
        UIColor(red: secondaryRGB.0, green: secondaryRGB.1, blue: secondaryRGB.2, alpha: 1.0)
    }

    var accentUIColor: UIColor {
        UIColor(red: accentRGB.0, green: accentRGB.1, blue: accentRGB.2, alpha: 1.0)
    }

    var shoeUIColor: UIColor {
        UIColor(red: shoeRGB.0, green: shoeRGB.1, blue: shoeRGB.2, alpha: 1.0)
    }

    var primaryColor: Color { Color(uiColor: primaryUIColor) }
    var secondaryColor: Color { Color(uiColor: secondaryUIColor) }
    var accentColor: Color { Color(uiColor: accentUIColor) }

    var maxHearts: Int {
        3 + bonusHearts
    }

    static func == (lhs: AnimalCharacter, rhs: AnimalCharacter) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static let all: [AnimalCharacter] = [
        AnimalCharacter(
            id: "dash",
            name: "Dash",
            title: "Cobalt Fox",
            species: .fox,
            ability: .spinBoost,
            unlockCost: 0,
            speedStat: 5,
            jumpStat: 4,
            staminaStat: 3,
            speedMultiplier: 1.06,
            jumpMultiplier: 1.02,
            bonusHearts: 0,
            primaryRGB: (0.09, 0.45, 0.96),
            secondaryRGB: (0.97, 0.93, 0.85),
            accentRGB: (1.0, 0.80, 0.18),
            shoeRGB: (0.95, 0.22, 0.24)
        ),
        AnimalCharacter(
            id: "pip",
            name: "Pip",
            title: "Tangerine Squirrel",
            species: .squirrel,
            ability: .skyGlide,
            unlockCost: 120,
            speedStat: 4,
            jumpStat: 5,
            staminaStat: 3,
            speedMultiplier: 1.02,
            jumpMultiplier: 1.12,
            bonusHearts: 0,
            primaryRGB: (0.98, 0.50, 0.14),
            secondaryRGB: (1.0, 0.95, 0.84),
            accentRGB: (0.28, 0.86, 0.56),
            shoeRGB: (0.16, 0.62, 0.96)
        ),
        AnimalCharacter(
            id: "bramble",
            name: "Bramble",
            title: "Emerald Gecko",
            species: .gecko,
            ability: .vineShield,
            unlockCost: 220,
            speedStat: 3,
            jumpStat: 4,
            staminaStat: 5,
            speedMultiplier: 0.98,
            jumpMultiplier: 1.04,
            bonusHearts: 1,
            primaryRGB: (0.12, 0.78, 0.42),
            secondaryRGB: (0.86, 0.98, 0.74),
            accentRGB: (0.99, 0.72, 0.12),
            shoeRGB: (0.56, 0.28, 0.92)
        ),
        AnimalCharacter(
            id: "kodiak",
            name: "Kodiak",
            title: "Crimson Bear",
            species: .bear,
            ability: .earthSmash,
            unlockCost: 340,
            speedStat: 3,
            jumpStat: 3,
            staminaStat: 5,
            speedMultiplier: 0.96,
            jumpMultiplier: 0.98,
            bonusHearts: 1,
            primaryRGB: (0.84, 0.22, 0.24),
            secondaryRGB: (0.98, 0.86, 0.72),
            accentRGB: (1.0, 0.64, 0.14),
            shoeRGB: (0.18, 0.22, 0.30)
        ),
        AnimalCharacter(
            id: "zephyr",
            name: "Zephyr",
            title: "Solar Hawk",
            species: .hawk,
            ability: .acornMagnet,
            unlockCost: 480,
            speedStat: 5,
            jumpStat: 5,
            staminaStat: 4,
            speedMultiplier: 1.10,
            jumpMultiplier: 1.08,
            bonusHearts: 0,
            primaryRGB: (0.98, 0.78, 0.12),
            secondaryRGB: (1.0, 0.98, 0.92),
            accentRGB: (0.12, 0.82, 0.94),
            shoeRGB: (0.96, 0.36, 0.14)
        )
    ]

    static func character(for id: String) -> AnimalCharacter {
        all.first(where: { $0.id == id }) ?? all[0]
    }
}
