import SceneKit
import UIKit

enum ModelSceneError: LocalizedError {
    case empty
    case thumbnail

    var errorDescription: String? {
        switch self {
        case .empty: "El archivo no contiene un modelo 3D."
        case .thumbnail: "No se pudo crear la miniatura."
        }
    }
}

/// Escena lista para mostrar: modelo, luz de estudio y una cámara que lo encuadra.
/// La usan el visor y las miniaturas para que se vean igual.
struct ModelScene {
    let scene: SCNScene
    let camera: SCNNode
    let center: SCNVector3

    init(url: URL) throws {
        scene = try SCNScene(url: url)
        let (low, high) = scene.rootNode.boundingBox
        let size = SCNVector3(high.x - low.x, high.y - low.y, high.z - low.z)
        let radius = sqrt(size.x * size.x + size.y * size.y + size.z * size.z) / 2
        guard radius > 0, radius.isFinite else { throw ModelSceneError.empty }

        center = SCNVector3((low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2)

        camera = SCNNode()
        let lens = SCNCamera()
        lens.fieldOfView = 35
        lens.automaticallyAdjustsZRange = true
        camera.camera = lens
        let distance = radius / sin(Float.pi * 35 / 360) * 1.05
        let tilt = Float.pi / 10
        camera.position = SCNVector3(center.x, center.y + distance * sin(tilt), center.z + distance * cos(tilt))
        camera.look(at: center)
        scene.rootNode.addChildNode(camera)

        scene.background.contents = UIColor.clear
        scene.lightingEnvironment.contents = Self.studioLight
        scene.lightingEnvironment.intensity = 1.6
    }

    /// Luz cenital suave con rebote del suelo.
    private static let studioLight: UIImage = {
        let size = CGSize(width: 256, height: 128)
        return UIGraphicsImageRenderer(size: size).image { context in
            let colors = [UIColor.white.cgColor, UIColor(white: 0.75, alpha: 1).cgColor, UIColor(white: 0.45, alpha: 1).cgColor]
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.5, 1])!
            context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        }
    }()

    static func load(_ url: URL) async throws -> ModelScene {
        try await Task.detached(priority: .userInitiated) { try ModelScene(url: url) }.value
    }

    static func writeThumbnail(of model: URL, to output: URL) async throws {
        try await Task.detached(priority: .utility) {
            let content = try ModelScene(url: model)
            let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil)
            renderer.scene = content.scene
            renderer.pointOfView = content.camera
            let image = renderer.snapshot(
                atTime: 0, with: CGSize(width: 600, height: 600), antialiasingMode: .multisampling4X)
            guard let data = image.pngData() else { throw ModelSceneError.thumbnail }
            try data.write(to: output, options: .atomic)
        }.value
    }
}
