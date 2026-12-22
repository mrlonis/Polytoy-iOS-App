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
    private let camera = PerspectiveCamera()
    private let key = DirectionalLight()
    private let rim = DirectionalLight()
    private let studio = Entity()

    func load() async throws {
        camera.camera = PerspectiveCameraComponent(near: 0.1, far: 50, fieldOfViewInDegrees: 38)

        key.light = DirectionalLightComponent(color: .white, intensity: 3000)
        rim.light = DirectionalLightComponent(color: UIColor(hex: 0xFF6FD8), intensity: 1000)
        key.look(at: .zero, from: [2.5, 3.5, 4], relativeTo: nil)
        rim.look(at: .zero, from: [-4, -1, -3], relativeTo: nil)

        let environment = try await StudioEnvironment.load()
        studio.components.set(ImageBasedLightComponent(source: .single(environment)))
        solid.components.set(ImageBasedLightReceiverComponent(imageBasedLight: studio))

        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: UIColor(hex: 0x22B8B8))
        material.roughness = 0.28
        material.metallic = 0.0
        solid.model = ModelComponent(mesh: .generateBox(size: 1.7), materials: [material])

        holder.addChild(solid)
        for entity in [camera, key, rim, studio, holder] { root.addChild(entity) }
    }

    /// Runs once per rendered frame.
    func update(_ model: PlaygroundModel) {
        holder.orientation = model.pose.view
        camera.position.z = 7.4 / model.pose.zoom / min(1, aspect * 1.05)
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
