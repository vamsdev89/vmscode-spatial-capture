import SceneKit
import SwiftUI

/// Visor 3D: un dedo gira, dos dedos acercan o mueven, doble toque vuelve a encuadrar.
struct ModelViewer: View {
    let url: URL
    @State private var content: ModelScene?
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            if let content {
                SceneContainer(content: content)
                    .accessibilityLabel("Modelo 3D. Arrastra para girarlo.")
                    .accessibilityIdentifier("visor3D")
            } else if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle").padding()
            } else {
                ProgressView()
            }
        }
        .task(id: url) {
            do {
                content = try await ModelScene.load(url)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

private struct SceneContainer: UIViewRepresentable {
    let content: ModelScene

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.scene = content.scene
        view.pointOfView = content.camera
        view.allowsCameraControl = true
        view.defaultCameraController.interactionMode = .orbitTurntable
        view.defaultCameraController.target = content.center
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {}
}
