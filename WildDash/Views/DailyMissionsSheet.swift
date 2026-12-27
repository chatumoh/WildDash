import SwiftUI

struct DailyMissionsSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Header summary banner
                    HStack(spacing: 12) {
                        Image(systemName: "checklist")
                            .font(.system(size: 26, weight: .black))
                            .foregroundColor(.yellow)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("DAILY MISSIONS")
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            Text("Complete challenges to earn extra Golden Acorns")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.75))
                        }
                        Spacer()
                        StatChip(icon: "sparkles", value: "\(store.totalAcorns)", tint: .orange)
                    }
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.14, green: 0.24, blue: 0.44), Color(red: 0.08, green: 0.14, blue: 0.28)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )

                    ForEach(store.dailyMissions) { mission in
                        MissionCardRow(mission: mission) {
                            store.claimMissionReward(id: mission.id)
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(white: 0.08).ignoresSafeArea())
            .navigationTitle("Missions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct MissionCardRow: View {
    let mission: DailyMission
    let onClaim: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: mission.iconName)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(mission.claimed ? .green : (mission.isCompleted ? .yellow : .cyan))
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(mission.title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("\(min(mission.progress, mission.target)) / \(mission.target)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.72))
                }

                Spacer()

                if mission.claimed {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.green)
                } else if mission.isCompleted {
                    Button(action: onClaim) {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                            Text("+\(mission.rewardAcorns)")
                        }
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.yellow, in: Capsule())
                    }
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .bold))
                        Text("\(mission.rewardAcorns)")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                    }
                    .foregroundColor(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.08), in: Capsule())
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(mission.claimed ? Color.green : (mission.isCompleted ? Color.yellow : Color.cyan))
                        .frame(width: max(4, geo.size.width * mission.fraction))
                }
            }
            .frame(height: 7)
        }
        .padding(14)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(mission.isCompleted && !mission.claimed ? Color.yellow.opacity(0.65) : Color.white.opacity(0.12), lineWidth: 1.2)
        )
    }
}
