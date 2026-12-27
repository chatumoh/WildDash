import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: GameStore
    @State private var gameController = GameSceneController()
    @State private var showingSettings = false
    @State private var showingMissions = false

    var body: some View {
        ZStack {
            // Keep the live 3D game world mounted during playing / paused / gameOver
            if store.screen == .playing || store.screen == .paused || store.screen == .gameOver {
                SceneKitGameView(controller: gameController)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            switch store.screen {
            case .title:
                TitleView(
                    onOpenSettings: { showingSettings = true },
                    onOpenMissions: { showingMissions = true }
                )
                .transition(.opacity)

            case .characterSelect:
                CharacterSelectView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))

            case .playing:
                GameHUDView(
                    onAction: { action in gameController.enqueueInput(action) },
                    onPause: { store.pauseGame() }
                )
                .transition(.opacity)

            case .paused:
                GameHUDView(
                    onAction: { _ in },
                    onPause: {}
                )
                .allowsHitTesting(false)
                PauseOverlayView(
                    onResume: { store.resumeGame() },
                    onRestart: { store.startNewRun() },
                    onHome: { store.returnToTitle() }
                )
                .transition(.opacity)

            case .gameOver:
                if let summary = store.lastSummary {
                    GameOverView(
                        summary: summary,
                        onPlayAgain: { store.startNewRun() },
                        onCharacters: { store.openCharacterSelect() },
                        onHome: { store.returnToTitle() }
                    )
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: store.screen)
        .onAppear {
            wireControllerCallbacks()
        }
        .onChange(of: store.runID) { _ in
            gameController.startRun(
                character: store.selectedCharacter,
                biome: store.startingBiome,
                cycleBiomes: store.cycleBiomes
            )
        }
        .onChange(of: store.screen) { newScreen in
            if newScreen == .paused {
                gameController.setPaused(true)
            } else if newScreen == .playing {
                gameController.setPaused(false)
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
                .environmentObject(store)
        }
        .sheet(isPresented: $showingMissions) {
            DailyMissionsSheet()
                .environmentObject(store)
        }
        .statusBar(hidden: store.screen == .playing)
    }

    private func wireControllerCallbacks() {
        gameController.onHUDUpdate = { snapshot in
            if store.screen == .playing {
                store.hud = snapshot
            }
        }
        gameController.onGameOver = { finalSnapshot in
            store.finishRun(finalHUD: finalSnapshot)
        }
    }
}
