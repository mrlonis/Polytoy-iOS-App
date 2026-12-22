import RealityKit

/// How each finish responds to light. The numbers are the mockup's, except glass: RealityKit
/// blends in linear light, which makes the same opacity look far more solid.
struct FinishLook {
    let roughness: Float
    let metallic: Float
    var opacity: Float = 1
    /// How strongly the studio lights and reflects in the surface.
    let studio: Float

    init(_ finish: Finish) {
        switch finish {
        case .matte: (roughness, metallic, studio) = (0.95, 0, 0.35)
        case .plastic: (roughness, metallic, studio) = (0.28, 0, 1)
        case .metal: (roughness, metallic, studio) = (0.18, 1, 1.5)
        case .glass: (roughness, metallic, opacity, studio) = (0.04, 0.1, 0.11, 1.6)
        case .wireframe: (roughness, metallic, studio) = (0.5, 0, 1)
        }
    }

    func material(_ finish: Finish) -> PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.roughness = .init(floatLiteral: roughness)
        material.metallic = .init(floatLiteral: metallic)
        if finish == .glass {
            material.blending = .transparent(opacity: .init(floatLiteral: opacity))
            material.writesDepth = false
        }
        if finish == .wireframe { material.triangleFillMode = .lines }
        // See-through finishes show their far side too.
        material.faceCulling = finish == .glass || finish == .wireframe ? .none : .back
        return material
    }
}
