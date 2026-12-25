import RealityKit
import SwiftUI

/// Object Capture usa el LiDAR y no existe en el simulador.
@MainActor
enum CaptureSupport {
    static var isAvailable: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        ObjectCaptureSession.isSupported && PhotogrammetrySession.isSupported
        #endif
    }
}
