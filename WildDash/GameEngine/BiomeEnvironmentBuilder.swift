import SceneKit
import UIKit

enum BiomeEnvironmentBuilder {
    static let trackWidth: CGFloat = 10.6
    static let segmentLength: CGFloat = 24.0
    static let laneOffset: Float = 2.8

    static func laneX(for laneIndex: Int) -> Float {
        Float(laneIndex - 1) * laneOffset
    }

    // MARK: - Ground Segment & Biome Scenery

    static func buildGroundSegment(biome: BiomeTheme, segmentIndex: Int) -> SCNNode {
        let segment = SCNNode()
        segment.name = "groundSegment"

        // Main track slab
        let roadGeo = SCNBox(width: trackWidth, height: 1.0, length: segmentLength + 0.15, chamferRadius: 0.08)
        let roadMat = makeMat(color: biome.groundColor, roughness: 0.85)
        roadGeo.materials = [roadMat]
        let road = SCNNode(geometry: roadGeo)
        road.position = SCNVector3(0, -0.5, 0)
        road.receiveShadow = true
        segment.addChildNode(road)

        // Subtle alternating lane runner strips for sense of speed
        let stripeMat = makeMat(color: biome.laneStripeColor, roughness: 0.78)
        for x in [-laneOffset * 0.5, laneOffset * 0.5] {
            let stripGeo = SCNBox(width: 0.22, height: 0.04, length: segmentLength - 1.5, chamferRadius: 0.01)
            stripGeo.materials = [stripeMat]
            let strip = SCNNode(geometry: stripGeo)
            strip.position = SCNVector3(x, 0.01, 0)
            segment.addChildNode(strip)
        }

        // Raised side borders
        let edgeMat = makeMat(color: biome.edgeColor, roughness: 0.80)
        for side: Float in [-1, 1] {
            let edgeGeo = SCNBox(width: 1.4, height: 0.65, length: segmentLength + 0.15, chamferRadius: 0.12)
            edgeGeo.materials = [edgeMat]
            let edge = SCNNode(geometry: edgeGeo)
            edge.position = SCNVector3(side * Float(trackWidth * 0.5 + 0.65), 0.10, 0)
            edge.receiveShadow = true
            segment.addChildNode(edge)

            // Outer vista apron
            let apronGeo = SCNBox(width: 26.0, height: 0.8, length: segmentLength + 0.2, chamferRadius: 0.0)
            let apronMat = makeMat(color: biome.edgeColor.withAlphaComponent(0.96), roughness: 0.92)
            apronGeo.materials = [apronMat]
            let apron = SCNNode(geometry: apronGeo)
            apron.position = SCNVector3(side * Float(trackWidth * 0.5 + 14.0), -0.60, 0)
            segment.addChildNode(apron)
        }

        // Theme-specific roadside props
        populateScenery(on: segment, biome: biome, seed: segmentIndex)

        return segment
    }

    private static func populateScenery(on segment: SCNNode, biome: BiomeTheme, seed: Int) {
        let zOffsets: [Float] = [-7.5, 0.5, 8.2]
        for (idx, z) in zOffsets.enumerated() {
            for side: Float in [-1, 1] {
                let x = side * (Float(trackWidth * 0.5) + 2.6 + Float((seed + idx) % 3) * 1.4)
                let prop: SCNNode
                switch biome {
                case .jungle:
                    prop = idx % 2 == 0 ? makePalmTree(biome: biome) : makeJungleBush(biome: biome)
                case .mountain:
                    prop = idx % 2 == 0 ? makeSnowPine(biome: biome) : makeMountainRock(biome: biome)
                case .wild:
                    prop = idx % 2 == 0 ? makeCanyonButte(biome: biome, tall: (seed + idx) % 2 == 0) : makeSavannaTree(biome: biome)
                }
                prop.position = SCNVector3(x, 0, z)
                prop.eulerAngles = SCNVector3(0, Float((seed * 7 + idx * 3) % 6), 0)
                segment.addChildNode(prop)
            }
        }

        // Distant dramatic silhouettes
        if seed % 2 == 0 {
            for side: Float in [-1, 1] {
                let farX = side * 19.5
                switch biome {
                case .jungle:
                    let ridge = makeGiantVinePillar(biome: biome)
                    ridge.position = SCNVector3(farX, 0, 0)
                    segment.addChildNode(ridge)
                case .mountain:
                    let peakGeo = SCNCone(topRadius: 0.4, bottomRadius: 7.2, height: 18.0)
                    peakGeo.materials = [makeMat(color: UIColor(red: 0.56, green: 0.72, blue: 0.88, alpha: 1.0), roughness: 0.88)]
                    let peak = SCNNode(geometry: peakGeo)
                    peak.position = SCNVector3(farX, 8.5, 0)
                    let capGeo = SCNCone(topRadius: 0.2, bottomRadius: 2.8, height: 6.2)
                    capGeo.materials = [makeMat(color: .white, roughness: 0.65)]
                    let cap = SCNNode(geometry: capGeo)
                    cap.position = SCNVector3(0, 6.0, 0)
                    peak.addChildNode(cap)
                    segment.addChildNode(peak)
                case .wild:
                    let mesaGeo = SCNCylinder(radius: 5.8, height: 13.5)
                    mesaGeo.materials = [makeMat(color: UIColor(red: 0.72, green: 0.30, blue: 0.16, alpha: 1.0), roughness: 0.90)]
                    let mesa = SCNNode(geometry: mesaGeo)
                    mesa.position = SCNVector3(farX, 6.2, 0)
                    segment.addChildNode(mesa)
                }
            }
        }
    }

    private static func makePalmTree(biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let trunkGeo = SCNCylinder(radius: 0.34, height: 5.6)
        trunkGeo.materials = [makeMat(color: UIColor(red: 0.48, green: 0.30, blue: 0.14, alpha: 1.0), roughness: 0.9)]
        let trunk = SCNNode(geometry: trunkGeo)
        trunk.position = SCNVector3(0, 2.8, 0)
        trunk.eulerAngles = SCNVector3(0.06, 0, 0.08)
        node.addChildNode(trunk)

        let leafMat = makeMat(color: biome.foliageColor, roughness: 0.65)
        for i in 0..<5 {
            let angle = Float(i) * (Float.pi * 2.0 / 5.0)
            let frondGeo = SCNBox(width: 0.72, height: 0.14, length: 2.8, chamferRadius: 0.06)
            frondGeo.materials = [leafMat]
            let frond = SCNNode(geometry: frondGeo)
            frond.position = SCNVector3(sin(angle) * 1.15, 5.4, cos(angle) * 1.15)
            frond.eulerAngles = SCNVector3(-0.34, angle, 0)
            node.addChildNode(frond)
        }
        return node
    }

    private static func makeJungleBush(biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let leafMat = makeMat(color: biome.foliageColor, roughness: 0.72)
        for (x, y, z, r) in [(Float(0), Float(0.75), Float(0), CGFloat(0.95)), (0.65, 0.55, 0.25, 0.65), (-0.65, 0.55, -0.2, 0.70)] {
            let bushGeo = SCNSphere(radius: r)
            bushGeo.materials = [leafMat]
            let bush = SCNNode(geometry: bushGeo)
            bush.position = SCNVector3(x, y, z)
            node.addChildNode(bush)
        }
        return node
    }

    private static func makeGiantVinePillar(biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let colGeo = SCNCylinder(radius: 1.8, height: 14.0)
        colGeo.materials = [makeMat(color: UIColor(red: 0.30, green: 0.44, blue: 0.32, alpha: 1.0), roughness: 0.9)]
        let col = SCNNode(geometry: colGeo)
        col.position = SCNVector3(0, 7.0, 0)
        node.addChildNode(col)

        let crownGeo = SCNSphere(radius: 3.4)
        crownGeo.materials = [makeMat(color: biome.foliageColor, roughness: 0.75)]
        let crown = SCNNode(geometry: crownGeo)
        crown.position = SCNVector3(0, 14.0, 0)
        node.addChildNode(crown)
        return node
    }

    private static func makeSnowPine(biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let trunkGeo = SCNCylinder(radius: 0.28, height: 1.8)
        trunkGeo.materials = [makeMat(color: UIColor(red: 0.36, green: 0.24, blue: 0.16, alpha: 1.0), roughness: 0.9)]
        let trunk = SCNNode(geometry: trunkGeo)
        trunk.position = SCNVector3(0, 0.9, 0)
        node.addChildNode(trunk)

        let pineMat = makeMat(color: biome.foliageColor, roughness: 0.75)
        let snowMat = makeMat(color: .white, roughness: 0.55)
        for i in 0..<3 {
            let bottomR = CGFloat(2.0 - Double(i) * 0.42)
            let coneGeo = SCNCone(topRadius: 0.1, bottomRadius: bottomR, height: 2.6)
            coneGeo.materials = [pineMat]
            let cone = SCNNode(geometry: coneGeo)
            cone.position = SCNVector3(0, Float(2.2 + Double(i) * 1.65), 0)
            node.addChildNode(cone)

            let snowGeo = SCNCone(topRadius: 0.08, bottomRadius: bottomR * 0.62, height: 0.95)
            snowGeo.materials = [snowMat]
            let snow = SCNNode(geometry: snowGeo)
            snow.position = SCNVector3(0, Float(3.05 + Double(i) * 1.65), 0)
            node.addChildNode(snow)
        }
        return node
    }

    private static func makeMountainRock(biome: BiomeTheme) -> SCNNode {
        let rockGeo = SCNBox(width: 2.2, height: 1.6, length: 1.9, chamferRadius: 0.45)
        rockGeo.materials = [makeMat(color: biome.edgeColor, roughness: 0.85)]
        let rock = SCNNode(geometry: rockGeo)
        rock.position = SCNVector3(0, 0.75, 0)
        return rock
    }

    private static func makeCanyonButte(biome: BiomeTheme, tall: Bool) -> SCNNode {
        let h: CGFloat = tall ? 6.2 : 3.2
        let butteGeo = SCNBox(width: 2.8, height: h, length: 2.6, chamferRadius: 0.4)
        butteGeo.materials = [makeMat(color: biome.obstaclePrimaryColor, roughness: 0.88)]
        let butte = SCNNode(geometry: butteGeo)
        butte.position = SCNVector3(0, Float(h * 0.5), 0)
        return butte
    }

    private static func makeSavannaTree(biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let trunkGeo = SCNCylinder(radius: 0.28, height: 4.0)
        trunkGeo.materials = [makeMat(color: UIColor(red: 0.42, green: 0.26, blue: 0.14, alpha: 1.0), roughness: 0.9)]
        let trunk = SCNNode(geometry: trunkGeo)
        trunk.position = SCNVector3(0, 2.0, 0)
        node.addChildNode(trunk)

        let canopyGeo = SCNCylinder(radius: 2.4, height: 0.75)
        canopyGeo.materials = [makeMat(color: biome.foliageColor, roughness: 0.78)]
        let canopy = SCNNode(geometry: canopyGeo)
        canopy.position = SCNVector3(0, 4.1, 0)
        node.addChildNode(canopy)
        return node
    }

    // MARK: - Pedestal for Title / Character Select

    static func buildShowcasePedestal(biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let baseGeo = SCNCylinder(radius: 2.4, height: 0.6)
        baseGeo.materials = [makeMat(color: biome.edgeColor, roughness: 0.72)]
        let base = SCNNode(geometry: baseGeo)
        base.position = SCNVector3(0, -0.3, 0)
        node.addChildNode(base)

        let topGeo = SCNCylinder(radius: 2.15, height: 0.18)
        topGeo.materials = [makeMat(color: biome.groundColor, roughness: 0.65)]
        let top = SCNNode(geometry: topGeo)
        top.position = SCNVector3(0, 0.05, 0)
        node.addChildNode(top)

        let ringGeo = SCNTorus(ringRadius: 2.18, pipeRadius: 0.08)
        let ringMat = makeMat(color: biome.obstacleAccentColor, roughness: 0.30, metalness: 0.2)
        ringMat.emission.contents = biome.obstacleAccentColor.withAlphaComponent(0.35)
        ringGeo.materials = [ringMat]
        let ring = SCNNode(geometry: ringGeo)
        ring.position = SCNVector3(0, 0.10, 0)
        node.addChildNode(ring)

        // Small biome props around rim
        for i in 0..<3 {
            let angle = Float(i) * (Float.pi * 2.0 / 3.0) + 0.5
            let prop: SCNNode
            switch biome {
            case .jungle: prop = makeJungleBush(biome: biome)
            case .mountain: prop = makeMountainRock(biome: biome)
            case .wild: prop = makeCanyonButte(biome: biome, tall: false)
            }
            prop.scale = SCNVector3(0.42, 0.42, 0.42)
            prop.position = SCNVector3(sin(angle) * 1.65, 0.12, cos(angle) * 1.65)
            node.addChildNode(prop)
        }
        return node
    }

    // MARK: - Obstacles

    static func buildObstacle(kind: ObstacleKind, biome: BiomeTheme) -> SCNNode {
        let node = SCNNode()
        let mainMat = makeMat(color: biome.obstaclePrimaryColor, roughness: 0.65)
        let accentMat = makeMat(color: biome.obstacleAccentColor, roughness: 0.35, metalness: 0.18)

        switch kind {
        case .lowBarrier:
            // Jump-over barrier (log / ice crystal row / thorny bramble)
            switch biome {
            case .jungle:
                let logGeo = SCNCylinder(radius: 0.48, height: 2.25)
                logGeo.materials = [mainMat]
                let log = SCNNode(geometry: logGeo)
                log.position = SCNVector3(0, 0.50, 0)
                log.eulerAngles = SCNVector3(0, 0, Float.pi / 2.0)
                log.castsShadow = true
                node.addChildNode(log)
                for x: Float in [-0.75, 0, 0.75] {
                    let spikeGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.16, height: 0.45)
                    spikeGeo.materials = [accentMat]
                    let spike = SCNNode(geometry: spikeGeo)
                    spike.position = SCNVector3(x, 1.02, 0)
                    node.addChildNode(spike)
                }
            case .mountain:
                for x: Float in [-0.78, -0.26, 0.26, 0.78] {
                    let h: CGFloat = abs(x) < 0.4 ? 1.15 : 0.92
                    let shardGeo = SCNCone(topRadius: 0.03, bottomRadius: 0.32, height: h)
                    shardGeo.materials = [mainMat]
                    let shard = SCNNode(geometry: shardGeo)
                    shard.position = SCNVector3(x, Float(h * 0.5), 0)
                    shard.castsShadow = true
                    node.addChildNode(shard)
                }
            case .wild:
                let wallGeo = SCNBox(width: 2.25, height: 0.95, length: 0.85, chamferRadius: 0.16)
                wallGeo.materials = [mainMat]
                let wall = SCNNode(geometry: wallGeo)
                wall.position = SCNVector3(0, 0.48, 0)
                wall.castsShadow = true
                node.addChildNode(wall)
                let bandGeo = SCNBox(width: 2.30, height: 0.16, length: 0.90, chamferRadius: 0.04)
                bandGeo.materials = [accentMat]
                let band = SCNNode(geometry: bandGeo)
                band.position = SCNVector3(0, 0.85, 0)
                node.addChildNode(band)
            }

        case .highGate:
            // Slide-under overhead gate (gap underneath fits rolling/sliding character!)
            for side: Float in [-1, 1] {
                let postGeo = SCNBox(width: 0.34, height: 3.1, length: 0.38, chamferRadius: 0.06)
                postGeo.materials = [mainMat]
                let post = SCNNode(geometry: postGeo)
                post.position = SCNVector3(side * 1.12, 1.55, 0)
                post.castsShadow = true
                node.addChildNode(post)
            }
            let beamGeo = SCNBox(width: 2.58, height: 1.52, length: 0.55, chamferRadius: 0.12)
            beamGeo.materials = [accentMat]
            let beam = SCNNode(geometry: beamGeo)
            beam.position = SCNVector3(0, 2.26, 0)
            beam.castsShadow = true
            node.addChildNode(beam)

            // Chevron warning stripes along bottom edge
            let stripeMat = makeMat(color: .white, roughness: 0.4)
            for x: Float in [-0.75, 0, 0.75] {
                let dotGeo = SCNBox(width: 0.38, height: 0.24, length: 0.60, chamferRadius: 0.04)
                dotGeo.materials = [stripeMat]
                let dot = SCNNode(geometry: dotGeo)
                dot.position = SCNVector3(x, 1.66, 0)
                node.addChildNode(dot)
            }

        case .tallPillar:
            // Switch lanes around tall totem / snowdrift / canyon spire
            let pillarGeo = SCNBox(width: 1.95, height: 3.4, length: 1.45, chamferRadius: 0.28)
            pillarGeo.materials = [mainMat]
            let pillar = SCNNode(geometry: pillarGeo)
            pillar.position = SCNVector3(0, 1.70, 0)
            pillar.castsShadow = true
            node.addChildNode(pillar)

            let capGeo = SCNBox(width: 2.15, height: 0.48, length: 1.62, chamferRadius: 0.14)
            capGeo.materials = [accentMat]
            let cap = SCNNode(geometry: capGeo)
            cap.position = SCNVector3(0, 3.30, 0)
            node.addChildNode(cap)

            let eyeGeo = SCNSphere(radius: 0.32)
            let glowMat = makeMat(color: biome.obstacleAccentColor, roughness: 0.25)
            glowMat.emission.contents = biome.obstacleAccentColor.withAlphaComponent(0.6)
            eyeGeo.materials = [glowMat]
            let emblem = SCNNode(geometry: eyeGeo)
            emblem.position = SCNVector3(0, 2.15, 0.68)
            node.addChildNode(emblem)

        case .rollingHazard:
            // Spinning log / boulder rolling straight toward player
            let sphereGeo = SCNSphere(radius: 0.96)
            sphereGeo.materials = [mainMat]
            let rock = SCNNode(geometry: sphereGeo)
            rock.name = "spinTarget"
            rock.position = SCNVector3(0, 0.96, 0)
            rock.castsShadow = true

            let bandGeo = SCNTorus(ringRadius: 0.94, pipeRadius: 0.10)
            bandGeo.materials = [accentMat]
            let band = SCNNode(geometry: bandGeo)
            band.eulerAngles = SCNVector3(Float.pi / 2.0, 0, 0)
            rock.addChildNode(band)
            node.addChildNode(rock)

        case .groundHazard:
            // Dangerous ground pit (mud/thorns/ice crack/lava fissure)
            let hazardColor: UIColor
            switch biome {
            case .jungle: hazardColor = UIColor(red: 0.24, green: 0.14, blue: 0.08, alpha: 1.0)
            case .mountain: hazardColor = UIColor(red: 0.10, green: 0.38, blue: 0.72, alpha: 1.0)
            case .wild: hazardColor = UIColor(red: 0.98, green: 0.28, blue: 0.06, alpha: 1.0)
            }
            let pitMat = makeMat(color: hazardColor, roughness: 0.22)
            if biome == .wild {
                pitMat.emission.contents = UIColor(red: 1.0, green: 0.34, blue: 0.04, alpha: 0.75)
            }
            let pitGeo = SCNBox(width: 2.25, height: 0.10, length: 3.1, chamferRadius: 0.18)
            pitGeo.materials = [pitMat]
            let pit = SCNNode(geometry: pitGeo)
            pit.position = SCNVector3(0, 0.04, 0)
            node.addChildNode(pit)

            let rimGeo = SCNBox(width: 2.40, height: 0.08, length: 3.25, chamferRadius: 0.18)
            rimGeo.materials = [accentMat]
            let rim = SCNNode(geometry: rimGeo)
            rim.position = SCNVector3(0, 0.01, 0)
            node.addChildNode(rim)
        }

        return node
    }

    // MARK: - Collectibles

    static func buildCollectible(kind: CollectibleKind) -> SCNNode {
        let node = SCNNode()

        switch kind {
        case .acorn:
            // Iconic spinning golden acorn / ring collectible
            let bodyGeo = SCNSphere(radius: 0.36)
            let goldMat = makeMat(color: UIColor(red: 1.0, green: 0.80, blue: 0.14, alpha: 1.0), roughness: 0.22, metalness: 0.75)
            goldMat.emission.contents = UIColor(red: 0.85, green: 0.52, blue: 0.04, alpha: 0.35)
            bodyGeo.materials = [goldMat]
            let body = SCNNode(geometry: bodyGeo)
            body.scale = SCNVector3(1.0, 1.15, 1.0)
            node.addChildNode(body)

            let capGeo = SCNCylinder(radius: 0.34, height: 0.20)
            capGeo.materials = [makeMat(color: UIColor(red: 0.52, green: 0.28, blue: 0.12, alpha: 1.0), roughness: 0.65)]
            let cap = SCNNode(geometry: capGeo)
            cap.position = SCNVector3(0, 0.30, 0)
            node.addChildNode(cap)

        case .speedRing:
            // Classic Sonic-inspired glowing boost ring
            let ringGeo = SCNTorus(ringRadius: 0.72, pipeRadius: 0.11)
            let ringMat = makeMat(color: UIColor(red: 1.0, green: 0.88, blue: 0.20, alpha: 1.0), roughness: 0.15, metalness: 0.85)
            ringMat.emission.contents = UIColor(red: 1.0, green: 0.74, blue: 0.08, alpha: 0.65)
            ringGeo.materials = [ringMat]
            let ring = SCNNode(geometry: ringGeo)
            ring.position = SCNVector3(0, 0.15, 0)
            node.addChildNode(ring)

        case .heartBerry:
            let berryGeo = SCNSphere(radius: 0.42)
            let redMat = makeMat(color: UIColor(red: 0.98, green: 0.20, blue: 0.38, alpha: 1.0), roughness: 0.22)
            redMat.emission.contents = UIColor(red: 0.95, green: 0.12, blue: 0.30, alpha: 0.45)
            berryGeo.materials = [redMat]
            let berry = SCNNode(geometry: berryGeo)
            node.addChildNode(berry)

            let leafGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.18, height: 0.32)
            leafGeo.materials = [makeMat(color: UIColor(red: 0.20, green: 0.88, blue: 0.38, alpha: 1.0), roughness: 0.45)]
            let leaf = SCNNode(geometry: leafGeo)
            leaf.position = SCNVector3(0, 0.44, 0)
            leaf.eulerAngles = SCNVector3(0.3, 0, 0.4)
            node.addChildNode(leaf)

        case .shieldBubble:
            let orbGeo = SCNSphere(radius: 0.46)
            let orbMat = makeMat(color: UIColor(red: 0.24, green: 0.88, blue: 1.0, alpha: 0.82), roughness: 0.12, metalness: 0.3)
            orbMat.emission.contents = UIColor(red: 0.16, green: 0.78, blue: 1.0, alpha: 0.55)
            orbGeo.materials = [orbMat]
            let orb = SCNNode(geometry: orbGeo)
            node.addChildNode(orb)

            let haloGeo = SCNTorus(ringRadius: 0.62, pipeRadius: 0.05)
            let haloMat = makeMat(color: .white, roughness: 0.1)
            haloMat.emission.contents = UIColor.cyan.withAlphaComponent(0.6)
            haloGeo.materials = [haloMat]
            let halo = SCNNode(geometry: haloGeo)
            halo.eulerAngles = SCNVector3(Float.pi / 4.0, 0, Float.pi / 4.0)
            node.addChildNode(halo)
        }

        // Gentle hover & spin animation
        let spin = SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2.0, z: 0, duration: kind == .speedRing ? 1.5 : 2.1))
        node.runAction(spin)

        return node
    }

    // MARK: - Boss Chase & Dynamic Weather

    static func bossName(for biome: BiomeTheme) -> String {
        switch biome {
        case .jungle: return "Tiki Drone"
        case .mountain: return "Frost Titan"
        case .wild: return "Canyon Mech"
        }
    }

    static func buildBoss(biome: BiomeTheme) -> SCNNode {
        let boss = SCNNode()
        boss.name = "activeBoss"

        let hullColor: UIColor
        let glowColor: UIColor
        switch biome {
        case .jungle:
            hullColor = UIColor(red: 0.24, green: 0.20, blue: 0.16, alpha: 1.0)
            glowColor = UIColor(red: 0.98, green: 0.36, blue: 0.12, alpha: 1.0)
        case .mountain:
            hullColor = UIColor(red: 0.26, green: 0.38, blue: 0.56, alpha: 1.0)
            glowColor = UIColor(red: 0.30, green: 0.92, blue: 1.0, alpha: 1.0)
        case .wild:
            hullColor = UIColor(red: 0.42, green: 0.18, blue: 0.12, alpha: 1.0)
            glowColor = UIColor(red: 1.0, green: 0.72, blue: 0.14, alpha: 1.0)
        }

        let hullMat = makeMat(color: hullColor, roughness: 0.35, metalness: 0.55)
        let accentMat = makeMat(color: glowColor, roughness: 0.22, metalness: 0.25)
        accentMat.emission.contents = glowColor.withAlphaComponent(0.75)

        // Hovering saucer/mech body
        let bodyGeo = SCNSphere(radius: 1.65)
        bodyGeo.materials = [hullMat]
        let body = SCNNode(geometry: bodyGeo)
        body.scale = SCNVector3(1.18, 0.86, 1.05)
        body.castsShadow = true
        boss.addChildNode(body)

        // Equatorial energy ring
        let ringGeo = SCNTorus(ringRadius: 1.95, pipeRadius: 0.16)
        ringGeo.materials = [accentMat]
        let ring = SCNNode(geometry: ringGeo)
        boss.addChildNode(ring)
        ring.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2.0, z: 0, duration: 2.2)))

        // Angry glowing visor eyes facing the runner (+Z)
        for side: Float in [-0.58, 0.58] {
            let eyeGeo = SCNBox(width: 0.58, height: 0.28, length: 0.28, chamferRadius: 0.08)
            eyeGeo.materials = [accentMat]
            let eye = SCNNode(geometry: eyeGeo)
            eye.position = SCNVector3(side, 0.22, 1.56)
            eye.eulerAngles = SCNVector3(0, 0, side < 0 ? -0.22 : 0.22)
            boss.addChildNode(eye)
        }

        // Side thruster pods
        for side: Float in [-1, 1] {
            let podGeo = SCNCylinder(radius: 0.44, height: 1.35)
            podGeo.materials = [hullMat]
            let pod = SCNNode(geometry: podGeo)
            pod.position = SCNVector3(side * 2.05, -0.20, 0.15)
            pod.eulerAngles = SCNVector3(Float.pi * 0.5, 0, 0)
            boss.addChildNode(pod)

            let flameGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.34, height: 0.9)
            flameGeo.materials = [accentMat]
            let flame = SCNNode(geometry: flameGeo)
            flame.position = SCNVector3(side * 2.05, -0.20, -0.95)
            flame.eulerAngles = SCNVector3(-Float.pi * 0.5, 0, 0)
            boss.addChildNode(flame)
        }

        return boss
    }

    static func makeWeatherSystem(biome: BiomeTheme) -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.emitterShape = SCNBox(width: 30.0, height: 2.0, length: 48.0, chamferRadius: 0.0)
        ps.birthLocation = .volume
        ps.loops = true
        ps.isLocal = false

        switch biome {
        case .jungle:
            // Crisp diagonal jungle rain streaks
            ps.particleImage = makeStreakImage(width: 4, height: 22)
            ps.birthRate = 110
            ps.particleLifeSpan = 1.6
            ps.particleSize = 0.26
            ps.particleColor = UIColor(red: 0.78, green: 0.96, blue: 0.90, alpha: 0.52)
            ps.particleVelocity = 22.0
            ps.emittingDirection = SCNVector3(0.08, -1.0, 0.15)
            ps.spreadingAngle = 8
        case .mountain:
            // Soft drifting alpine snowflakes
            ps.particleImage = makeDotImage(diameter: 18)
            ps.birthRate = 95
            ps.particleLifeSpan = 4.2
            ps.particleSize = 0.24
            ps.particleColor = UIColor(white: 1.0, alpha: 0.85)
            ps.particleVelocity = 5.5
            ps.emittingDirection = SCNVector3(-0.18, -1.0, 0.12)
            ps.spreadingAngle = 26
        case .wild:
            // Warm blowing desert sand & dust motes
            ps.particleImage = makeDotImage(diameter: 16)
            ps.birthRate = 75
            ps.particleLifeSpan = 2.8
            ps.particleSize = 0.28
            ps.particleColor = UIColor(red: 1.0, green: 0.80, blue: 0.48, alpha: 0.45)
            ps.particleVelocity = 14.0
            ps.emittingDirection = SCNVector3(1.0, -0.18, 0.35)
            ps.spreadingAngle = 18
        }

        return ps
    }

    private static func makeDotImage(diameter: Int) -> UIImage {
        let size = CGSize(width: diameter, height: diameter)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: size)
            ctx.cgContext.setFillColor(UIColor.white.cgColor)
            ctx.cgContext.fillEllipse(in: rect)
        }
    }

    private static func makeStreakImage(width: Int, height: Int) -> UIImage {
        let size = CGSize(width: width, height: height)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: size)
            ctx.cgContext.setFillColor(UIColor.white.cgColor)
            ctx.cgContext.fill(rect)
        }
    }

    private static func makeMat(color: UIColor, roughness: Float = 0.65, metalness: Float = 0.0) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.roughness.contents = NSNumber(value: roughness)
        mat.metalness.contents = NSNumber(value: metalness)
        mat.lightingModel = .physicallyBased
        return mat
    }
}
