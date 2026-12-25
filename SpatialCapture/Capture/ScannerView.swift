#if !targetEnvironment(simulator)
import AVFoundation
import RealityKit
import SwiftUI

/// Escaneo guiado con Object Capture: encuadrar, ajustar la caja y rodear el objeto.
struct ScannerView: View {
    /// Con menos fotos la fotogrametría no suele poder alinear el objeto.
    private static let minimumShots = 20

    @Environment(ScanLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    let onFinish: (UUID) -> Void

    @State private var session: ObjectCaptureSession?
    @State private var draft: UUID?
    @State private var problem: Problem?

    private enum Problem {
        case cameraDenied
        case failed(String)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let problem {
                problemView(problem)
            } else if let session {
                ObjectCaptureView(session: session).ignoresSafeArea()
                overlay(session)
            } else {
                ProgressView().tint(.white)
            }
        }
        .environment(\.colorScheme, .dark)
        .overlay(alignment: .topLeading) {
            Button("Cancelar", action: cancel)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .background(.ultraThinMaterial, in: .capsule)
                .padding()
        }
        .task { await start() }
    }

    // MARK: Sesión

    private func start() async {
        guard session == nil, problem == nil else { return }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            problem = .cameraDenied
            return
        }
        do {
            let id = try library.storage.createDraftForCapture()
            draft = id
            let session = ObjectCaptureSession()
            session.start(imagesDirectory: library.storage.draftPhotos(id))
            self.session = session
            UIApplication.shared.isIdleTimerDisabled = true
            defer { UIApplication.shared.isIdleTimerDisabled = false }

            for await state in session.stateUpdates {
                switch state {
                case .completed:
                    // Soltar la sesión libera la memoria que necesita la fotogrametría.
                    self.session = nil
                    draft = nil
                    onFinish(id)
                    return
                case .failed(let error):
                    self.session = nil
                    library.storage.discardDraft(id)
                    draft = nil
                    problem = .failed(error.localizedDescription)
                    return
                default:
                    break
                }
            }
        } catch {
            problem = .failed(error.localizedDescription)
        }
    }

    private func cancel() {
        session?.cancel()
        session = nil
        if let draft { library.storage.discardDraft(draft) }
        dismiss()
    }

    // MARK: Controles

    @ViewBuilder
    private func overlay(_ session: ObjectCaptureSession) -> some View {
        VStack(spacing: 14) {
            Spacer()
            switch session.state {
            case .ready:
                hint("Pon el objeto en el centro, con buena luz y espacio para rodearlo.",
                     detail: "Si es una persona, pídele permiso y que se quede quieta hasta terminar.")
                primary("Detectar objeto") {
                    if !session.startDetecting() {
                        // Sin objeto a la vista la sesión sigue en `ready` y muestra su propia guía.
                        UINotificationFeedbackGenerator().notificationOccurred(.warning)
                    }
                }
            case .detecting:
                hint("Ajusta la caja para que cubra todo el objeto.")
                primary("Empezar escaneo") { session.startCapturing() }
                Button("Detectar de nuevo") { session.resetDetection() }.tint(.white)
            case .capturing:
                if session.userCompletedScanPass {
                    hint("Vuelta completa", detail: "Otra vuelta a distinta altura mejora el detalle.")
                    primary("Terminar") { session.finish() }
                    HStack {
                        Button("Otra vuelta") { session.beginNewScanPass() }
                        if !session.feedback.contains(.objectNotFlippable) {
                            Button("Voltear objeto") { session.beginNewScanPassAfterFlip() }
                        }
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                } else {
                    hint(warning(session.feedback) ?? "Camina despacio alrededor del objeto.",
                         detail: "\(session.numberOfShotsTaken) fotos")
                    Button("Terminar") { session.finish() }
                        .buttonStyle(.bordered)
                        .tint(.white)
                        .disabled(session.numberOfShotsTaken < Self.minimumShots)
                }
            case .finishing:
                ProgressView("Guardando fotos").tint(.white)
            default:
                ProgressView().tint(.white)
            }
        }
        .foregroundStyle(.white)
        .padding()
    }

    private func hint(_ text: String, detail: String? = nil) -> some View {
        VStack(spacing: 4) {
            Text(text).font(.headline)
            if let detail { Text(detail).font(.subheadline).monospacedDigit() }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.black.opacity(0.55), in: .rect(cornerRadius: 12))
    }

    private func primary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: 280, minHeight: 34)
        }
        .buttonStyle(.borderedProminent)
    }

    private func warning(_ feedback: Set<ObjectCaptureSession.Feedback>) -> String? {
        if feedback.contains(.environmentTooDark) { return "Falta luz para seguir." }
        if feedback.contains(.movingTooFast) { return "Ve más despacio." }
        if feedback.contains(.objectTooClose) { return "Aléjate un poco." }
        if feedback.contains(.objectTooFar) { return "Acércate un poco." }
        if feedback.contains(.outOfFieldOfView) { return "Apunta al objeto." }
        if feedback.contains(.environmentLowLight) { return "Con más luz saldrá mejor." }
        return nil
    }

    @ViewBuilder
    private func problemView(_ problem: Problem) -> some View {
        switch problem {
        case .cameraDenied:
            ContentUnavailableView {
                Label("La app no puede usar la cámara", systemImage: "camera")
            } description: {
                Text("Activa el permiso de cámara en Ajustes para escanear.")
            } actions: {
                Button("Abrir Ajustes") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                    .buttonStyle(.borderedProminent)
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("El escaneo se interrumpió", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Escanear de nuevo") {
                    self.problem = nil
                    Task { await start() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
#endif
