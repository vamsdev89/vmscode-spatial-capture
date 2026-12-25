import Foundation

/// Archivos de los escaneos en disco.
///
/// Un escaneo nace en `Borradores/<id>` y pasa a `Escaneos/<id>` cuando se guarda,
/// así lo que quede a medias se puede limpiar sin tocar lo guardado.
struct ScanStorage: Sendable {
    let root: URL

    init(root: URL = .applicationSupportDirectory.appending(path: "SpatialCapture")) {
        self.root = root
    }

    private var drafts: URL { root.appending(path: "Borradores", directoryHint: .isDirectory) }
    private var scans: URL { root.appending(path: "Escaneos", directoryHint: .isDirectory) }

    func draftFolder(_ id: UUID) -> URL { drafts.appending(path: id.uuidString, directoryHint: .isDirectory) }
    func scanFolder(_ id: UUID) -> URL { scans.appending(path: id.uuidString, directoryHint: .isDirectory) }

    func draftPhotos(_ id: UUID) -> URL { draftFolder(id).appending(path: "Fotos", directoryHint: .isDirectory) }
    func draftModel(_ id: UUID) -> URL { draftFolder(id).appending(path: "modelo.usdz") }

    func photos(_ id: UUID) -> URL { scanFolder(id).appending(path: "Fotos", directoryHint: .isDirectory) }
    func model(_ id: UUID) -> URL { scanFolder(id).appending(path: "modelo.usdz") }
    func partialModel(_ id: UUID) -> URL { scanFolder(id).appending(path: "parcial.usdz") }
    func thumbnail(_ id: UUID) -> URL { scanFolder(id).appending(path: "miniatura.png") }

    func hasModel(_ id: UUID) -> Bool { exists(model(id)) }

    // MARK: Borradores

    func createDraftForCapture() throws -> UUID {
        let id = UUID()
        try FileManager.default.createDirectory(at: draftPhotos(id), withIntermediateDirectories: true)
        // Las fotos pesan cientos de MB: no deben ocupar la copia de seguridad de iCloud.
        var folder = draftPhotos(id)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        return id
    }

    func createDraft(importing source: URL) throws -> UUID {
        let id = UUID()
        try FileManager.default.createDirectory(at: draftFolder(id), withIntermediateDirectories: true)
        do {
            try FileManager.default.copyItem(at: source, to: draftModel(id))
        } catch {
            discardDraft(id)
            throw error
        }
        return id
    }

    func commitDraft(_ id: UUID) throws {
        try FileManager.default.createDirectory(at: scans, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: draftFolder(id), to: scanFolder(id))
    }

    func revertCommit(_ id: UUID) throws {
        try FileManager.default.moveItem(at: scanFolder(id), to: draftFolder(id))
    }

    func discardDraft(_ id: UUID) {
        try? FileManager.default.removeItem(at: draftFolder(id))
    }

    func discardAllDrafts() {
        try? FileManager.default.removeItem(at: drafts)
    }

    // MARK: Escaneos guardados

    func promotePartialModel(_ id: UUID) throws {
        try? FileManager.default.removeItem(at: model(id))
        try FileManager.default.moveItem(at: partialModel(id), to: model(id))
    }

    func deleteScan(_ id: UUID) {
        try? FileManager.default.removeItem(at: scanFolder(id))
    }

    func deletePhotos(_ id: UUID) throws {
        try FileManager.default.removeItem(at: photos(id))
    }

    /// Tamaño de las fotos originales en bytes; 0 si no hay.
    func photosSize(_ id: UUID) -> Int64 {
        let files = try? FileManager.default.contentsOfDirectory(
            at: photos(id), includingPropertiesForKeys: [.fileSizeKey])
        return (files ?? []).reduce(0) { total, file in
            total + Int64((try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }
}
