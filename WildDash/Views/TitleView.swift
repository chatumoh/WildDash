import SwiftUI

struct TitleView: View {
    @EnvironmentObject private var store: GameStore
    let onOpenSettings: () -> Void
    let onOpenMissions: () -> Void

    var body: some View {
        ZStack {
            store.startingBiome.swiftUIGradient
                .ignoresSafeArea()

            // Ambient radial highlight behind the 3D hero pedestal
            RadialGradient(
                colors: [Color.white.opacity(0.28), Color.clear],
                center: .center,
                startRadius: 20,
                endRadius: 260
            )
            .offset(y: -40)
            .ignoresSafeArea()

            VStack(spacing: 14) {
                // Top bar: Best score, Acorns, Missions, Settings
                HStack(spacing: 10) {
                    StatChip(icon: "trophy.fill", value: "\(store.highScore)", tint: .yellow)
                    StatChip(icon: "sparkles", value: "\(store.totalAcorns)", tint: .orange)
                    Spacer()
                    Button(action: onOpenMissions) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "checklist")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 42, height: 42)
                                .background(Color.black.opacity(0.32), in: Circle())
                                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                            if store.claimableMissionsCount > 0 {
                                Circle()
                                    .fill(Color.yellow)
                                    .frame(width: 12, height: 12)
                                    .overlay(Circle().stroke(Color.black, lineWidth: 1.5))
                                    .offset(x: 2, y: -2)
                            }
                        }
                    }
                    .accessibilityLabel("Daily Missions")
                    Button(action: onOpenSettings) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.black.opacity(0.32), in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                    }
                    .accessibilityLabel("Settings")
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                // Bold Arcade Title
                VStack(spacing: 2) {
                    Text("WILD DASH")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .italic()
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, Color(red: 1.0, green: 0.90, blue: 0.36)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: Color.black.opacity(0.45), radius: 8, y: 4)

                    Text("3D JUNGLE • MOUNTAIN • WILD")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .tracking(2.0)
                        .foregroundColor(.white.opacity(0.92))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.24), in: Capsule())
                }

                // Live 3D Showcase Hero Pedestal
                ZStack(alignment: .bottom) {
                    CharacterShowcase3DView(
                        character: store.selectedCharacter,
                        biome: store.startingBiome
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 290)

                    HStack(spacing: 8) {
                        Circle()
                            .fill(store.selectedCharacter.primaryColor)
                            .frame(width: 10, height: 10)
                        Text(store.selectedCharacter.name.uppercased())
                            .font(.system(size: 14, weight: .black, design: .rounded))
                        Text("• \(store.selectedCharacter.ability.rawValue)")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                }

                // Biome Selector Pills
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        ForEach(BiomeTheme.allCases) { biome in
                            let selected = store.startingBiome == biome
                            Button {
                                store.startingBiome = biome
                                HapticsManager.shared.selection()
                                AudioManager.shared.play(.uiTap)
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: biome.iconName)
                                        .font(.system(size: 16, weight: .bold))
                                    Text(biome.shortName)
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                }
                                .foregroundColor(selected ? .black : .white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    selected
                                    ? Color.white
                                    : Color.black.opacity(0.28),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Color.white.opacity(selected ? 0.9 : 0.22), lineWidth: 1.5)
                                )
                            }
                        }
                    }

                    Text(store.startingBiome.tagline)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.88))
                }
                .padding(.horizontal, 18)

                Spacer(minLength: 4)

                // Primary Actions
                VStack(spacing: 12) {
                    Button {
                        store.startNewRun()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 20, weight: .black))
                            Text("PLAY RUN")
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .tracking(1.0)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.90, blue: 0.22), Color(red: 1.0, green: 0.62, blue: 0.14)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                        )
                        .shadow(color: Color.black.opacity(0.35), radius: 10, y: 6)
                    }

                    HStack(spacing: 12) {
                        Button {
                            store.openCharacterSelect()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "pawprint.fill")
                                Text("Heroes (\(store.unlockedCharacterIDs.count)/\(AnimalCharacter.all.count))")
                            }
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.black.opacity(0.34), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.28), lineWidth: 1))
                        }

                        Button {
                            store.cycleBiomes.toggle()
                            HapticsManager.shared.selection()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: store.cycleBiomes ? "arrow.triangle.2.circlepath" : "pin.fill")
                                Text(store.cycleBiomes ? "Expedition" : "Single Zone")
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                store.cycleBiomes ? Color.white.opacity(0.24) : Color.black.opacity(0.34),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.28), lineWidth: 1))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
    }
}

struct StatChip: View {
    let icon: String
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(tint)
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.34), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
    }
}
