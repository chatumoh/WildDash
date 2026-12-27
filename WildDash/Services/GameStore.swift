import Foundation
import Combine

final class GameStore: ObservableObject {
    @Published var screen: GameScreen = .title
    @Published var selectedCharacterID: String {
        didSet { defaults.set(selectedCharacterID, forKey: Keys.selectedCharacterID) }
    }
    @Published var unlockedCharacterIDs: Set<String> {
        didSet { defaults.set(Array(unlockedCharacterIDs), forKey: Keys.unlockedCharacterIDs) }
    }
    @Published var startingBiome: BiomeTheme {
        didSet { defaults.set(startingBiome.rawValue, forKey: Keys.startingBiome) }
    }
    @Published var cycleBiomes: Bool {
        didSet { defaults.set(cycleBiomes, forKey: Keys.cycleBiomes) }
    }
    @Published var totalAcorns: Int {
        didSet { defaults.set(totalAcorns, forKey: Keys.totalAcorns) }
    }
    @Published var highScore: Int {
        didSet { defaults.set(highScore, forKey: Keys.highScore) }
    }
    @Published var bestDistance: Int {
        didSet { defaults.set(bestDistance, forKey: Keys.bestDistance) }
    }
    @Published var soundEnabled: Bool {
        didSet {
            defaults.set(soundEnabled, forKey: Keys.soundEnabled)
            AudioManager.shared.isEnabled = soundEnabled
        }
    }
    @Published var hapticsEnabled: Bool {
        didSet {
            defaults.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            HapticsManager.shared.isEnabled = hapticsEnabled
        }
    }
    @Published var showOnScreenControls: Bool {
        didSet { defaults.set(showOnScreenControls, forKey: Keys.showOnScreenControls) }
    }

    @Published var hud = RunHUDState()
    @Published var lastSummary: RunSummary?
    @Published var runID: Int = 0
    @Published var dailyMissions: [DailyMission] = []

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let selectedCharacterID = "wilddash.selectedCharacterID"
        static let unlockedCharacterIDs = "wilddash.unlockedCharacterIDs"
        static let startingBiome = "wilddash.startingBiome"
        static let cycleBiomes = "wilddash.cycleBiomes"
        static let totalAcorns = "wilddash.totalAcorns"
        static let highScore = "wilddash.highScore"
        static let bestDistance = "wilddash.bestDistance"
        static let soundEnabled = "wilddash.soundEnabled"
        static let hapticsEnabled = "wilddash.hapticsEnabled"
        static let showOnScreenControls = "wilddash.showOnScreenControls"
        static let missionsDateKey = "wilddash.missionsDateKey"
        static let missionsData = "wilddash.missionsData"
    }

    init() {
        let savedUnlocked = defaults.stringArray(forKey: Keys.unlockedCharacterIDs) ?? ["dash"]
        var unlockedSet = Set(savedUnlocked)
        unlockedSet.insert("dash")

        let savedSelected = defaults.string(forKey: Keys.selectedCharacterID) ?? "dash"
        self.unlockedCharacterIDs = unlockedSet
        self.selectedCharacterID = unlockedSet.contains(savedSelected) ? savedSelected : "dash"

        if let rawBiome = defaults.string(forKey: Keys.startingBiome),
           let biome = BiomeTheme(rawValue: rawBiome) {
            self.startingBiome = biome
        } else {
            self.startingBiome = .jungle
        }

        self.cycleBiomes = defaults.object(forKey: Keys.cycleBiomes) as? Bool ?? true
        self.totalAcorns = defaults.integer(forKey: Keys.totalAcorns)
        self.highScore = defaults.integer(forKey: Keys.highScore)
        self.bestDistance = defaults.integer(forKey: Keys.bestDistance)
        self.soundEnabled = defaults.object(forKey: Keys.soundEnabled) as? Bool ?? true
        self.hapticsEnabled = defaults.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        self.showOnScreenControls = defaults.object(forKey: Keys.showOnScreenControls) as? Bool ?? true

        self.dailyMissions = Self.loadOrRotateMissions(defaults: defaults)

        AudioManager.shared.isEnabled = self.soundEnabled
        HapticsManager.shared.isEnabled = self.hapticsEnabled
    }

    var claimableMissionsCount: Int {
        dailyMissions.filter { $0.isCompleted && !$0.claimed }.count
    }

    private static func loadOrRotateMissions(defaults: UserDefaults) -> [DailyMission] {
        let today = DailyMission.todayKey()
        if defaults.string(forKey: Keys.missionsDateKey) == today,
           let data = defaults.data(forKey: Keys.missionsData),
           let decoded = try? JSONDecoder().decode([DailyMission].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        let fresh = DailyMission.generate(for: today)
        defaults.set(today, forKey: Keys.missionsDateKey)
        if let encoded = try? JSONEncoder().encode(fresh) {
            defaults.set(encoded, forKey: Keys.missionsData)
        }
        return fresh
    }

    private func persistMissions() {
        defaults.set(DailyMission.todayKey(), forKey: Keys.missionsDateKey)
        if let encoded = try? JSONEncoder().encode(dailyMissions) {
            defaults.set(encoded, forKey: Keys.missionsData)
        }
    }

    func claimMissionReward(id: String) {
        guard let idx = dailyMissions.firstIndex(where: { $0.id == id }),
              dailyMissions[idx].isCompleted,
              !dailyMissions[idx].claimed else { return }
        dailyMissions[idx].claimed = true
        totalAcorns += dailyMissions[idx].rewardAcorns
        persistMissions()
        AudioManager.shared.play(.biomeFanfare)
        HapticsManager.shared.success()
    }

    var selectedCharacter: AnimalCharacter {
        AnimalCharacter.character(for: selectedCharacterID)
    }

    func isUnlocked(_ character: AnimalCharacter) -> Bool {
        unlockedCharacterIDs.contains(character.id)
    }

    @discardableResult
    func selectOrUnlock(_ character: AnimalCharacter) -> Bool {
        if isUnlocked(character) {
            selectedCharacterID = character.id
            HapticsManager.shared.selection()
            AudioManager.shared.play(.uiTap)
            return true
        }
        guard totalAcorns >= character.unlockCost else {
            HapticsManager.shared.error()
            return false
        }
        totalAcorns -= character.unlockCost
        unlockedCharacterIDs.insert(character.id)
        selectedCharacterID = character.id
        HapticsManager.shared.success()
        AudioManager.shared.play(.biomeFanfare)
        return true
    }

    func startNewRun() {
        let hero = selectedCharacter
        hud = RunHUDState(
            hearts: hero.maxHearts,
            maxHearts: hero.maxHearts,
            currentBiome: startingBiome
        )
        lastSummary = nil
        runID += 1
        screen = .playing
        AudioManager.shared.play(.uiTap)
    }

    func pauseGame() {
        guard screen == .playing else { return }
        screen = .paused
        AudioManager.shared.play(.uiTap)
    }

    func resumeGame() {
        guard screen == .paused else { return }
        screen = .playing
        AudioManager.shared.play(.uiTap)
    }

    func returnToTitle() {
        screen = .title
        AudioManager.shared.play(.uiTap)
    }

    func openCharacterSelect() {
        screen = .characterSelect
        AudioManager.shared.play(.uiTap)
    }

    func finishRun(finalHUD: RunHUDState) {
        let isNewBestScore = finalHUD.score > highScore
        let isNewBestDistance = finalHUD.distance > bestDistance

        if isNewBestScore {
            highScore = finalHUD.score
        }
        if isNewBestDistance {
            bestDistance = finalHUD.distance
        }
        totalAcorns += finalHUD.acorns

        lastSummary = RunSummary(
            score: finalHUD.score,
            distance: finalHUD.distance,
            acornsCollected: finalHUD.acorns,
            nearMisses: finalHUD.nearMissCount,
            obstaclesSmashed: finalHUD.obstaclesSmashed,
            biomesCleared: finalHUD.biomesCleared,
            bossWavesSurvived: finalHUD.bossWavesSurvived,
            reachedBiome: finalHUD.currentBiome,
            isNewBestScore: isNewBestScore,
            isNewBestDistance: isNewBestDistance
        )
        updateMissions(from: finalHUD)
        hud = finalHUD
        screen = .gameOver
    }

    private func updateMissions(from finalHUD: RunHUDState) {
        let today = DailyMission.todayKey()
        if defaults.string(forKey: Keys.missionsDateKey) != today {
            dailyMissions = DailyMission.generate(for: today)
        }
        for i in dailyMissions.indices where !dailyMissions[i].claimed {
            switch dailyMissions[i].metric {
            case .acorns:
                dailyMissions[i].progress += finalHUD.acorns
            case .distanceSingleRun:
                dailyMissions[i].progress = max(dailyMissions[i].progress, finalHUD.distance)
            case .nearMisses:
                dailyMissions[i].progress += finalHUD.nearMissCount
            case .obstaclesSmashed:
                dailyMissions[i].progress += finalHUD.obstaclesSmashed
            case .bossWavesSurvived:
                dailyMissions[i].progress += finalHUD.bossWavesSurvived
            case .biomesCleared:
                dailyMissions[i].progress += finalHUD.biomesCleared
            }
        }
        persistMissions()
    }

    func resetProgress() {
        totalAcorns = 0
        highScore = 0
        bestDistance = 0
        unlockedCharacterIDs = ["dash"]
        selectedCharacterID = "dash"
        startingBiome = .jungle
        cycleBiomes = true
        dailyMissions = DailyMission.generate(for: DailyMission.todayKey())
        persistMissions()
        HapticsManager.shared.warning()
    }
}
