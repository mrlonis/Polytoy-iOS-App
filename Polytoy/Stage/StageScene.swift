import RealityKit
import UIKit

/// The RealityKit side of the app: camera, lights and the object on stage.
@MainActor
final class StageScene {
    let root = Entity()
    /// Width divided by height of the view, so the object fits narrow stages too.
    var aspect: Float = 1

    private let holder = Entity()
    private let solid = ModelEntity()
    private let diamondEdges = ModelEntity()
    private let camera = PerspectiveCamera()
    private let key = DirectionalLight()
    private let rim = DirectionalLight()
    private let studio = Entity()

    private let textures = PatternTextures()
    private var tesseract: TesseractEntity?
    private var solidMeshes: [ToyShape: MeshResource] = [:]
    /// The settings currently on screen.
    private var shown: Settings?

    func load() async throws {
        camera.camera = PerspectiveCameraComponent(near: 0.1, far: 50, fieldOfViewInDegrees: 38)

        key.light = DirectionalLightComponent(color: .white, intensity: 4200)
        rim.light = DirectionalLightComponent(color: UIColor(hex: 0xFF6FD8), intensity: 1300)
        rim.look(at: .zero, from: [-4, -1, -3], relativeTo: nil)

        let environment = try await StudioEnvironment.load()
        studio.components.set(ImageBasedLightComponent(source: .single(environment)))
        solid.components.set(ImageBasedLightReceiverComponent(imageBasedLight: studio))

        for shape in ToyShape.allCases { solidMeshes[shape] = try SolidMeshes.make(shape) }
        diamondEdges.model = ModelComponent(
            mesh: try SolidMeshes.diamondEdges(),
            materials: [UnlitMaterial(color: .black)]
        )

        solid.addChild(diamondEdges)
        holder.addChild(solid)

        let tesseract = try await TesseractEntity(studio: studio)
        holder.addChild(tesseract.root)
        self.tesseract = tesseract
        for entity in [camera, key, rim, studio, holder] { root.addChild(entity) }
    }

    /// Runs once per rendered frame.
    func update(_ model: PlaygroundModel, seconds: Double) {
        model.tick(seconds)
        if shown != model.settings {
            show(model.settings)
            shown = model.settings
        }
        let pose = model.pose
        if model.settings.shape == .tesseract {
            tesseract?.update(
                rotation: pose.rotation4D,
                depth: Float(model.settings.depth),
                hasPattern: model.settings.texture != .none
            )
        }
        holder.orientation = pose.orientation
        holder.position.y = pose.height(model.settings)
        holder.scale = .init(repeating: pose.scale(model.settings))
        let swing = simd_quatf(angle: pose.lightAngle(model.settings), axis: [0, 1, 0])
        key.look(at: .zero, from: swing.act([2.5, 3.5, 4]), relativeTo: nil)
        camera.position.z = 7.4 / pose.zoom / min(1, aspect * 1.05)
    }

    // MARK: Applying the controls

    private func show(_ settings: Settings) {
        let look = FinishLook(settings.finish)
        studio.components[ImageBasedLightComponent.self]?.intensityExponent = log2(look.studio)

        let material = look.material(settings.finish)
        let pattern = try? textures.pattern(settings.texture)
        solid.isEnabled = settings.shape != .tesseract
        tesseract?.root.isEnabled = settings.shape == .tesseract
        if settings.shape == .tesseract {
            tesseract?.show(settings, material: material, pattern: pattern)
        } else {
            showSolid(settings, material: material, pattern: pattern)
        }
    }

    private func showSolid(
        _ settings: Settings, material: PhysicallyBasedMaterial, pattern: MaterialParameters.Texture?
    ) {
        var material = material
        let color = UIColor(hex: settings.color)
        if settings.texture == .hammered {
            material.normal = .init(texture: try? textures.hammeredBumps())
            material.baseColor = .init(tint: color)
        } else {
            material.baseColor = .init(tint: color, texture: pattern)
        }
        if let mesh = solidMeshes[settings.shape] {
            solid.model = ModelComponent(mesh: mesh, materials: [material])
        }
        diamondEdges.isEnabled = settings.shape == .diamond && settings.finish != .wireframe
    }
}

extension UIColor {
    convenience init(hex: Int) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
