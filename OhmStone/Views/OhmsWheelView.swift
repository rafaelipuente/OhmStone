import SwiftUI
import SceneKit
import CoreImage
import CoreImage.CIFilterBuiltins

struct OhmsWheelView: UIViewRepresentable {
    @Binding var selectedQuadrant: OhmsQuadrant?

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.scene = Self.buildScene()
        scnView.backgroundColor = .systemBackground
        scnView.allowsCameraControl = false
        scnView.autoenablesDefaultLighting = false
        scnView.antialiasingMode = .multisampling4X
        scnView.isJitteringEnabled = true

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        scnView.addGestureRecognizer(tap)
        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.parent = self
    }

    // MARK: - Scene Construction

    private static func buildScene() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor.systemBackground

        addCamera(to: scene)
        addLighting(to: scene)

        let container = SCNNode()
        container.name = "slabContainer"
        scene.rootNode.addChildNode(container)

        let slab = makeSlab()
        container.addChildNode(slab)

        for q in OhmsQuadrant.allCases {
            addLabel(for: q, on: slab)
        }
        addDividers(on: slab)
        applyAnimations(to: container)

        return scene
    }

    // MARK: Camera

    private static func addCamera(to scene: SCNScene) {
        let node = SCNNode()
        node.camera = SCNCamera()
        node.camera?.fieldOfView = 50
        node.camera?.wantsHDR = true
        node.position = SCNVector3(0, 18, 14)
        node.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(node)
    }

    // MARK: Lighting

    private static func addLighting(to scene: SCNScene) {
        // High-intensity ambient for a clean studio look
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light!.type = .ambient
        ambient.light!.intensity = 1000
        ambient.light!.color = UIColor(white: 0.92, alpha: 1)
        scene.rootNode.addChildNode(ambient)

        // Key light — strong enough to cast a soft grounding shadow
        let directional = SCNNode()
        directional.light = SCNLight()
        directional.light!.type = .directional
        directional.light!.intensity = 1200
        directional.light!.color = UIColor(white: 0.98, alpha: 1)
        directional.light!.castsShadow = true
        directional.light!.shadowMode = .deferred
        directional.light!.shadowRadius = 16
        directional.light!.shadowSampleCount = 32
        directional.light!.shadowColor = UIColor(white: 0, alpha: 0.35)
        directional.light!.shadowMapSize = CGSize(width: 2048, height: 2048)
        directional.light!.orthographicScale = 12
        directional.light!.zNear = 1
        directional.light!.zFar = 40
        directional.eulerAngles = SCNVector3(-Float.pi / 3, Float.pi / 4, 0)
        scene.rootNode.addChildNode(directional)

        // Subtle fill light from the opposite side to lift shadows
        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light!.type = .directional
        fill.light!.intensity = 300
        fill.light!.color = UIColor(white: 0.95, alpha: 1)
        fill.light!.castsShadow = false
        fill.eulerAngles = SCNVector3(-Float.pi / 4, -Float.pi / 3, 0)
        scene.rootNode.addChildNode(fill)

        // Floor plane to catch the shadow and ground the slab
        let floor = SCNFloor()
        floor.reflectivity = 0
        let floorMat = SCNMaterial()
        floorMat.diffuse.contents = UIColor.systemBackground
        floorMat.lightingModel = .physicallyBased
        floorMat.roughness.contents = NSNumber(value: 1.0)
        floorMat.colorBufferWriteMask = .all
        floor.materials = [floorMat]
        let floorNode = SCNNode(geometry: floor)
        floorNode.position = SCNVector3(0, -3.5, 0)
        scene.rootNode.addChildNode(floorNode)
    }

    // MARK: Slab Geometry

    private static func makeSlab() -> SCNNode {
        let cylinder = SCNCylinder(radius: 5.0, height: 1.2)
        cylinder.radialSegmentCount = 120

        // Try XCAsset images first; fall back to procedural textures.
        // Drop your JPGs into Assets.xcassets under:
        //   granite_color.imageset/
        //   granite_normal.imageset/
        //   granite_roughness.imageset/
        let proceduralFallback = generateGraniteTextures(size: 1024)

        let diffuseMap: Any = UIImage(named: "granite_color") ?? proceduralFallback.diffuse
        let normalMap: Any  = UIImage(named: "granite_normal") ?? proceduralFallback.normal
        let roughMap: Any   = UIImage(named: "granite_roughness") ?? proceduralFallback.roughness

        let topMaterial = SCNMaterial()
        topMaterial.lightingModel = .physicallyBased
        topMaterial.diffuse.contents = diffuseMap
        topMaterial.normal.contents = normalMap
        topMaterial.normal.intensity = 1.2
        topMaterial.roughness.contents = roughMap
        topMaterial.metalness.contents = NSNumber(value: 0.05)

        let sideMaterial = SCNMaterial()
        sideMaterial.lightingModel = .physicallyBased
        sideMaterial.diffuse.contents = diffuseMap
        sideMaterial.normal.contents = normalMap
        sideMaterial.normal.intensity = 1.4
        sideMaterial.roughness.contents = roughMap
        sideMaterial.metalness.contents = NSNumber(value: 0.05)
        sideMaterial.diffuse.contentsTransform = SCNMatrix4MakeScale(3, 1, 1)
        sideMaterial.normal.contentsTransform = SCNMatrix4MakeScale(3, 1, 1)
        sideMaterial.roughness.contentsTransform = SCNMatrix4MakeScale(3, 1, 1)
        sideMaterial.diffuse.wrapS = .repeat
        sideMaterial.normal.wrapS = .repeat
        sideMaterial.roughness.wrapS = .repeat

        // SCNCylinder elements: 0 = tube wall, 1 = top cap, 2 = bottom cap
        cylinder.materials = [sideMaterial, topMaterial, topMaterial]

        let node = SCNNode(geometry: cylinder)
        node.name = "slab"
        return node
    }

    // MARK: Procedural Granite Textures

    private static func generateGraniteTextures(size: Int) -> (diffuse: UIImage, normal: UIImage, roughness: UIImage) {
        let ci = CIContext(options: [.useSoftwareRenderer: false])
        let extent = CGRect(x: 0, y: 0, width: size, height: size)

        let diffuse = renderGraniteDiffuse(context: ci, extent: extent)
        let normal = renderGraniteNormal(context: ci, extent: extent)
        let roughness = renderGraniteRoughness(context: ci, extent: extent)

        return (diffuse, normal, roughness)
    }

    private static func renderGraniteDiffuse(context ci: CIContext, extent: CGRect) -> UIImage {
        // Fine grain speckle
        let noise = CIFilter.randomGenerator()
        let fineGrain = noise.outputImage!
            .cropped(to: extent)
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0.08, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 0.08, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: 0.09, w: 0),
                "inputBiasVector": CIVector(x: 0.20, y: 0.20, z: 0.22, w: 0)
            ])

        // Larger cloudy patches for natural stone variation
        let coarseNoise = CIFilter.randomGenerator()
        let coarseGrain = coarseNoise.outputImage!
            .cropped(to: extent)
            .applyingFilter("CIAffineTransform", parameters: [
                "inputTransform": NSValue(cgAffineTransform: CGAffineTransform(scaleX: 4, y: 4))
            ])
            .cropped(to: extent)
            .applyingFilter("CIGaussianBlur", parameters: ["inputRadius": 20.0])
            .cropped(to: extent)
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0.06, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 0.06, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: 0.07, w: 0),
                "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)
            ])

        // Composite layers
        let composite = coarseGrain
            .applyingFilter("CIAdditionCompositing", parameters: [
                "inputBackgroundImage": fineGrain
            ])
            .cropped(to: extent)

        let cgImg = ci.createCGImage(composite, from: extent)!
        return UIImage(cgImage: cgImg)
    }

    private static func renderGraniteNormal(context ci: CIContext, extent: CGRect) -> UIImage {
        // Generate height field from noise, then derive a normal-like bump
        let noise = CIFilter.randomGenerator()
        let bumpSource = noise.outputImage!
            .cropped(to: extent)
            .applyingFilter("CIGaussianBlur", parameters: ["inputRadius": 2.5])
            .cropped(to: extent)
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0.3, y: 0.3, z: 0.3, w: 0),
                "inputGVector": CIVector(x: 0.3, y: 0.3, z: 0.3, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: 0, w: 0),
                "inputBiasVector": CIVector(x: 0.5, y: 0.5, z: 1.0, w: 0)
            ])
            .cropped(to: extent)

        let cgImg = ci.createCGImage(bumpSource, from: extent)!
        return UIImage(cgImage: cgImg)
    }

    private static func renderGraniteRoughness(context ci: CIContext, extent: CGRect) -> UIImage {
        // Varying roughness so some spots are shinier (like real polished granite)
        let noise = CIFilter.randomGenerator()
        let rough = noise.outputImage!
            .cropped(to: extent)
            .applyingFilter("CIGaussianBlur", parameters: ["inputRadius": 8.0])
            .cropped(to: extent)
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0.15, y: 0.15, z: 0.15, w: 0),
                "inputGVector": CIVector(x: 0.15, y: 0.15, z: 0.15, w: 0),
                "inputBVector": CIVector(x: 0.15, y: 0.15, z: 0.15, w: 0),
                "inputBiasVector": CIVector(x: 0.60, y: 0.60, z: 0.60, w: 0)
            ])
            .cropped(to: extent)

        let cgImg = ci.createCGImage(rough, from: extent)!
        return UIImage(cgImage: cgImg)
    }

    // MARK: Dividers

    private static func addDividers(on slab: SCNNode) {
        let length: CGFloat = 9.8
        let thickness: CGFloat = 0.035
        let height: CGFloat = 0.02
        let y: Float = 0.61

        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(white: 0.55, alpha: 0.6)
        mat.lightingModel = .physicallyBased

        let boxX = SCNBox(width: length, height: height, length: thickness, chamferRadius: 0)
        boxX.materials = [mat]
        let nodeX = SCNNode(geometry: boxX)
        nodeX.position = SCNVector3(0, y, 0)
        slab.addChildNode(nodeX)

        let boxZ = SCNBox(width: thickness, height: height, length: length, chamferRadius: 0)
        boxZ.materials = [mat]
        let nodeZ = SCNNode(geometry: boxZ)
        nodeZ.position = SCNVector3(0, y, 0)
        slab.addChildNode(nodeZ)
    }

    // MARK: Engraved Labels

    private static let slabRadius: Float = 5.0
    private static let symbolRadiusFraction: Float = 0.45
    private static let formulaRadiusFraction: Float = 0.70
    private static let uniformScale: Float = 0.05
    private static let maxFormulaWidth: Float = slabRadius * 0.55

    /// Lay flat on surface, then spin so baseline (bottom of text) faces the wheel center.
    private static let textOrientation: simd_quatf = {
        let layFlat = simd_quatf(angle: -.pi / 2, axis: SIMD3<Float>(1, 0, 0))
        let baselineToCenter = simd_quatf(angle: .pi / 2, axis: SIMD3<Float>(0, 1, 0))
        return baselineToCenter * layFlat
    }()

    private static func addLabel(for quadrant: OhmsQuadrant, on slab: SCNNode) {
        let angleRad = quadrant.angle * .pi / 180
        let y: Float = 0.61

        let wrapper = SCNNode()
        wrapper.position = SCNVector3(0, y, 0)
        wrapper.eulerAngles.y = -angleRad
        slab.addChildNode(wrapper)

        // Front face of the engraving — bright white with warm inner glow
        let textFace = SCNMaterial()
        textFace.lightingModel = .physicallyBased
        textFace.diffuse.contents = UIColor(white: 0.95, alpha: 1)
        textFace.emission.contents = UIColor(red: 1.0, green: 0.97, blue: 0.90, alpha: 1.0)
        textFace.emission.intensity = 0.6
        textFace.roughness.contents = NSNumber(value: 0.3)
        textFace.metalness.contents = NSNumber(value: 0.0)

        // Side walls of the extrusion — subtler so the edges don't overpower
        let textEdge = SCNMaterial()
        textEdge.lightingModel = .physicallyBased
        textEdge.diffuse.contents = UIColor(white: 0.75, alpha: 1)
        textEdge.emission.contents = UIColor(red: 0.9, green: 0.87, blue: 0.80, alpha: 1.0)
        textEdge.emission.intensity = 0.25
        textEdge.roughness.contents = NSNumber(value: 0.5)
        textEdge.metalness.contents = NSNumber(value: 0.0)

        // SCNText uses up to 5 materials: [front, front, side, side, back]
        let textMaterials = [textFace, textFace, textEdge, textEdge, textFace]

        // Large symbol (P / V / I / R) at 45% radius
        let symbolGeo = SCNText(string: quadrant.symbol, extrusionDepth: 3.0)
        symbolGeo.font = UIFont.systemFont(ofSize: 40, weight: .heavy)
        symbolGeo.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        symbolGeo.chamferRadius = 0.4
        symbolGeo.flatness = 0.1
        symbolGeo.materials = textMaterials

        let symbolNode = SCNNode(geometry: symbolGeo)
        centerPivot(symbolNode)
        symbolNode.scale = SCNVector3(uniformScale, uniformScale, uniformScale)
        symbolNode.simdOrientation = textOrientation
        symbolNode.position = SCNVector3(slabRadius * symbolRadiusFraction, 0, 0)
        wrapper.addChildNode(symbolNode)

        // Formula text at 70% radius
        let formulaGeo = SCNText(string: quadrant.primaryFormula, extrusionDepth: 1.6)
        formulaGeo.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        formulaGeo.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        formulaGeo.chamferRadius = 0.2
        formulaGeo.flatness = 0.1
        formulaGeo.materials = textMaterials

        let formulaNode = SCNNode(geometry: formulaGeo)
        centerPivot(formulaNode)

        var fScale = uniformScale
        let formulaWorldWidth = (formulaNode.boundingBox.max.x - formulaNode.boundingBox.min.x) * uniformScale
        if formulaWorldWidth > maxFormulaWidth {
            fScale *= (maxFormulaWidth / formulaWorldWidth) * 0.90
        }
        formulaNode.scale = SCNVector3(fScale, fScale, fScale)
        formulaNode.simdOrientation = textOrientation
        formulaNode.position = SCNVector3(slabRadius * formulaRadiusFraction, 0, 0)
        wrapper.addChildNode(formulaNode)
    }

    private static func centerPivot(_ node: SCNNode) {
        let (mn, mx) = node.boundingBox
        node.pivot = SCNMatrix4MakeTranslation(
            (mx.x + mn.x) / 2,
            (mx.y + mn.y) / 2,
            (mx.z + mn.z) / 2
        )
    }

    // MARK: Animations

    private static func applyAnimations(to node: SCNNode) {
        let floatPeriod: TimeInterval = 4
        let floatAction = SCNAction.customAction(duration: floatPeriod) { n, t in
            n.position.y = 0.3 * sin(Float(t) * 2 * .pi / Float(floatPeriod))
        }
        node.runAction(.repeatForever(floatAction), forKey: "float")

        let rotate = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 60)
        node.runAction(.repeatForever(rotate), forKey: "rotate")

        let breathPeriod: TimeInterval = 6
        let breathe = SCNAction.customAction(duration: breathPeriod) { n, t in
            let s = 1.0 + 0.015 * sin(Float(t) * 2 * .pi / Float(breathPeriod))
            n.scale = SCNVector3(s, s, s)
        }
        node.runAction(.repeatForever(breathe), forKey: "breathe")
    }

    // MARK: - Coordinator (Tap Handling)

    @MainActor class Coordinator: NSObject {
        var parent: OhmsWheelView

        init(parent: OhmsWheelView) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let scnView = gesture.view as? SCNView else { return }
            let location = gesture.location(in: scnView)
            let hits = scnView.hitTest(location, options: nil)

            guard let hit = hits.first,
                  let container = scnView.scene?.rootNode
                      .childNode(withName: "slabContainer", recursively: true)?
                      .presentation
            else {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    parent.selectedQuadrant = nil
                }
                return
            }

            let local = container.convertPosition(hit.worldCoordinates, from: nil)
            let angle = atan2(local.z, local.x)
            let degrees = (angle * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)

            let quadrant: OhmsQuadrant
            switch degrees {
            case   0..<90:  quadrant = .power
            case  90..<180: quadrant = .voltage
            case 180..<270: quadrant = .current
            default:        quadrant = .resistance
            }

            UIImpactFeedbackGenerator(style: .medium).impactOccurred()

            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                parent.selectedQuadrant = quadrant
            }
        }
    }
}
