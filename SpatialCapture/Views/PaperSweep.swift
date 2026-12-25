import SwiftUI

/// Fondo de papel curvo de estudio: pared del color de la colección y suelo más claro.
struct PaperSweep: View {
    let paper: Paper

    var body: some View {
        paper.color
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.10), location: 0),
                        .init(color: .clear, location: 0.45),
                        .init(color: .white.opacity(0.30), location: 0.78),
                        .init(color: .white.opacity(0.22), location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom)
            }
    }
}

/// Miniatura de un objeto, o su estado mientras el modelo no existe.
struct ObjectThumbnail: View {
    @Environment(ScanLibrary.self) private var library
    let object: ScannedObject
    @State private var image: UIImage?

    var body: some View {
        let status = library.builds[object.id]
        ZStack {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                switch status {
                case .queued:
                    ProgressView()
                case .building(let fraction):
                    ProgressView(value: fraction).progressViewStyle(.circular)
                case .failed:
                    Image(systemName: "exclamationmark.triangle").font(.title)
                case nil:
                    Image(systemName: object.category.symbol).font(.largeTitle)
                }
            }
        }
        .foregroundStyle(.black.opacity(0.7))
        .tint(.black.opacity(0.7))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: status == nil) {
            let path = library.storage.thumbnail(object.id).path(percentEncoded: false)
            image = await Task.detached { UIImage(contentsOfFile: path)?.preparingForDisplay() }.value
        }
    }
}

extension View {
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert("No se pudo completar", isPresented: Binding(
            get: { message.wrappedValue != nil },
            set: { if !$0 { message.wrappedValue = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
