import SceneKit
import UIKit

final class CharacterRig {
    let root: SCNNode
    let bodyPivot: SCNNode
    let head: SCNNode
    let leftArm: SCNNode
    let rightArm: SCNNode
    let leftLeg: SCNNode
    let rightLeg: SCNNode
    let tail: SCNNode?
    let shieldSphere: SCNNode
    let spinBall: SCNNode
    let magnetRing: SCNNode

    init(
        root: SCNNode,
        bodyPivot: SCNNode,
        head: SCNNode,
        leftArm: SCNNode,
        rightArm: SCNNode,
        leftLeg: SCNNode,
        rightLeg: SCNNode,
        tail: SCNNode?,
        shieldSphere: SCNNode,
        spinBall: SCNNode,
        magnetRing: SCNNode
    ) {
        self.root = root
        self.bodyPivot = bodyPivot
        self.head = head
        self.leftArm = leftArm
        self.rightArm = rightArm
        self.leftLeg = leftLeg
        self.rightLeg = rightLeg
        self.tail = tail
        self.shieldSphere = shieldSphere
        self.spinBall = spinBall
        self.magnetRing = magnetRing
    }
}

enum CharacterNodeBuilder {
    static func build(character: AnimalCharacter) -> CharacterRig {
        let root = SCNNode()
        root.name = "playerRoot"

        let bodyPivot = SCNNode()
        bodyPivot.name = "bodyPivot"
        root.addChildNode(bodyPivot)

        let primaryMat = makeToonMaterial(color: character.primaryUIColor, roughness: 0.42)
        let secondaryMat = makeToonMaterial(color: character.secondaryUIColor, roughness: 0.55)
        let accentMat = makeToonMaterial(color: character.accentUIColor, roughness: 0.30, metalness: 0.25)
        let shoeMat = makeToonMaterial(color: character.shoeUIColor, roughness: 0.32)
        let whiteMat = makeToonMaterial(color: .white, roughness: 0.35)
        let darkMat = makeToonMaterial(color: UIColor(white: 0.08, alpha: 1.0), roughness: 0.18)

        // Torso (slightly stout cartoon proportions)
        let torsoWidth: CGFloat = character.species == .bear ? 0.86 : 0.66
        let torsoGeo = SCNCapsule(capRadius: torsoWidth * 0.5, height: 1.05)
        torsoGeo.materials = [primaryMat]
        let torso = SCNNode(geometry: torsoGeo)
        torso.position = SCNVector3(0, 1.02, 0)
        torso.castsShadow = true
        bodyPivot.addChildNode(torso)

        // Belly patch (faces -Z)
        let bellyGeo = SCNSphere(radius: torsoWidth * 0.40)
        bellyGeo.materials = [secondaryMat]
        let belly = SCNNode(geometry: bellyGeo)
        belly.scale = SCNVector3(0.95, 1.12, 0.55)
        belly.position = SCNVector3(0, 1.00, -Float(torsoWidth * 0.28))
        bodyPivot.addChildNode(belly)

        // Scarf / Collar accent
        let collarGeo = SCNTorus(ringRadius: torsoWidth * 0.42, pipeRadius: 0.075)
        collarGeo.materials = [accentMat]
        let collar = SCNNode(geometry: collarGeo)
        collar.position = SCNVector3(0, 1.38, 0)
        bodyPivot.addChildNode(collar)

        // Head (oversized Sonic-inspired silhouette)
        let head = SCNNode()
        head.position = SCNVector3(0, 1.82, 0)
        bodyPivot.addChildNode(head)

        let headRadius: CGFloat = character.species == .bear ? 0.56 : 0.52
        let headGeo = SCNSphere(radius: headRadius)
        headGeo.materials = [primaryMat]
        let headMesh = SCNNode(geometry: headGeo)
        headMesh.scale = SCNVector3(1.06, 0.98, 1.02)
        headMesh.castsShadow = true
        head.addChildNode(headMesh)

        // Muzzle / Face mask (faces -Z)
        if character.species == .hawk {
            let beakGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.16, height: 0.34)
            beakGeo.materials = [accentMat]
            let beak = SCNNode(geometry: beakGeo)
            beak.position = SCNVector3(0, -0.08, -Float(headRadius + 0.08))
            beak.eulerAngles = SCNVector3(-Float.pi / 2.0, 0, 0)
            head.addChildNode(beak)
        } else {
            let muzzleGeo = SCNSphere(radius: 0.27)
            muzzleGeo.materials = [secondaryMat]
            let muzzle = SCNNode(geometry: muzzleGeo)
            muzzle.scale = SCNVector3(1.18, 0.72, 0.75)
            muzzle.position = SCNVector3(0, -0.14, -Float(headRadius * 0.68))
            head.addChildNode(muzzle)

            let noseGeo = SCNSphere(radius: 0.08)
            noseGeo.materials = [darkMat]
            let nose = SCNNode(geometry: noseGeo)
            nose.position = SCNVector3(0, -0.06, -Float(headRadius * 0.96))
            head.addChildNode(nose)
        }

        // Expressive cartoon eyes (facing -Z)
        addCartoonEyes(to: head, headRadius: headRadius, whiteMat: whiteMat, darkMat: darkMat)

        // Species-specific ears, crests, tails
        var builtTail: SCNNode?
        switch character.species {
        case .fox:
            addFoxFeatures(head: head, bodyPivot: bodyPivot, primaryMat: primaryMat, secondaryMat: secondaryMat, accentMat: accentMat) { builtTail = $0 }
        case .squirrel:
            addSquirrelFeatures(head: head, bodyPivot: bodyPivot, primaryMat: primaryMat, secondaryMat: secondaryMat) { builtTail = $0 }
        case .gecko:
            addGeckoFeatures(head: head, bodyPivot: bodyPivot, primaryMat: primaryMat, accentMat: accentMat) { builtTail = $0 }
        case .bear:
            addBearFeatures(head: head, bodyPivot: bodyPivot, primaryMat: primaryMat, secondaryMat: secondaryMat, accentMat: accentMat) { builtTail = $0 }
        case .hawk:
            addHawkFeatures(head: head, bodyPivot: bodyPivot, primaryMat: primaryMat, secondaryMat: secondaryMat, accentMat: accentMat) { builtTail = $0 }
        }

        // Arms + cartoon gloves (or stylized wings for Hawk)
        let leftArm = makeArm(side: -1, character: character, primaryMat: primaryMat, whiteMat: whiteMat, accentMat: accentMat)
        let rightArm = makeArm(side: 1, character: character, primaryMat: primaryMat, whiteMat: whiteMat, accentMat: accentMat)
        leftArm.position = SCNVector3(-Float(torsoWidth * 0.56), 1.26, 0)
        rightArm.position = SCNVector3(Float(torsoWidth * 0.56), 1.26, 0)
        bodyPivot.addChildNode(leftArm)
        bodyPivot.addChildNode(rightArm)

        // Legs + oversized iconic sneakers
        let leftLeg = makeLeg(primaryMat: primaryMat, shoeMat: shoeMat, whiteMat: whiteMat, accentMat: accentMat)
        let rightLeg = makeLeg(primaryMat: primaryMat, shoeMat: shoeMat, whiteMat: whiteMat, accentMat: accentMat)
        leftLeg.position = SCNVector3(-0.20, 0.62, 0)
        rightLeg.position = SCNVector3(0.20, 0.62, 0)
        bodyPivot.addChildNode(leftLeg)
        bodyPivot.addChildNode(rightLeg)

        // Spin-dash / roll ball VFX (shown during slide or Spin Boost)
        let spinGeo = SCNSphere(radius: 0.78)
        let spinMat = SCNMaterial()
        spinMat.diffuse.contents = character.primaryUIColor.withAlphaComponent(0.92)
        spinMat.emission.contents = character.accentUIColor.withAlphaComponent(0.55)
        spinMat.roughness.contents = NSNumber(value: 0.25)
        spinGeo.materials = [spinMat]
        let spinBall = SCNNode(geometry: spinGeo)
        spinBall.position = SCNVector3(0, 0.85, 0)
        spinBall.isHidden = true

        // Energy streaks orbiting the spin ball
        let streakGeo = SCNTorus(ringRadius: 0.86, pipeRadius: 0.06)
        let streakMat = SCNMaterial()
        streakMat.diffuse.contents = character.accentUIColor
        streakMat.emission.contents = character.accentUIColor
        streakGeo.materials = [streakMat]
        let streak = SCNNode(geometry: streakGeo)
        streak.eulerAngles = SCNVector3(Float.pi / 3.0, 0, Float.pi / 5.0)
        spinBall.addChildNode(streak)
        root.addChildNode(spinBall)

        // Shield bubble VFX
        let shieldGeo = SCNSphere(radius: 1.38)
        let shieldMat = SCNMaterial()
        shieldMat.diffuse.contents = UIColor(red: 0.28, green: 0.90, blue: 1.0, alpha: 0.28)
        shieldMat.emission.contents = UIColor(red: 0.20, green: 0.85, blue: 1.0, alpha: 0.55)
        shieldMat.isDoubleSided = true
        shieldMat.writesToDepthBuffer = false
        shieldGeo.materials = [shieldMat]
        let shieldSphere = SCNNode(geometry: shieldGeo)
        shieldSphere.position = SCNVector3(0, 1.15, 0)
        shieldSphere.isHidden = true
        root.addChildNode(shieldSphere)

        // Magnet ring VFX
        let magGeo = SCNTorus(ringRadius: 1.55, pipeRadius: 0.055)
        let magMat = SCNMaterial()
        magMat.diffuse.contents = UIColor(red: 1.0, green: 0.84, blue: 0.16, alpha: 0.85)
        magMat.emission.contents = UIColor(red: 1.0, green: 0.72, blue: 0.08, alpha: 0.85)
        magGeo.materials = [magMat]
        let magnetRing = SCNNode(geometry: magGeo)
        magnetRing.position = SCNVector3(0, 1.05, 0)
        magnetRing.isHidden = true
        root.addChildNode(magnetRing)

        // Ground contact shadow disc (helps player judge jump height cleanly!)
        let shadowGeo = SCNCylinder(radius: 0.62, height: 0.02)
        let shadowMat = SCNMaterial()
        shadowMat.diffuse.contents = UIColor.black.withAlphaComponent(0.28)
        shadowMat.writesToDepthBuffer = false
        shadowGeo.materials = [shadowMat]
        let shadowDisc = SCNNode(geometry: shadowGeo)
        shadowDisc.name = "contactShadow"
        shadowDisc.position = SCNVector3(0, 0.02, 0)
        root.addChildNode(shadowDisc)

        return CharacterRig(
            root: root,
            bodyPivot: bodyPivot,
            head: head,
            leftArm: leftArm,
            rightArm: rightArm,
            leftLeg: leftLeg,
            rightLeg: rightLeg,
            tail: builtTail,
            shieldSphere: shieldSphere,
            spinBall: spinBall,
            magnetRing: magnetRing
        )
    }

    private static func addCartoonEyes(to head: SCNNode, headRadius: CGFloat, whiteMat: SCNMaterial, darkMat: SCNMaterial) {
        let eyeOffsets: [Float] = [-0.18, 0.18]
        for xOffset in eyeOffsets {
            let eyeGeo = SCNSphere(radius: 0.155)
            eyeGeo.materials = [whiteMat]
            let eye = SCNNode(geometry: eyeGeo)
            eye.scale = SCNVector3(0.92, 1.18, 0.55)
            eye.position = SCNVector3(xOffset, 0.10, -Float(headRadius * 0.86))
            head.addChildNode(eye)

            let pupilGeo = SCNSphere(radius: 0.085)
            pupilGeo.materials = [darkMat]
            let pupil = SCNNode(geometry: pupilGeo)
            pupil.scale = SCNVector3(0.85, 1.15, 0.55)
            pupil.position = SCNVector3(xOffset * 0.96, 0.10, -Float(headRadius * 0.96))
            head.addChildNode(pupil)

            let shineGeo = SCNSphere(radius: 0.032)
            shineGeo.materials = [whiteMat]
            let shine = SCNNode(geometry: shineGeo)
            shine.position = SCNVector3(xOffset * 0.96 + 0.03, 0.14, -Float(headRadius * 1.00))
            head.addChildNode(shine)
        }
    }

    private static func addFoxFeatures(
        head: SCNNode,
        bodyPivot: SCNNode,
        primaryMat: SCNMaterial,
        secondaryMat: SCNMaterial,
        accentMat: SCNMaterial,
        setTail: (SCNNode) -> Void
    ) {
        // Swept-back pointed ears
        for side: Float in [-1, 1] {
            let earGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.19, height: 0.44)
            earGeo.materials = [primaryMat]
            let ear = SCNNode(geometry: earGeo)
            ear.position = SCNVector3(side * 0.30, 0.52, -0.02)
            ear.eulerAngles = SCNVector3(0.28, 0, -side * 0.32)
            head.addChildNode(ear)

            let innerGeo = SCNCone(topRadius: 0.01, bottomRadius: 0.11, height: 0.28)
            innerGeo.materials = [secondaryMat]
            let inner = SCNNode(geometry: innerGeo)
            inner.position = SCNVector3(0, -0.04, -0.06)
            ear.addChildNode(inner)
        }

        // Sonic-inspired swept-back speed quills / fur spikes on back of head
        for i in 0..<3 {
            let spikeGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.22, height: 0.62)
            spikeGeo.materials = [primaryMat]
            let spike = SCNNode(geometry: spikeGeo)
            let yOff = Float(0.18 - Double(i) * 0.22)
            spike.position = SCNVector3(0, yOff, 0.48)
            spike.eulerAngles = SCNVector3(Float.pi * 0.56 + Float(i) * 0.16, 0, 0)
            head.addChildNode(spike)
        }

        // Fluffy tail with cream tip
        let tailPivot = SCNNode()
        tailPivot.position = SCNVector3(0, 0.78, 0.32)
        let tailGeo = SCNCapsule(capRadius: 0.20, height: 0.85)
        tailGeo.materials = [primaryMat]
        let tailMesh = SCNNode(geometry: tailGeo)
        tailMesh.position = SCNVector3(0, 0.15, 0.38)
        tailMesh.eulerAngles = SCNVector3(Float.pi * 0.34, 0, 0)
        tailPivot.addChildNode(tailMesh)

        let tipGeo = SCNSphere(radius: 0.19)
        tipGeo.materials = [secondaryMat]
        let tip = SCNNode(geometry: tipGeo)
        tip.position = SCNVector3(0, 0.34, 0.66)
        tailPivot.addChildNode(tip)

        bodyPivot.addChildNode(tailPivot)
        setTail(tailPivot)
    }

    private static func addSquirrelFeatures(
        head: SCNNode,
        bodyPivot: SCNNode,
        primaryMat: SCNMaterial,
        secondaryMat: SCNMaterial,
        setTail: (SCNNode) -> Void
    ) {
        // Rounded tufted ears
        for side: Float in [-1, 1] {
            let earGeo = SCNCapsule(capRadius: 0.13, height: 0.36)
            earGeo.materials = [primaryMat]
            let ear = SCNNode(geometry: earGeo)
            ear.position = SCNVector3(side * 0.32, 0.50, 0)
            ear.eulerAngles = SCNVector3(0, 0, -side * 0.22)
            head.addChildNode(ear)
        }

        // Huge fluffy curled tail
        let tailPivot = SCNNode()
        tailPivot.position = SCNVector3(0, 0.76, 0.30)
        let baseGeo = SCNCapsule(capRadius: 0.28, height: 0.92)
        baseGeo.materials = [primaryMat]
        let base = SCNNode(geometry: baseGeo)
        base.position = SCNVector3(0, 0.38, 0.32)
        base.eulerAngles = SCNVector3(0.32, 0, 0)
        tailPivot.addChildNode(base)

        let curlGeo = SCNSphere(radius: 0.30)
        curlGeo.materials = [secondaryMat]
        let curl = SCNNode(geometry: curlGeo)
        curl.position = SCNVector3(0, 0.76, 0.44)
        tailPivot.addChildNode(curl)

        bodyPivot.addChildNode(tailPivot)
        setTail(tailPivot)
    }

    private static func addGeckoFeatures(
        head: SCNNode,
        bodyPivot: SCNNode,
        primaryMat: SCNMaterial,
        accentMat: SCNMaterial,
        setTail: (SCNNode) -> Void
    ) {
        // Dorsal crest spikes
        for i in 0..<4 {
            let finGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.12, height: 0.28)
            finGeo.materials = [accentMat]
            let fin = SCNNode(geometry: finGeo)
            fin.position = SCNVector3(0, 0.46 - Float(i) * 0.18, 0.12 + Float(i) * 0.16)
            fin.eulerAngles = SCNVector3(0.65 + Float(i) * 0.2, 0, 0)
            head.addChildNode(fin)
        }

        // Swept gecko tail
        let tailPivot = SCNNode()
        tailPivot.position = SCNVector3(0, 0.74, 0.30)
        let tailGeo = SCNCone(topRadius: 0.04, bottomRadius: 0.18, height: 0.95)
        tailGeo.materials = [primaryMat]
        let tailMesh = SCNNode(geometry: tailGeo)
        tailMesh.position = SCNVector3(0, 0.05, 0.45)
        tailMesh.eulerAngles = SCNVector3(Float.pi * 0.45, 0, 0)
        tailPivot.addChildNode(tailMesh)

        bodyPivot.addChildNode(tailPivot)
        setTail(tailPivot)
    }

    private static func addBearFeatures(
        head: SCNNode,
        bodyPivot: SCNNode,
        primaryMat: SCNMaterial,
        secondaryMat: SCNMaterial,
        accentMat: SCNMaterial,
        setTail: (SCNNode) -> Void
    ) {
        // Round bear ears
        for side: Float in [-1, 1] {
            let earGeo = SCNSphere(radius: 0.18)
            earGeo.materials = [primaryMat]
            let ear = SCNNode(geometry: earGeo)
            ear.position = SCNVector3(side * 0.38, 0.46, 0.04)
            head.addChildNode(ear)

            let innerGeo = SCNSphere(radius: 0.10)
            innerGeo.materials = [secondaryMat]
            let inner = SCNNode(geometry: innerGeo)
            inner.position = SCNVector3(0, 0, -0.09)
            ear.addChildNode(inner)
        }

        // Adventure headband
        let bandGeo = SCNTorus(ringRadius: 0.55, pipeRadius: 0.065)
        bandGeo.materials = [accentMat]
        let band = SCNNode(geometry: bandGeo)
        band.position = SCNVector3(0, 0.25, 0)
        head.addChildNode(band)

        // Cute stubby tail
        let tailPivot = SCNNode()
        tailPivot.position = SCNVector3(0, 0.78, 0.38)
        let tailGeo = SCNSphere(radius: 0.17)
        tailGeo.materials = [secondaryMat]
        let tailMesh = SCNNode(geometry: tailGeo)
        tailPivot.addChildNode(tailMesh)

        bodyPivot.addChildNode(tailPivot)
        setTail(tailPivot)
    }

    private static func addHawkFeatures(
        head: SCNNode,
        bodyPivot: SCNNode,
        primaryMat: SCNMaterial,
        secondaryMat: SCNMaterial,
        accentMat: SCNMaterial,
        setTail: (SCNNode) -> Void
    ) {
        // Swept feather crest
        for side: Float in [-0.14, 0, 0.14] {
            let featherGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.12, height: 0.52)
            featherGeo.materials = [side == 0 ? accentMat : primaryMat]
            let feather = SCNNode(geometry: featherGeo)
            feather.position = SCNVector3(side, 0.48, 0.22)
            feather.eulerAngles = SCNVector3(Float.pi * 0.42, 0, -side * 1.4)
            head.addChildNode(feather)
        }

        // Fan tail
        let tailPivot = SCNNode()
        tailPivot.position = SCNVector3(0, 0.80, 0.34)
        for angle: Float in [-0.32, 0, 0.32] {
            let fanGeo = SCNBox(width: 0.18, height: 0.06, length: 0.58, chamferRadius: 0.03)
            fanGeo.materials = [angle == 0 ? accentMat : secondaryMat]
            let fan = SCNNode(geometry: fanGeo)
            fan.position = SCNVector3(sin(angle) * 0.18, 0.06, 0.26)
            fan.eulerAngles = SCNVector3(0.24, angle, 0)
            tailPivot.addChildNode(fan)
        }

        bodyPivot.addChildNode(tailPivot)
        setTail(tailPivot)
    }

    private static func makeArm(
        side: Float,
        character: AnimalCharacter,
        primaryMat: SCNMaterial,
        whiteMat: SCNMaterial,
        accentMat: SCNMaterial
    ) -> SCNNode {
        let armPivot = SCNNode()

        if character.species == .hawk {
            let wingGeo = SCNBox(width: 0.22, height: 0.56, length: 0.42, chamferRadius: 0.10)
            wingGeo.materials = [primaryMat]
            let wing = SCNNode(geometry: wingGeo)
            wing.position = SCNVector3(side * 0.08, -0.22, 0.05)
            wing.eulerAngles = SCNVector3(0.15, 0, side * 0.28)
            armPivot.addChildNode(wing)
            return armPivot
        }

        let limbGeo = SCNCapsule(capRadius: 0.105, height: 0.50)
        limbGeo.materials = [primaryMat]
        let limb = SCNNode(geometry: limbGeo)
        limb.position = SCNVector3(side * 0.06, -0.22, 0)
        armPivot.addChildNode(limb)

        // Glove cuff
        let cuffGeo = SCNTorus(ringRadius: 0.11, pipeRadius: 0.035)
        cuffGeo.materials = [accentMat]
        let cuff = SCNNode(geometry: cuffGeo)
        cuff.position = SCNVector3(side * 0.06, -0.40, 0)
        armPivot.addChildNode(cuff)

        // Cartoon white glove
        let gloveGeo = SCNSphere(radius: 0.145)
        gloveGeo.materials = [whiteMat]
        let glove = SCNNode(geometry: gloveGeo)
        glove.position = SCNVector3(side * 0.06, -0.50, 0)
        armPivot.addChildNode(glove)

        return armPivot
    }

    private static func makeLeg(
        primaryMat: SCNMaterial,
        shoeMat: SCNMaterial,
        whiteMat: SCNMaterial,
        accentMat: SCNMaterial
    ) -> SCNNode {
        let legPivot = SCNNode()

        let limbGeo = SCNCapsule(capRadius: 0.115, height: 0.46)
        limbGeo.materials = [primaryMat]
        let limb = SCNNode(geometry: limbGeo)
        limb.position = SCNVector3(0, -0.22, 0)
        legPivot.addChildNode(limb)

        // Oversized runner sneaker (faces -Z)
        let shoeGeo = SCNBox(width: 0.30, height: 0.22, length: 0.56, chamferRadius: 0.10)
        shoeGeo.materials = [shoeMat]
        let shoe = SCNNode(geometry: shoeGeo)
        shoe.position = SCNVector3(0, -0.50, -0.10)
        shoe.castsShadow = true
        legPivot.addChildNode(shoe)

        let stripeGeo = SCNBox(width: 0.32, height: 0.07, length: 0.16, chamferRadius: 0.02)
        stripeGeo.materials = [whiteMat]
        let stripe = SCNNode(geometry: stripeGeo)
        stripe.position = SCNVector3(0, -0.49, -0.12)
        legPivot.addChildNode(stripe)

        let buckleGeo = SCNBox(width: 0.08, height: 0.08, length: 0.08, chamferRadius: 0.02)
        buckleGeo.materials = [accentMat]
        let buckle = SCNNode(geometry: buckleGeo)
        buckle.position = SCNVector3(0.14, -0.46, -0.05)
        legPivot.addChildNode(buckle)

        return legPivot
    }

    private static func makeToonMaterial(color: UIColor, roughness: Float = 0.5, metalness: Float = 0.0) -> SCNMaterial {
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.roughness.contents = NSNumber(value: roughness)
        mat.metalness.contents = NSNumber(value: metalness)
        mat.lightingModel = .physicallyBased
        return mat
    }
}
