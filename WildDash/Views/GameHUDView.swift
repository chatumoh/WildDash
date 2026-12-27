import SwiftUI

struct GameHUDView: View {
    @EnvironmentObject private var store: GameStore
    let onAction: (PlayerInputAction) -> Void
    let onPause: () -> Void

    private var hud: RunHUDState { store.hud }

    var body: some View {
        VStack(spacing: 10) {
            // Top bar: Hearts, Score, Pause
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    // Hearts & Shield Indicator
                    HStack(spacing: 5) {
                        ForEach(0..<hud.maxHearts, id: \.self) { index in
                            Image(systemName: index < hud.hearts ? "heart.fill" : "heart")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(index < hud.hearts ? Color(red: 1.0, green: 0.24, blue: 0.42) : .white.opacity(0.35))
                                .shadow(color: .black.opacity(0.45), radius: 2)
                        }
                        if hud.hasShield {
                            Image(systemName: "shield.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.cyan)
                                .padding(.leading, 4)
                        }
                    }

                    // Acorns & Combo
                    HStack(spacing: 8) {
                        Label("\(hud.acorns)", systemImage: "sparkles")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .foregroundColor(.yellow)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.38), in: Capsule())

                        if hud.combo > 1 {
                            Text("x\(hud.combo)")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundColor(.black)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.yellow, in: Capsule())
                        }
                    }
                }

                Spacer()

                // Score & Distance center-right cluster
                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(hud.score)")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.55), radius: 4)

                    HStack(spacing: 6) {
                        Text("\(hud.distance)m")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("• \(hud.speedKmh) km/h")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .opacity(0.85)
                    }
                    .foregroundColor(.white)
                }

                Button(action: onPause) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.black.opacity(0.42), in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1))
                }
                .accessibilityLabel("Pause")
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            // Biome progress bar (shown when Expedition cycling is active)
            if store.cycleBiomes {
                HStack(spacing: 8) {
                    Image(systemName: hud.currentBiome.iconName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(hud.currentBiome.swiftUIAccent)
                    Text(hud.currentBiome.shortName.uppercased())
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.22))
                            Capsule()
                                .fill(hud.currentBiome.swiftUIAccent)
                                .frame(width: max(6, geo.size.width * hud.biomeProgress))
                        }
                    }
                    .frame(height: 6)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.32), in: Capsule())
                .padding(.horizontal, 38)
            }

            // Boss Chase Wave Progress Bar
            if hud.isBossActive {
                HStack(spacing: 8) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.orange)
                    Text("SURVIVE \(hud.bossName.uppercased())")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.22))
                            Capsule()
                                .fill(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * hud.bossProgress))
                        }
                    }
                    .frame(height: 7)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.36), in: Capsule())
                .overlay(Capsule().stroke(Color.orange.opacity(0.75), lineWidth: 1))
                .padding(.horizontal, 26)
                .transition(.scale.combined(with: .opacity))
            }

            // New Biome Banner
            if let banner = hud.biomeBanner {
                Text(banner.uppercased())
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .tracking(1.6)
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(hud.currentBiome.swiftUIGradient, in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1.5))
                    .shadow(radius: 8)
                    .transition(.scale.combined(with: .opacity))
            }

            // Incoming Rolling Hazard Warning
            if let warnLane = hud.dangerWarningLane {
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { lane in
                        Spacer()
                        if lane == warnLane {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 26, weight: .black))
                                .foregroundColor(.yellow)
                                .shadow(color: .red.opacity(0.85), radius: 6)
                        } else {
                            Color.clear.frame(width: 28, height: 28)
                        }
                        Spacer()
                    }
                }
                .padding(.horizontal, 26)
                .padding(.top, 8)
            }

            Spacer()

            // Floating Action Callout ("CLOSE CALL +25", "SMASH!", etc.)
            if let callout = hud.callout {
                Text(callout.text)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(callout.isPositive ? Color(red: 1.0, green: 0.94, blue: 0.28) : Color(red: 1.0, green: 0.36, blue: 0.36))
                    .shadow(color: .black.opacity(0.75), radius: 5, y: 2)
                    .padding(.bottom, 6)
                    .transition(.scale.combined(with: .opacity))
            }

            // Bottom Controls: Ability Charge Button + Optional On-Screen Buttons
            HStack(alignment: .bottom) {
                if store.showOnScreenControls {
                    HStack(spacing: 10) {
                        ControlPadButton(systemName: "arrow.left") { onAction(.left) }
                        ControlPadButton(systemName: "arrow.right") { onAction(.right) }
                    }
                }

                Spacer()

                // Special Ability Circular Charge Ring
                Button {
                    onAction(.ability)
                } label: {
                    let ready = hud.abilityCharge >= 1.0 && !hud.isAbilityActive
                    let progress = hud.isAbilityActive ? hud.activeAbilityRemaining : hud.abilityCharge
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(ready ? 0.65 : 0.42))
                            .frame(width: 68, height: 68)

                        Circle()
                            .stroke(Color.white.opacity(0.22), lineWidth: 5)
                            .frame(width: 62, height: 62)

                        Circle()
                            .trim(from: 0, to: CGFloat(max(0.0, min(1.0, progress))))
                            .stroke(
                                hud.isAbilityActive ? Color.cyan : (ready ? Color.yellow : store.selectedCharacter.accentColor),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 62, height: 62)

                        VStack(spacing: 2) {
                            Image(systemName: store.selectedCharacter.ability.iconName)
                                .font(.system(size: 20, weight: .black))
                                .foregroundColor(ready ? .yellow : (hud.isAbilityActive ? .cyan : .white.opacity(0.75)))
                            if ready {
                                Text("GO!")
                                    .font(.system(size: 9, weight: .black, design: .rounded))
                                    .foregroundColor(.yellow)
                            }
                        }
                    }
                    .scaleEffect(ready ? 1.06 : 1.0)
                    .shadow(color: ready ? Color.yellow.opacity(0.55) : Color.clear, radius: 10)
                }
                .accessibilityLabel(store.selectedCharacter.ability.rawValue)

                if store.showOnScreenControls {
                    Spacer()
                    HStack(spacing: 10) {
                        ControlPadButton(systemName: "arrow.down") { onAction(.slide) }
                        ControlPadButton(systemName: "arrow.up") { onAction(.jump) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .animation(.easeOut(duration: 0.18), value: hud.callout?.id)
        .animation(.easeOut(duration: 0.22), value: hud.biomeBanner)
    }
}

private struct ControlPadButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.white.opacity(0.92))
                .frame(width: 48, height: 48)
                .background(Color.black.opacity(0.32), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1.5))
        }
    }
}
