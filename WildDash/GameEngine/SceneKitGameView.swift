import SwiftUI
import SceneKit
import UIKit

struct SceneKitGameView: UIViewRepresentable {
    let controller: GameSceneController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = controller.scene
        view.delegate = controller
        view.isPlaying = true
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling4X
        view.backgroundColor = .black
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false

        let leftSwipe = UISwipeGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleSwipe(_:)))
        leftSwipe.direction = .left
        view.addGestureRecognizer(leftSwipe)

        let rightSwipe = UISwipeGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleSwipe(_:)))
        rightSwipe.direction = .right
        view.addGestureRecognizer(rightSwipe)

        let upSwipe = UISwipeGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleSwipe(_:)))
        upSwipe.direction = .up
        view.addGestureRecognizer(upSwipe)

        let downSwipe = UISwipeGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleSwipe(_:)))
        downSwipe.direction = .down
        view.addGestureRecognizer(downSwipe)

        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        view.addGestureRecognizer(doubleTap)

        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if uiView.scene !== controller.scene {
            uiView.scene = controller.scene
        }
    }

    final class Coordinator: NSObject {
        let controller: GameSceneController

        init(controller: GameSceneController) {
            self.controller = controller
        }

        @objc func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
            switch gesture.direction {
            case .left: controller.enqueueInput(.left)
            case .right: controller.enqueueInput(.right)
            case .up: controller.enqueueInput(.jump)
            case .down: controller.enqueueInput(.slide)
            default: break
            }
        }

        @objc func handleDoubleTap() {
            controller.enqueueInput(.ability)
        }
    }
}

/// Live rotating 3D character showcase used on Title and Character Select screens.
struct CharacterShowcase3DView: UIViewRepresentable {
    let character: AnimalCharacter
    let biome: BiomeTheme

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let scene = SCNScene()
        view.scene = scene
        view.isPlaying = true
        view.antialiasingMode = .multisampling4X
        view.backgroundColor = .clear
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false

        let camera = SCNCamera()
        camera.fieldOfView = 42
        let camNode = SCNNode()
        camNode.camera = camera
        camNode.position = SCNVector3(0, 2.25, 6.4)
        camNode.eulerAngles = SCNVector3(-0.18, 0, 0)
        scene.rootNode.addChildNode(camNode)

        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.intensity = 1350
        keyLight.color = UIColor(red: 1.0, green: 0.96, blue: 0.88, alpha: 1.0)
        let keyNode = SCNNode()
        keyNode.light = keyLight
        keyNode.position = SCNVector3(6, 10, 9)
        keyNode.eulerAngles = SCNVector3(-0.75, 0.45, 0)
        scene.rootNode.addChildNode(keyNode)

        let rimLight = SCNLight()
        rimLight.type = .omni
        rimLight.intensity = 750
        rimLight.color = UIColor(red: 0.72, green: 0.90, blue: 1.0, alpha: 1.0)
        let rimNode = SCNNode()
        rimNode.light = rimLight
        rimNode.position = SCNVector3(-5, 4, -4)
        scene.rootNode.addChildNode(rimNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 550
        let ambNode = SCNNode()
        ambNode.light = ambient
        scene.rootNode.addChildNode(ambNode)

        let stage = SCNNode()
        stage.name = "showcaseStage"
        scene.rootNode.addChildNode(stage)

        // Smooth gentle rotation
        let spin = SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2.0, z: 0, duration: 9.5))
        stage.runAction(spin)

        context.coordinator.stageNode = stage
        context.coordinator.refresh(character: character, biome: biome)

        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if context.coordinator.currentCharacterID != character.id || context.coordinator.currentBiome != biome {
            context.coordinator.refresh(character: character, biome: biome)
        }
    }

    final class Coordinator {
        weak var stageNode: SCNNode?
        var currentCharacterID: String = ""
        var currentBiome: BiomeTheme = .jungle

        func refresh(character: AnimalCharacter, biome: BiomeTheme) {
            guard let stage = stageNode else { return }
            currentCharacterID = character.id
            currentBiome = biome

            stage.childNodes.forEach { $0.removeFromParentNode() }

            let pedestal = BiomeEnvironmentBuilder.buildShowcasePedestal(biome: biome)
            stage.addChildNode(pedestal)

            let rig = CharacterNodeBuilder.build(character: character)
            // Face character slightly toward the viewer on launch (character mesh faces -Z)
            rig.root.position = SCNVector3(0, 0.14, 0)
            rig.root.eulerAngles = SCNVector3(0, Float.pi, 0)
            stage.addChildNode(rig.root)

            // Playful idle bounce & wave animation
            let bounceUp = SCNAction.moveBy(x: 0, y: 0.16, z: 0, duration: 0.45)
            bounceUp.timingMode = .easeInEaseOut
            let bounceDown = SCNAction.moveBy(x: 0, y: -0.16, z: 0, duration: 0.45)
            bounceDown.timingMode = .easeInEaseOut
            rig.bodyPivot.runAction(SCNAction.repeatForever(SCNAction.sequence([bounceUp, bounceDown])))

            let armWave = SCNAction.sequence([
                SCNAction.rotateBy(x: 0.25, y: 0, z: 0.18, duration: 0.45),
                SCNAction.rotateBy(x: -0.25, y: 0, z: -0.18, duration: 0.45)
            ])
            rig.rightArm.runAction(SCNAction.repeatForever(armWave))
            rig.leftArm.eulerAngles = SCNVector3(-0.22, 0, -0.15)
        }
    }
}
