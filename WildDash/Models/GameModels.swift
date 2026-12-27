import Foundation

enum GameScreen: Equatable {
    case title
    case characterSelect
    case playing
    case paused
    case gameOver
}

enum ObstacleKind {
    /// Jump over (low log, ice spikes, thorn bramble)
    case lowBarrier
    /// Slide / roll under (tiki arch, low pine branch, canyon ribs)
    case highGate
    /// Switch lanes around (totem pillar, snowdrift boulder, rock spire)
    case tallPillar
    /// Moving toward player (rolling log, falling boulder, runaway barrel)
    case rollingHazard
    /// Floor danger patch to jump over (mud pit, icy crack, lava/tar fissure)
    case groundHazard
}

enum CollectibleKind {
    case acorn
    case speedRing
    case heartBerry
    case shieldBubble
}

struct FloatingCallout: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isPositive: Bool
}

struct RunHUDState: Equatable {
    var score: Int = 0
    var distance: Int = 0
    var acorns: Int = 0
    var hearts: Int = 3
    var maxHearts: Int = 3
    var combo: Int = 1
    var speedKmh: Int = 28
    var currentBiome: BiomeTheme = .jungle
    var biomeProgress: Double = 0.0
    var abilityCharge: Double = 0.0
    var isAbilityActive: Bool = false
    var activeAbilityRemaining: Double = 0.0
    var hasShield: Bool = false
    var isInvulnerable: Bool = false
    var nearMissCount: Int = 0
    var obstaclesSmashed: Int = 0
    var biomesCleared: Int = 0
    var bossWavesSurvived: Int = 0
    var isBossActive: Bool = false
    var bossName: String = ""
    var bossProgress: Double = 0.0
    var dangerWarningLane: Int? = nil
    var callout: FloatingCallout? = nil
    var biomeBanner: String? = nil
}

struct RunSummary: Equatable {
    let score: Int
    let distance: Int
    let acornsCollected: Int
    let nearMisses: Int
    let obstaclesSmashed: Int
    let biomesCleared: Int
    let bossWavesSurvived: Int
    let reachedBiome: BiomeTheme
    let isNewBestScore: Bool
    let isNewBestDistance: Bool
}
