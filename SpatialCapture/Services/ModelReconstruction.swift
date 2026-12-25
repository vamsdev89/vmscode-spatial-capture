import Foundation
import RealityKit

enum ReconstructionError: LocalizedError {
    case unsupported
    case incomplete

    var errorDescription: String? {
        switch self {
        case .unsupported: "Este dispositivo no puede crear modelos 3D."
        case .incomplete: "El modelo no se completó. Vuelve a intentarlo."
        }
    }
}

/// Fotogrametría en el propio dispositivo. El simulador no incluye estas API.
enum ModelReconstruction {
    static func run(photos: URL, output: URL, progress: @escaping @Sendable (Double) -> Void) async throws {
        #if targetEnvironment(simulator)
        throw ReconstructionError.unsupported
        #else
        guard PhotogrammetrySession.isSupported else { throw ReconstructionError.unsupported }
        try? FileManager.default.removeItem(at: output)

        let session = try PhotogrammetrySession(input: photos)
        try await withTaskCancellationHandler {
            try session.process(requests: [.modelFile(url: output)])
            for try await event in session.outputs {
                switch event {
                case .requestProgress(_, let fraction):
                    progress(fraction)
                case .requestError(_, let error):
                    throw error
                case .processingCancelled:
                    throw CancellationError()
                case .processingComplete:
                    return
                default:
                    break
                }
            }
            throw ReconstructionError.incomplete
        } onCancel: {
            session.cancel()
        }
        #endif
    }
}
