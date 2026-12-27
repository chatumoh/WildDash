import SwiftUI

struct GameOverView: View {
    let summary: RunSummary
    let onPlayAgain: () -> Void
    let onCharacters: () -> Void
    let onHome: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.68)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    if summary.isNewBestScore {
                        Label("NEW BEST!", systemImage: "crown.fill")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Color.yellow, in: Capsule())
                    }

                    Text("RUN OVER")
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .italic()
                        .foregroundColor(.white)

                    Text("Reached \(summary.reachedBiome.displayName)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(summary.reachedBiome.swiftUIAccent)

                    if summary.bossWavesSurvived > 0 {
                        Text("Survived \(summary.bossWavesSurvived) Boss Wave\(summary.bossWavesSurvived == 1 ? "" : "s")")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(.orange)
                    }
                }

                // Primary Score
                VStack(spacing: 2) {
                    Text("\(summary.score)")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.yellow)
                    Text("POINTS")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.6)
                        .foregroundColor(.white.opacity(0.75))
                }

                // Breakdown Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    SummaryTile(label: "Distance", value: "\(summary.distance)m", icon: "flag.fill", tint: .cyan)
                    SummaryTile(label: "Acorns", value: "+\(summary.acornsCollected)", icon: "sparkles", tint: .orange)
                    SummaryTile(label: "Close Calls", value: "\(summary.nearMisses)", icon: "bolt.heart.fill", tint: .green)
                    SummaryTile(label: "Smashed", value: "\(summary.obstaclesSmashed)", icon: "flame.fill", tint: .red)
                }

                // Buttons
                VStack(spacing: 10) {
                    Button(action: onPlayAgain) {
                        Label("RUN AGAIN", systemImage: "arrow.clockwise")
                            .font(.system(size: 19, weight: .black, design: .rounded))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.90, blue: 0.22), Color(red: 1.0, green: 0.62, blue: 0.14)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                    }

                    HStack(spacing: 10) {
                        Button(action: onCharacters) {
                            Label("Heroes", systemImage: "pawprint.fill")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }

                        Button(action: onHome) {
                            Label("Menu", systemImage: "house.fill")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 340)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.white.opacity(0.26), lineWidth: 1))
        }
    }
}

private struct SummaryTile: View {
    let label: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(tint)
            Text(value)
                .font(.system(size: 19, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
