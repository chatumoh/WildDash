import Foundation

enum MissionMetric: String, Codable {
    case acorns
    case distanceSingleRun
    case nearMisses
    case obstaclesSmashed
    case bossWavesSurvived
    case biomesCleared
}

struct DailyMission: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let iconName: String
    let metric: MissionMetric
    let target: Int
    let rewardAcorns: Int
    var progress: Int = 0
    var claimed: Bool = false

    var isCompleted: Bool { progress >= target }
    var fraction: Double {
        guard target > 0 else { return 0 }
        return min(1.0, Double(progress) / Double(target))
    }

    static func generate(for dateKey: String) -> [DailyMission] {
        let pool: [DailyMission] = [
            DailyMission(
                id: "acorns_50",
                title: "Collect 50 Golden Acorns",
                iconName: "sparkles",
                metric: .acorns,
                target: 50,
                rewardAcorns: 35
            ),
            DailyMission(
                id: "dist_250",
                title: "Run 250m in a Single Run",
                iconName: "flag.fill",
                metric: .distanceSingleRun,
                target: 250,
                rewardAcorns: 40
            ),
            DailyMission(
                id: "nearmiss_6",
                title: "Pull Off 6 Close Calls",
                iconName: "bolt.heart.fill",
                metric: .nearMisses,
                target: 6,
                rewardAcorns: 45
            ),
            DailyMission(
                id: "boss_1",
                title: "Survive a Boss Chase Wave",
                iconName: "exclamationmark.shield.fill",
                metric: .bossWavesSurvived,
                target: 1,
                rewardAcorns: 60
            ),
            DailyMission(
                id: "smash_4",
                title: "Smash 4 Obstacles",
                iconName: "flame.fill",
                metric: .obstaclesSmashed,
                target: 4,
                rewardAcorns: 50
            ),
            DailyMission(
                id: "biome_2",
                title: "Clear 2 Biome Transitions",
                iconName: "map.fill",
                metric: .biomesCleared,
                target: 2,
                rewardAcorns: 55
            )
        ]

        // Deterministic daily rotation based on date string hash
        let seed = dateKey.utf8.reduce(0) { ($0 &* 31 &+ Int($1)) & 0x7fffffff }
        var picks: [DailyMission] = []
        var idx = seed % pool.count
        while picks.count < 3 {
            picks.append(pool[idx % pool.count])
            idx += 2
            if picks.count == 2 && picks[0].id == picks[1].id {
                idx += 1
            }
        }
        return picks
    }

    static func todayKey() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
