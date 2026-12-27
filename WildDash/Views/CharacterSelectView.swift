import SwiftUI

struct CharacterSelectView: View {
    @EnvironmentObject private var store: GameStore
    @State private var focusedIndex: Int = 0
    @State private var insufficientFundsShake = false

    private var focusedCharacter: AnimalCharacter {
        AnimalCharacter.all[focusedIndex]
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [focusedCharacter.primaryColor.opacity(0.85), Color.black.opacity(0.92)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 14) {
                // Header
                HStack {
                    Button {
                        store.returnToTitle()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .black))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.black.opacity(0.35), in: Circle())
                    }

                    Spacer()

                    Text("CHOOSE HERO")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .tracking(1.2)
                        .foregroundColor(.white)

                    Spacer()

                    StatChip(icon: "sparkles", value: "\(store.totalAcorns)", tint: .orange)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                // Live 3D Hero Preview with Next/Prev Arrows
                ZStack {
                    CharacterShowcase3DView(
                        character: focusedCharacter,
                        biome: store.startingBiome
                    )
                    .frame(height: 280)

                    HStack {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                                focusedIndex = (focusedIndex - 1 + AnimalCharacter.all.count) % AnimalCharacter.all.count
                            }
                            HapticsManager.shared.selection()
                        } label: {
                            Image(systemName: "chevron.left.circle.fill")
                                .font(.system(size: 38))
                                .foregroundColor(.white.opacity(0.9))
                                .shadow(radius: 4)
                        }
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                                focusedIndex = (focusedIndex + 1) % AnimalCharacter.all.count
                            }
                            HapticsManager.shared.selection()
                        } label: {
                            Image(systemName: "chevron.right.circle.fill")
                                .font(.system(size: 38))
                                .foregroundColor(.white.opacity(0.9))
                                .shadow(radius: 4)
                        }
                    }
                    .padding(.horizontal, 12)
                }

                // Quick Avatar Strip
                HStack(spacing: 10) {
                    ForEach(Array(AnimalCharacter.all.enumerated()), id: \.element.id) { idx, hero in
                        let unlocked = store.isUnlocked(hero)
                        let active = idx == focusedIndex
                        Button {
                            focusedIndex = idx
                            HapticsManager.shared.selection()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(hero.primaryColor)
                                    .frame(width: active ? 48 : 38, height: active ? 48 : 38)
                                    .overlay(
                                        Circle().stroke(Color.white, lineWidth: active ? 3 : 1)
                                    )
                                if unlocked {
                                    Text(String(hero.name.prefix(1)))
                                        .font(.system(size: active ? 20 : 15, weight: .black, design: .rounded))
                                        .foregroundColor(.white)
                                } else {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(.white.opacity(0.9))
                                }
                            }
                        }
                    }
                }

                // Details & Stats Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(focusedCharacter.name.uppercased())
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                            Text(focusedCharacter.title)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        Spacer()
                        HStack(spacing: 6) {
                            Image(systemName: focusedCharacter.ability.iconName)
                            Text(focusedCharacter.ability.rawValue)
                        }
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(focusedCharacter.accentColor, in: Capsule())
                    }

                    Text(focusedCharacter.ability.shortDescription)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.88))

                    VStack(spacing: 8) {
                        StatBarRow(label: "Speed", value: focusedCharacter.speedStat, color: .cyan)
                        StatBarRow(label: "Jump", value: focusedCharacter.jumpStat, color: .green)
                        StatBarRow(label: "Stamina", value: focusedCharacter.staminaStat, color: .orange)
                    }
                }
                .padding(18)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                .padding(.horizontal, 18)

                Spacer()

                // Equip / Unlock Button
                let unlocked = store.isUnlocked(focusedCharacter)
                let equipped = store.selectedCharacterID == focusedCharacter.id
                let canAfford = store.totalAcorns >= focusedCharacter.unlockCost

                Button {
                    if !store.selectOrUnlock(focusedCharacter) {
                        insufficientFundsShake.toggle()
                    } else if unlocked {
                        store.returnToTitle()
                    }
                } label: {
                    HStack(spacing: 10) {
                        if equipped {
                            Image(systemName: "checkmark.circle.fill")
                            Text("SELECTED")
                        } else if unlocked {
                            Image(systemName: "bolt.fill")
                            Text("SELECT HERO")
                        } else {
                            Image(systemName: "sparkles")
                            Text("UNLOCK FOR \(focusedCharacter.unlockCost)")
                        }
                    }
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundColor(equipped ? .white : (canAfford || unlocked ? .black : .white.opacity(0.7)))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        equipped
                        ? Color.green.opacity(0.85)
                        : (unlocked || canAfford ? Color.yellow : Color.gray.opacity(0.45)),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                    )
                }
                .offset(x: insufficientFundsShake ? -8 : 0)
                .animation(.default.repeatCount(3, autoreverses: true).speed(4), value: insufficientFundsShake)
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
        .onAppear {
            if let idx = AnimalCharacter.all.firstIndex(where: { $0.id == store.selectedCharacterID }) {
                focusedIndex = idx
            }
        }
    }
}

private struct StatBarRow: View {
    let label: String
    let value: Int
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.85))
                .frame(width: 62, alignment: .leading)

            HStack(spacing: 5) {
                ForEach(1...5, id: \.self) { step in
                    Capsule()
                        .fill(step <= value ? color : Color.white.opacity(0.18))
                        .frame(height: 9)
                }
            }
        }
    }
}
