import SceneKit
import UIKit

enum PlayerInputAction {
    case left
    case right
    case jump
    case slide
    case ability
}

private final class ActiveObstacle {
    let node: SCNNode
    let kind: ObstacleKind
    let lane: Int
    let speedMultiplier: Float
    var passed = false
    var nearMissed = false
    var destroyed = false

    init(node: SCNNode, kind: ObstacleKind, lane: Int, speedMultiplier: Float = 0.0) {
        self.node = node
        self.kind = kind
        self.lane = lane
        self.speedMultiplier = speedMultiplier
    }
}

private final class ActiveCollectible {
    let node: SCNNode
    let kind: CollectibleKind
    let lane: Int
    var collected = false

    init(node: SCNNode, kind: CollectibleKind, lane: Int) {
        self.node = node
        self.kind = kind
        self.lane = lane
    }
}

final class GameSceneController: NSObject, SCNSceneRendererDelegate {
    let scene = SCNScene()

    private let worldNode = SCNNode()
    private let sunLight = SCNLight()
    private let sunNode = SCNNode()
    private let ambientLight = SCNLight()
    private let cameraNode = SCNNode()

    private var playerRig: CharacterRig?
    private var activeCharacter: AnimalCharacter = AnimalCharacter.all[0]

    private var groundSegments: [SCNNode] = []
    private var obstacles: [ActiveObstacle] = []
    private var collectibles: [ActiveCollectible] = []

    // State & synchronization
    private let inputLock = NSLock()
    private var pendingInputs: [PlayerInputAction] = []

    private var isRunning = false
    private var isPaused = false
    private var isGameOver = false
    private var cycleBiomes = true
    private var lastUpdateTime: TimeInterval = 0
    private var elapsedRunTime: TimeInterval = 0
    private var hudSyncTimer: TimeInterval = 0

    // Player kinematics
    private var currentLane: Int = 1
    private var playerX: Float = 0
    private var playerY: Float = 0
    private var velocityY: Float = 0
    private var isGrounded = true
    private var airJumpsRemaining = 0
    private var jumpBufferTimer: Float = 0
    private var slideTimer: Float = 0
    private var invulnerabilityTimer: Float = 0
    private var cameraShakeTimer: Float = 0
    private var cameraShakeIntensity: Float = 0
    private var speedBoostTimer: Float = 0
    private var abilityActiveTimer: Float = 0
    private var abilityCharge: Double = 0

    // Gameplay metrics
    private var currentBiome: BiomeTheme = .jungle
    private var distanceTraveled: Float = 0
    private var distanceSinceBiomeChange: Float = 0
    private var nextSegmentIndex: Int = 0
    private var spawnCooldown: Float = 0
    private var baseSpeed: Float = 19.0
    private var scoreAccumulator: Float = 0
    private var score: Int = 0
    private var acorns: Int = 0
    private var hearts: Int = 3
    private var maxHearts: Int = 3
    private var combo: Int = 1
    private var comboDecayTimer: Float = 0
    private var hasShield = false
    private var nearMissCount = 0
    private var obstaclesSmashed = 0
    private var biomesCleared = 0
    private var bossWavesSurvived = 0

    // Weather & Boss Chase
    private let weatherEmitterNode = SCNNode()
    private var bossNode: SCNNode?
    private var isBossActive = false
    private var bossWaveTimer: Float = 0
    private var bossAttackCooldown: Float = 0
    private var bossTargetLane: Int = 1
    private var nextBossDistance: Float = 180.0
    private let bossWaveDuration: Float = 13.0

    private var calloutTimer: Float = 0
    private var currentCallout: FloatingCallout?
    private var bannerTimer: Float = 0
    private var currentBanner: String?
    private var warningLane: Int?

    // Callbacks executed on main thread
    var onHUDUpdate: ((RunHUDState) -> Void)?
    var onGameOver: ((RunHUDState) -> Void)?

    private let gravity: Float = -42.0
    private let baseJumpVelocity: Float = 16.5
    private let segmentCount = 8

    override init() {
        super.init()
        setupScene()
    }

    private func setupScene() {
        scene.rootNode.addChildNode(worldNode)

        // Camera behind and slightly above runner looking down track (-Z)
        let camera = SCNCamera()
        camera.fieldOfView = 58
        camera.zNear = 0.5
        camera.zFar = 160
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 5.4, 10.6)
        cameraNode.eulerAngles = SCNVector3(-0.27, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        // Directional sunlit key light with crisp shadows
        sunLight.type = .directional
        sunLight.intensity = 1250
        sunLight.color = UIColor(red: 1.0, green: 0.96, blue: 0.88, alpha: 1.0)
        sunLight.castsShadow = true
        sunLight.shadowMode = .deferred
        sunLight.shadowColor = UIColor.black.withAlphaComponent(0.32)
        sunLight.shadowRadius = 2.5
        sunLight.shadowSampleCount = 8
        sunNode.light = sunLight
        sunNode.position = SCNVector3(12, 24, 18)
        sunNode.eulerAngles = SCNVector3(-0.82, 0.52, 0)
        scene.rootNode.addChildNode(sunNode)

        // Ambient fill light so cartoon colors stay vibrant
        ambientLight.type = .ambient
        ambientLight.intensity = 620
        ambientLight.color = UIColor(red: 0.88, green: 0.94, blue: 1.0, alpha: 1.0)
        let ambientNode = SCNNode()
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)

        // Distance fog for depth & biome atmosphere
        scene.fogStartDistance = 48
        scene.fogEndDistance = 125
        scene.fogDensityExponent = 1.3

        // Weather emitter hovering above the track
        weatherEmitterNode.position = SCNVector3(0, 14.0, -18.0)
        scene.rootNode.addChildNode(weatherEmitterNode)

        applyBiomeAtmosphere(.jungle, animated: false)
    }

    // MARK: - Public Controls

    func startRun(character: AnimalCharacter, biome: BiomeTheme, cycleBiomes: Bool) {
        inputLock.lock()
        pendingInputs.removeAll()
        inputLock.unlock()

        activeCharacter = character
        currentBiome = biome
        self.cycleBiomes = cycleBiomes

        // Reset world
        worldNode.childNodes.forEach { $0.removeFromParentNode() }
        groundSegments.removeAll()
        obstacles.removeAll()
        collectibles.removeAll()

        // Build character rig
        let rig = CharacterNodeBuilder.build(character: character)
        playerRig = rig
        worldNode.addChildNode(rig.root)

        // Reset kinematics & metrics
        currentLane = 1
        playerX = 0
        playerY = 0
        velocityY = 0
        isGrounded = true
        airJumpsRemaining = character.species == .squirrel ? 1 : 0
        jumpBufferTimer = 0
        slideTimer = 0
        invulnerabilityTimer = 0
        cameraShakeTimer = 0
        speedBoostTimer = 0
        abilityActiveTimer = 0
        abilityCharge = 0.35 // Start partially charged so players can try their ability soon

        distanceTraveled = 0
        distanceSinceBiomeChange = 0
        nextSegmentIndex = 0
        spawnCooldown = 18.0
        baseSpeed = 19.0
        scoreAccumulator = 0
        score = 0
        acorns = 0
        maxHearts = character.maxHearts
        hearts = maxHearts
        combo = 1
        comboDecayTimer = 0
        hasShield = false
        nearMissCount = 0
        obstaclesSmashed = 0
        biomesCleared = 0
        bossWavesSurvived = 0
        bossNode?.removeFromParentNode()
        bossNode = nil
        isBossActive = false
        bossWaveTimer = 0
        bossAttackCooldown = 0
        bossTargetLane = 1
        nextBossDistance = 180.0
        calloutTimer = 0
        currentCallout = nil
        bannerTimer = 2.4
        currentBanner = biome.displayName
        warningLane = nil

        lastUpdateTime = 0
        elapsedRunTime = 0
        hudSyncTimer = 0
        isGameOver = false
        isPaused = false
        isRunning = true

        applyBiomeAtmosphere(biome, animated: false)

        // Build initial runway segments
        let segLen = Float(BiomeEnvironmentBuilder.segmentLength)
        for i in 0..<segmentCount {
            let segment = BiomeEnvironmentBuilder.buildGroundSegment(biome: biome, segmentIndex: nextSegmentIndex)
            nextSegmentIndex += 1
            segment.position = SCNVector3(0, 0, Float(1 - i) * segLen)
            worldNode.addChildNode(segment)
            groundSegments.append(segment)
        }

        // Starter row of inviting golden acorns straight ahead
        spawnAcornLine(lane: 1, startZ: -20, count: 5, spacing: 2.6, y: 1.0)

        pushHUDUpdate()
    }

    func setPaused(_ paused: Bool) {
        isPaused = paused
        if paused {
            lastUpdateTime = 0
        }
    }

    func enqueueInput(_ action: PlayerInputAction) {
        guard isRunning, !isPaused, !isGameOver else { return }
        inputLock.lock()
        pendingInputs.append(action)
        inputLock.unlock()
    }

    // MARK: - Frame Loop (SCNSceneRendererDelegate)

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard isRunning, !isPaused, !isGameOver else { return }

        if lastUpdateTime == 0 {
            lastUpdateTime = time
            return
        }
        let dt = Float(min(0.05, max(0.001, time - lastUpdateTime)))
        lastUpdateTime = time
        elapsedRunTime += Double(dt)

        processInputs()
        updateTimers(dt: dt)
        updatePlayerPhysics(dt: dt)

        let forwardSpeed = currentForwardSpeed()
        let deltaZ = forwardSpeed * dt
        distanceTraveled += deltaZ
        distanceSinceBiomeChange += deltaZ

        scoreAccumulator += deltaZ * Float(combo) * 1.15
        score = max(score, Int(scoreAccumulator))

        // Slowly escalate difficulty over time
        let targetBaseSpeed = min(35.0, 19.0 + distanceTraveled * 0.0115)
        baseSpeed += (targetBaseSpeed - baseSpeed) * min(1.0, dt * 2.0)

        // Charge special ability naturally
        let chargeRate = 1.0 / activeCharacter.ability.chargeDuration
        if abilityActiveTimer <= 0 {
            abilityCharge = min(1.0, abilityCharge + Double(dt) * chargeRate)
        }

        updateBiomeProgression()
        updateBossChase(dt: dt)
        updateGroundSegments(deltaZ: deltaZ)
        updateSpawner(deltaZ: deltaZ)
        updateObstacles(deltaZ: deltaZ, dt: dt)
        updateCollectibles(deltaZ: deltaZ, dt: dt)
        updateCharacterAnimation(dt: dt, speed: forwardSpeed)
        updateCamera(dt: dt, speed: forwardSpeed)

        hudSyncTimer += Double(dt)
        if hudSyncTimer >= 0.06 {
            hudSyncTimer = 0
            pushHUDUpdate()
        }
    }

    private func currentForwardSpeed() -> Float {
        var speed = baseSpeed * activeCharacter.speedMultiplier
        if speedBoostTimer > 0 {
            speed *= 1.32
        }
        if isSpinBoostActive() {
            speed *= 1.38
        }
        return speed
    }

    private func isSpinBoostActive() -> Bool {
        activeCharacter.ability == .spinBoost && abilityActiveTimer > 0
    }

    private func isSmashActive() -> Bool {
        (activeCharacter.ability == .earthSmash || activeCharacter.ability == .spinBoost) && abilityActiveTimer > 0
    }

    private func isMagnetActive() -> Bool {
        activeCharacter.ability == .acornMagnet && abilityActiveTimer > 0
    }

    // MARK: - Input Handling

    private func processInputs() {
        inputLock.lock()
        let queue = pendingInputs
        pendingInputs.removeAll()
        inputLock.unlock()

        for action in queue {
            switch action {
            case .left:
                if currentLane > 0 {
                    currentLane -= 1
                    AudioManager.shared.play(.laneSwitch)
                    HapticsManager.shared.light()
                }
            case .right:
                if currentLane < 2 {
                    currentLane += 1
                    AudioManager.shared.play(.laneSwitch)
                    HapticsManager.shared.light()
                }
            case .jump:
                if isGrounded {
                    performJump(isDouble: false)
                } else if airJumpsRemaining > 0 || (activeCharacter.ability == .skyGlide && abilityActiveTimer > 0) {
                    if airJumpsRemaining > 0 {
                        airJumpsRemaining -= 1
                    }
                    performJump(isDouble: true)
                } else {
                    jumpBufferTimer = 0.16
                }
            case .slide:
                if !isGrounded {
                    // Fast slam down into roll!
                    velocityY = min(velocityY, -28.0)
                }
                slideTimer = 0.72
                AudioManager.shared.play(.slide)
                HapticsManager.shared.light()
            case .ability:
                tryActivateAbility()
            }
        }
    }

    private func performJump(isDouble: Bool) {
        isGrounded = false
        slideTimer = 0
        jumpBufferTimer = 0
        let boost: Float = isDouble ? 0.94 : 1.0
        velocityY = baseJumpVelocity * activeCharacter.jumpMultiplier * boost
        AudioManager.shared.play(.jump)
        HapticsManager.shared.light()
        spawnBurst(at: SCNVector3(playerX, max(0.2, playerY), 0), color: currentBiome.groundColor, count: 5)
    }

    private func tryActivateAbility() {
        guard abilityCharge >= 1.0, abilityActiveTimer <= 0 else { return }
        abilityCharge = 0
        abilityActiveTimer = Float(activeCharacter.ability.activeDuration)

        switch activeCharacter.ability {
        case .spinBoost:
            invulnerabilityTimer = max(invulnerabilityTimer, abilityActiveTimer)
            showCallout("SPIN BOOST!", positive: true)
            triggerCameraShake(intensity: 0.25, duration: 0.25)
        case .skyGlide:
            airJumpsRemaining = 2
            showCallout("AIR GLIDE!", positive: true)
        case .vineShield:
            hasShield = true
            showCallout("VINE SHIELD!", positive: true)
        case .earthSmash:
            showCallout("BOULDER SMASH!", positive: true)
            triggerCameraShake(intensity: 0.28, duration: 0.22)
        case .acornMagnet:
            showCallout("ACORN PULL!", positive: true)
        }

        AudioManager.shared.play(.ability)
        HapticsManager.shared.success()
        spawnBurst(at: SCNVector3(playerX, playerY + 1.0, 0), color: activeCharacter.accentUIColor, count: 12)
        pushHUDUpdate()
    }

    // MARK: - Updates

    private func updateTimers(dt: Float) {
        if jumpBufferTimer > 0 { jumpBufferTimer = max(0, jumpBufferTimer - dt) }
        if slideTimer > 0 { slideTimer = max(0, slideTimer - dt) }
        if invulnerabilityTimer > 0 { invulnerabilityTimer = max(0, invulnerabilityTimer - dt) }
        if cameraShakeTimer > 0 { cameraShakeTimer = max(0, cameraShakeTimer - dt) }
        if speedBoostTimer > 0 { speedBoostTimer = max(0, speedBoostTimer - dt) }
        if abilityActiveTimer > 0 { abilityActiveTimer = max(0, abilityActiveTimer - dt) }

        if comboDecayTimer > 0 {
            comboDecayTimer -= dt
            if comboDecayTimer <= 0 {
                combo = max(1, combo - 1)
                comboDecayTimer = combo > 1 ? 5.5 : 0
            }
        }

        if calloutTimer > 0 {
            calloutTimer -= dt
            if calloutTimer <= 0 {
                currentCallout = nil
            }
        }

        if bannerTimer > 0 {
            bannerTimer -= dt
            if bannerTimer <= 0 {
                currentBanner = nil
            }
        }
    }

    private func updatePlayerPhysics(dt: Float) {
        let targetX = BiomeEnvironmentBuilder.laneX(for: currentLane)
        let laneBlend = min(1.0, dt * 16.5)
        playerX += (targetX - playerX) * laneBlend

        if !isGrounded {
            let effectiveGravity: Float = (activeCharacter.ability == .skyGlide && abilityActiveTimer > 0 && velocityY < 0)
                ? gravity * 0.56
                : gravity
            velocityY += effectiveGravity * dt
            playerY += velocityY * dt

            if playerY <= 0 {
                playerY = 0
                velocityY = 0
                isGrounded = true
                airJumpsRemaining = activeCharacter.species == .squirrel ? 1 : 0
                if jumpBufferTimer > 0 {
                    performJump(isDouble: false)
                }
            }
        }
    }

    private func updateBiomeProgression() {
        guard cycleBiomes else { return }
        if distanceSinceBiomeChange >= BiomeTheme.transitionDistance {
            distanceSinceBiomeChange = 0
            currentBiome = currentBiome.next
            biomesCleared += 1
            scoreAccumulator += 150
            currentBanner = currentBiome.displayName
            bannerTimer = 2.6
            applyBiomeAtmosphere(currentBiome, animated: true)
            AudioManager.shared.play(.biomeFanfare)
            HapticsManager.shared.success()
            showCallout("+150 NEW ZONE!", positive: true)
        }
    }

    private func applyBiomeAtmosphere(_ biome: BiomeTheme, animated: Bool) {
        let apply = {
            self.scene.background.contents = biome.skyTopColor
            self.scene.fogColor = biome.fogColor
            switch biome {
            case .jungle:
                self.sunLight.color = UIColor(red: 1.0, green: 0.96, blue: 0.86, alpha: 1.0)
                self.sunLight.intensity = 1220
            case .mountain:
                self.sunLight.color = UIColor(red: 0.92, green: 0.97, blue: 1.0, alpha: 1.0)
                self.sunLight.intensity = 1320
            case .wild:
                self.sunLight.color = UIColor(red: 1.0, green: 0.84, blue: 0.64, alpha: 1.0)
                self.sunLight.intensity = 1280
            }
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 1.4
            apply()
            SCNTransaction.commit()
        } else {
            apply()
        }

        // Swap dynamic weather emitter cleanly for the current biome
        weatherEmitterNode.removeAllParticleSystems()
        let weather = BiomeEnvironmentBuilder.makeWeatherSystem(biome: biome)
        weatherEmitterNode.addParticleSystem(weather)
    }

    private func updateBossChase(dt: Float) {
        if !isBossActive {
            if distanceTraveled >= nextBossDistance {
                isBossActive = true
                bossWaveTimer = bossWaveDuration
                bossAttackCooldown = 2.0
                bossTargetLane = currentLane
                nextBossDistance = distanceTraveled + 260.0

                let node = BiomeEnvironmentBuilder.buildBoss(biome: currentBiome)
                node.position = SCNVector3(0, 6.2, -32.0)
                worldNode.addChildNode(node)
                bossNode = node

                let name = BiomeEnvironmentBuilder.bossName(for: currentBiome)
                currentBanner = "\(name) CHASE!"
                bannerTimer = 2.2
                showCallout("DODGE THE ATTACKS!", positive: false)
                triggerCameraShake(intensity: 0.30, duration: 0.35)
                AudioManager.shared.play(.shieldBreak)
                HapticsManager.shared.warning()
            }
            return
        }

        guard let boss = bossNode else {
            isBossActive = false
            return
        }

        bossWaveTimer -= dt

        // Swoop boss smoothly toward target lane with menacing hover bob
        let targetX = BiomeEnvironmentBuilder.laneX(for: bossTargetLane)
        boss.position.x += (targetX - boss.position.x) * min(1.0, dt * 4.2)
        boss.position.y = 4.6 + sin(Float(elapsedRunTime) * 4.5) * 0.45
        boss.position.z = -31.0 + sin(Float(elapsedRunTime) * 2.2) * 1.8
        boss.eulerAngles.z = max(-0.28, min(0.28, (boss.position.x - targetX) * 0.14))

        bossAttackCooldown -= dt
        if bossAttackCooldown <= 0 && bossWaveTimer > 1.2 {
            bossAttackCooldown = Float.random(in: 2.1...2.9)
            let attackLane = Int.random(in: 0...2)
            bossTargetLane = attackLane
            warningLane = attackLane

            let hazard = BiomeEnvironmentBuilder.buildObstacle(kind: .rollingHazard, biome: currentBiome)
            hazard.position = SCNVector3(BiomeEnvironmentBuilder.laneX(for: attackLane), 0, -32.0)
            worldNode.addChildNode(hazard)
            obstacles.append(ActiveObstacle(node: hazard, kind: .rollingHazard, lane: attackLane, speedMultiplier: 0.65))

            spawnBurst(at: SCNVector3(boss.position.x, boss.position.y - 1.0, boss.position.z + 1.5), color: currentBiome.obstacleAccentColor, count: 6)
            AudioManager.shared.play(.smash)
        }

        if bossWaveTimer <= 0 {
            let pos = boss.position
            spawnBurst(at: pos, color: .systemYellow, count: 18)
            boss.removeFromParentNode()
            bossNode = nil
            isBossActive = false
            bossWavesSurvived += 1
            scoreAccumulator += 300
            acorns += 15
            combo = min(8, combo + 1)
            comboDecayTimer = 6.5
            showCallout("WAVE CLEARED! +300", positive: true)
            triggerCameraShake(intensity: 0.35, duration: 0.25)
            AudioManager.shared.play(.biomeFanfare)
            HapticsManager.shared.success()
        }
    }

    private func updateGroundSegments(deltaZ: Float) {
        let segLen = Float(BiomeEnvironmentBuilder.segmentLength)
        for idx in groundSegments.indices {
            let seg = groundSegments[idx]
            seg.position.z += deltaZ
            if seg.position.z > segLen * 1.35 {
                let minZ = groundSegments.map { $0.position.z }.min() ?? 0
                let newSeg = BiomeEnvironmentBuilder.buildGroundSegment(biome: currentBiome, segmentIndex: nextSegmentIndex)
                nextSegmentIndex += 1
                newSeg.position = SCNVector3(0, 0, minZ - segLen)
                seg.removeFromParentNode()
                worldNode.addChildNode(newSeg)
                groundSegments[idx] = newSeg
            }
        }
    }

    private func updateSpawner(deltaZ: Float) {
        spawnCooldown -= deltaZ
        guard spawnCooldown <= 0 else { return }

        let difficultyRatio = min(1.0, distanceTraveled / 950.0)
        spawnCooldown = Float.random(in: (14.5 - difficultyRatio * 4.5)...(20.5 - difficultyRatio * 4.5))
        let spawnZ: Float = -105.0

        // Always keep at least one safe lane guaranteed
        let safeLane = Int.random(in: 0...2)
        let obstacleLanes = [0, 1, 2].filter { $0 != safeLane }

        // Choose whether 1 or 2 lanes get obstacles (ramps smoothly with distance; single-lane during boss chase)
        let doubleHazardChance: Float = isBossActive ? 0.0 : (0.28 + difficultyRatio * 0.44)
        let chosenLanes: [Int] = Float.random(in: 0...1) < doubleHazardChance ? obstacleLanes : [obstacleLanes.randomElement() ?? (safeLane == 0 ? 1 : 0)]

        for lane in chosenLanes {
            let kind = pickObstacleKind(difficultyRatio: difficultyRatio)
            let node = BiomeEnvironmentBuilder.buildObstacle(kind: kind, biome: currentBiome)
            node.position = SCNVector3(BiomeEnvironmentBuilder.laneX(for: lane), 0, spawnZ)
            worldNode.addChildNode(node)

            let rollSpeed: Float = kind == .rollingHazard ? 0.55 : 0.0
            obstacles.append(ActiveObstacle(node: node, kind: kind, lane: lane, speedMultiplier: rollSpeed))

            // Add reward acorns above jumpable barriers!
            if kind == .lowBarrier || kind == .groundHazard {
                spawnAcornArc(lane: lane, centerZ: spawnZ)
            }
        }

        // Put guiding acorns or powerups in the safe lane
        let roll = Float.random(in: 0...1)
        if roll < 0.14 && hearts < maxHearts {
            spawnCollectible(kind: .heartBerry, lane: safeLane, z: spawnZ + 1.5, y: 1.2)
        } else if roll < 0.24 && !hasShield {
            spawnCollectible(kind: .shieldBubble, lane: safeLane, z: spawnZ + 1.5, y: 1.2)
        } else if roll < 0.42 {
            spawnCollectible(kind: .speedRing, lane: safeLane, z: spawnZ, y: 1.1)
            spawnAcornLine(lane: safeLane, startZ: spawnZ - 6, count: 4, spacing: 2.5, y: 1.0)
        } else {
            spawnAcornLine(lane: safeLane, startZ: spawnZ - 3, count: 4, spacing: 2.4, y: 1.0)
        }
    }

    private func pickObstacleKind(difficultyRatio: Float) -> ObstacleKind {
        let roll = Float.random(in: 0...1)
        if roll < 0.26 {
            return .lowBarrier
        } else if roll < 0.48 {
            return .highGate
        } else if roll < 0.68 {
            return .tallPillar
        } else if roll < 0.84 {
            return .groundHazard
        } else {
            return difficultyRatio > 0.08 ? .rollingHazard : .lowBarrier
        }
    }

    private func spawnCollectible(kind: CollectibleKind, lane: Int, z: Float, y: Float) {
        let node = BiomeEnvironmentBuilder.buildCollectible(kind: kind)
        node.position = SCNVector3(BiomeEnvironmentBuilder.laneX(for: lane), y, z)
        worldNode.addChildNode(node)
        collectibles.append(ActiveCollectible(node: node, kind: kind, lane: lane))
    }

    private func spawnAcornLine(lane: Int, startZ: Float, count: Int, spacing: Float, y: Float) {
        for i in 0..<count {
            spawnCollectible(kind: .acorn, lane: lane, z: startZ - Float(i) * spacing, y: y)
        }
    }

    private func spawnAcornArc(lane: Int, centerZ: Float) {
        let offsets: [(Float, Float)] = [(-2.4, 1.4), (0, 2.7), (2.4, 1.4)]
        for (dz, y) in offsets {
            spawnCollectible(kind: .acorn, lane: lane, z: centerZ + dz, y: y)
        }
    }

    private func updateObstacles(deltaZ: Float, dt: Float) {
        var incomingWarning: Int?
        var remaining: [ActiveObstacle] = []
        let isSliding = slideTimer > 0

        for obs in obstacles {
            guard !obs.destroyed else {
                obs.node.removeFromParentNode()
                continue
            }

            let speedBoost = obs.kind == .rollingHazard ? (deltaZ * (1.0 + obs.speedMultiplier)) : deltaZ
            obs.node.position.z += speedBoost

            if obs.kind == .rollingHazard, let spinTarget = obs.node.childNode(withName: "spinTarget", recursively: false) {
                spinTarget.eulerAngles.x += dt * 7.5
            }

            let oz = obs.node.position.z
            let ox = obs.node.position.x

            // Warning indicator for incoming rolling boulder
            if obs.kind == .rollingHazard && oz < -10 && oz > -58 {
                incomingWarning = obs.lane
            }

            // Forgiving collision check
            let zWindow: Float = obs.kind == .groundHazard ? 1.55 : 0.92
            if abs(oz) < zWindow && abs(playerX - ox) < 1.12 {
                let hit = didCollide(with: obs.kind, playerY: playerY, isSliding: isSliding)
                if hit {
                    handleObstacleCollision(obs)
                    if obs.destroyed {
                        obs.node.removeFromParentNode()
                        continue
                    }
                } else if !obs.nearMissed {
                    obs.nearMissed = true
                    awardNearMiss()
                }
            }

            // Side near-miss reward when zipping past in adjacent lane
            if !obs.passed && oz > 1.2 {
                obs.passed = true
                if !obs.nearMissed && abs(playerX - ox) < 3.1 && abs(playerX - ox) > 1.25 {
                    obs.nearMissed = true
                    awardNearMiss()
                }
            }

            if oz > 20 {
                obs.node.removeFromParentNode()
            } else {
                remaining.append(obs)
            }
        }

        obstacles = remaining
        warningLane = incomingWarning
    }

    private func didCollide(with kind: ObstacleKind, playerY: Float, isSliding: Bool) -> Bool {
        switch kind {
        case .lowBarrier:
            return playerY < 0.95
        case .highGate:
            return !isSliding && playerY < 2.25
        case .tallPillar:
            return true
        case .rollingHazard:
            return playerY < 1.45
        case .groundHazard:
            return playerY < 0.28
        }
    }

    private func handleObstacleCollision(_ obs: ActiveObstacle) {
        if isSmashActive() {
            obs.destroyed = true
            obstaclesSmashed += 1
            scoreAccumulator += 50
            combo = min(8, combo + 1)
            comboDecayTimer = 6.0
            spawnBurst(at: SCNVector3(obs.node.position.x, 1.1, obs.node.position.z), color: currentBiome.obstacleAccentColor, count: 14)
            triggerCameraShake(intensity: 0.30, duration: 0.18)
            AudioManager.shared.play(.smash)
            HapticsManager.shared.heavy()
            showCallout("SMASH! +50", positive: true)
            return
        }

        if invulnerabilityTimer > 0 {
            return
        }

        if hasShield {
            hasShield = false
            invulnerabilityTimer = 1.15
            obs.destroyed = true
            spawnBurst(at: SCNVector3(playerX, playerY + 1.0, 0), color: .cyan, count: 12)
            triggerCameraShake(intensity: 0.26, duration: 0.18)
            AudioManager.shared.play(.shieldBreak)
            HapticsManager.shared.warning()
            showCallout("SHIELD SAVED!", positive: true)
            return
        }

        // Lose 1 heart
        hearts -= 1
        combo = 1
        comboDecayTimer = 0
        invulnerabilityTimer = 1.55
        obs.destroyed = true
        triggerCameraShake(intensity: 0.45, duration: 0.28)
        spawnBurst(at: SCNVector3(playerX, playerY + 1.0, 0), color: .systemRed, count: 12)
        AudioManager.shared.play(.hit)
        HapticsManager.shared.error()
        showCallout(hearts > 0 ? "OUCH!" : "KO!", positive: false)

        if hearts <= 0 {
            triggerGameOver()
        }
    }

    private func awardNearMiss() {
        nearMissCount += 1
        scoreAccumulator += 25
        comboDecayTimer = 6.0
        AudioManager.shared.play(.nearMiss)
        HapticsManager.shared.light()
        showCallout("CLOSE CALL +25", positive: true)
    }

    private func updateCollectibles(deltaZ: Float, dt: Float) {
        let magnetRange: Float = isMagnetActive() ? 11.5 : 0.0
        var remaining: [ActiveCollectible] = []

        for item in collectibles {
            guard !item.collected else {
                item.node.removeFromParentNode()
                continue
            }

            item.node.position.z += deltaZ

            // Magnet attraction pull
            if magnetRange > 0 && (item.kind == .acorn || item.kind == .speedRing) {
                let dx = playerX - item.node.position.x
                let dy = (playerY + 1.0) - item.node.position.y
                let dz = -item.node.position.z
                let distSq = dx * dx + dy * dy + dz * dz
                if distSq < magnetRange * magnetRange && distSq > 0.01 {
                    let pull = min(1.0, dt * 11.0)
                    item.node.position.x += dx * pull
                    item.node.position.y += dy * pull
                    item.node.position.z += dz * pull
                }
            }

            let dx = abs(playerX - item.node.position.x)
            let dy = abs((playerY + 1.0) - item.node.position.y)
            let dz = abs(item.node.position.z)

            if dx < 1.35 && dy < 1.55 && dz < 1.35 {
                item.collected = true
                handlePickup(item)
                item.node.removeFromParentNode()
                continue
            }

            if item.node.position.z > 18 {
                item.node.removeFromParentNode()
            } else {
                remaining.append(item)
            }
        }
        collectibles = remaining
    }

    private func handlePickup(_ item: ActiveCollectible) {
        let pos = SCNVector3(item.node.position.x, item.node.position.y, item.node.position.z)
        switch item.kind {
        case .acorn:
            acorns += 1
            scoreAccumulator += Float(10 * combo)
            abilityCharge = min(1.0, abilityCharge + 0.035)
            spawnBurst(at: pos, color: .systemYellow, count: 5)
            AudioManager.shared.play(.acorn)
        case .speedRing:
            acorns += 3
            scoreAccumulator += Float(40 * combo)
            combo = min(8, combo + 1)
            comboDecayTimer = 6.5
            speedBoostTimer = max(speedBoostTimer, 2.2)
            abilityCharge = min(1.0, abilityCharge + 0.12)
            spawnBurst(at: pos, color: .systemOrange, count: 10)
            AudioManager.shared.play(.speedRing)
            HapticsManager.shared.medium()
            showCallout("BOOST RING!", positive: true)
        case .heartBerry:
            hearts = min(maxHearts, hearts + 1)
            scoreAccumulator += 30
            spawnBurst(at: pos, color: .systemPink, count: 9)
            AudioManager.shared.play(.powerup)
            HapticsManager.shared.success()
            showCallout("+1 HEART!", positive: true)
        case .shieldBubble:
            hasShield = true
            scoreAccumulator += 30
            spawnBurst(at: pos, color: .cyan, count: 10)
            AudioManager.shared.play(.powerup)
            HapticsManager.shared.success()
            showCallout("SHIELD UP!", positive: true)
        }
    }

    // MARK: - Character Animation & VFX

    private func updateCharacterAnimation(dt: Float, speed: Float) {
        guard let rig = playerRig else { return }

        rig.root.position = SCNVector3(playerX, playerY, 0)

        // Contact shadow stays planted on track
        if let shadow = rig.root.childNode(withName: "contactShadow", recursively: false) {
            shadow.position = SCNVector3(0, -playerY + 0.02, 0)
            let s = max(0.38, 1.0 - playerY * 0.16)
            shadow.scale = SCNVector3(s, 1.0, s)
        }

        // Banking lean when carving between lanes
        let targetX = BiomeEnvironmentBuilder.laneX(for: currentLane)
        let bankAngle = max(-0.34, min(0.34, (playerX - targetX) * 0.22))
        rig.root.eulerAngles = SCNVector3(0, 0, bankAngle)

        // Invulnerability blink
        if invulnerabilityTimer > 0 && !isSpinBoostActive() {
            let visible = Int(invulnerabilityTimer * 18.0) % 2 == 0
            rig.bodyPivot.opacity = visible ? 1.0 : 0.32
        } else {
            rig.bodyPivot.opacity = 1.0
        }

        // Spin-ball mode during slide or Spin Boost
        let useSpinBall = slideTimer > 0 || isSpinBoostActive()
        rig.spinBall.isHidden = !useSpinBall
        rig.bodyPivot.isHidden = useSpinBall
        if useSpinBall {
            rig.spinBall.eulerAngles.x -= dt * 20.0
            let ballScale: Float = isSpinBoostActive() ? 1.18 : 0.92
            rig.spinBall.scale = SCNVector3(ballScale, ballScale, ballScale)
        } else {
            // Energetic Sonic-style running cycle
            let cadence = speed * 0.78
            let cycle = Float(elapsedRunTime) * cadence

            if isGrounded {
                let swing = sin(cycle) * 0.92
                rig.leftLeg.eulerAngles.x = swing
                rig.rightLeg.eulerAngles.x = -swing
                rig.leftArm.eulerAngles.x = -swing * 0.85
                rig.rightArm.eulerAngles.x = swing * 0.85
                rig.bodyPivot.position.y = abs(cos(cycle)) * 0.16
                rig.bodyPivot.eulerAngles.x = -0.18 // forward speed lean
            } else {
                // Heroic mid-air pose
                rig.leftLeg.eulerAngles.x = 0.45
                rig.rightLeg.eulerAngles.x = -0.35
                rig.leftArm.eulerAngles.x = -0.95
                rig.rightArm.eulerAngles.x = -0.95
                rig.bodyPivot.eulerAngles.x = max(-0.35, min(0.35, -velocityY * 0.02))
            }

            if let tail = rig.tail {
                tail.eulerAngles.y = sin(cycle * 0.8) * 0.28
            }
        }

        // Shield & Magnet auras
        rig.shieldSphere.isHidden = !hasShield
        if hasShield {
            let pulse = 1.0 + sin(Float(elapsedRunTime) * 6.0) * 0.04
            rig.shieldSphere.scale = SCNVector3(pulse, pulse, pulse)
        }

        rig.magnetRing.isHidden = !isMagnetActive()
        if isMagnetActive() {
            rig.magnetRing.eulerAngles.y += dt * 5.0
            rig.magnetRing.eulerAngles.x = Float.pi * 0.5 + sin(Float(elapsedRunTime) * 4.0) * 0.22
        }
    }

    private func updateCamera(dt: Float, speed: Float) {
        let targetCamX = playerX * 0.52
        let targetCamY = 5.4 + playerY * 0.28
        let targetCamZ: Float = (speedBoostTimer > 0 || isSpinBoostActive()) ? 11.4 : 10.6

        var camX = cameraNode.position.x + (targetCamX - cameraNode.position.x) * min(1.0, dt * 7.5)
        var camY = cameraNode.position.y + (targetCamY - cameraNode.position.y) * min(1.0, dt * 7.5)
        let camZ = cameraNode.position.z + (targetCamZ - cameraNode.position.z) * min(1.0, dt * 5.0)

        if cameraShakeTimer > 0 {
            camX += Float.random(in: -cameraShakeIntensity...cameraShakeIntensity)
            camY += Float.random(in: -cameraShakeIntensity...cameraShakeIntensity)
        }

        cameraNode.position = SCNVector3(camX, camY, camZ)
        if let cam = cameraNode.camera {
            let targetFOV: CGFloat = (speedBoostTimer > 0 || isSpinBoostActive()) ? 68.0 : 58.0
            cam.fieldOfView += (targetFOV - cam.fieldOfView) * CGFloat(min(1.0, dt * 5.5))
        }
    }

    private func triggerCameraShake(intensity: Float, duration: Float) {
        cameraShakeIntensity = max(cameraShakeIntensity, intensity)
        cameraShakeTimer = max(cameraShakeTimer, duration)
    }

    private func spawnBurst(at position: SCNVector3, color: UIColor, count: Int) {
        let geo = SCNBox(width: 0.24, height: 0.24, length: 0.24, chamferRadius: 0.06)
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.emission.contents = color.withAlphaComponent(0.35)
        geo.materials = [mat]

        for _ in 0..<count {
            let particle = SCNNode(geometry: geo)
            particle.position = position
            worldNode.addChildNode(particle)

            let dx = CGFloat.random(in: -2.6...2.6)
            let dy = CGFloat.random(in: 1.0...3.8)
            let dz = CGFloat.random(in: -2.2...2.2)

            let move = SCNAction.moveBy(x: dx, y: dy, z: dz, duration: 0.42)
            move.timingMode = .easeOut
            let shrink = SCNAction.scale(to: 0.05, duration: 0.42)
            let spin = SCNAction.rotateBy(x: 4, y: 5, z: 3, duration: 0.42)
            let group = SCNAction.group([move, shrink, spin])
            particle.runAction(SCNAction.sequence([group, SCNAction.removeFromParentNode()]))
        }
    }

    private func showCallout(_ text: String, positive: Bool) {
        currentCallout = FloatingCallout(text: text, isPositive: positive)
        calloutTimer = 1.05
    }

    private func makeHUDSnapshot() -> RunHUDState {
        let activeDur = max(0.1, activeCharacter.ability.activeDuration)
        return RunHUDState(
            score: score,
            distance: Int(distanceTraveled),
            acorns: acorns,
            hearts: max(0, hearts),
            maxHearts: maxHearts,
            combo: combo,
            speedKmh: Int(currentForwardSpeed() * 1.8),
            currentBiome: currentBiome,
            biomeProgress: Double(min(1.0, distanceSinceBiomeChange / BiomeTheme.transitionDistance)),
            abilityCharge: abilityCharge,
            isAbilityActive: abilityActiveTimer > 0,
            activeAbilityRemaining: Double(abilityActiveTimer) / activeDur,
            hasShield: hasShield,
            isInvulnerable: invulnerabilityTimer > 0,
            nearMissCount: nearMissCount,
            obstaclesSmashed: obstaclesSmashed,
            biomesCleared: biomesCleared,
            bossWavesSurvived: bossWavesSurvived,
            isBossActive: isBossActive,
            bossName: BiomeEnvironmentBuilder.bossName(for: currentBiome),
            bossProgress: isBossActive ? Double(max(0, min(1, 1.0 - bossWaveTimer / bossWaveDuration))) : 0.0,
            dangerWarningLane: warningLane,
            callout: currentCallout,
            biomeBanner: currentBanner
        )
    }

    private func pushHUDUpdate() {
        let snapshot = makeHUDSnapshot()
        DispatchQueue.main.async { [weak self] in
            self?.onHUDUpdate?(snapshot)
        }
    }

    private func triggerGameOver() {
        guard !isGameOver else { return }
        isGameOver = true
        isRunning = false
        AudioManager.shared.play(.gameOver)
        let finalSnapshot = makeHUDSnapshot()
        DispatchQueue.main.async { [weak self] in
            self?.onGameOver?(finalSnapshot)
        }
    }
}
