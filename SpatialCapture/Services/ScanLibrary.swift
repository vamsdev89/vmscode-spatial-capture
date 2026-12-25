import Foundation
import Observation
import SwiftData
import UIKit

/// Guarda y borra objetos, y convierte sus fotos en modelos 3D, uno a la vez.
@MainActor
@Observable
final class ScanLibrary {
    enum BuildStatus: Equatable {
        case queued
        case building(Double)
        case failed(String)
    }

    let storage: ScanStorage
    private(set) var builds: [UUID: BuildStatus] = [:]

    @ObservationIgnored private var tasks: [UUID: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastTask: Task<Void, Never>?

    init(storage: ScanStorage = ScanStorage()) {
        self.storage = storage
    }

    // MARK: Guardar y borrar

    @discardableResult
    func save(draft id: UUID, name: String, category: ObjectCategory, notes: String,
              in collection: ScanCollection, context: ModelContext) throws -> ScannedObject {
        try storage.commitDraft(id)
        let object = ScannedObject(id: id, name: name, category: category, notes: notes)
        context.insert(object)
        object.collection = collection
        do {
            try context.save()
        } catch {
            context.rollback()
            try? storage.revertCommit(id)
            throw error
        }
        build(id)
        return object
    }

    func delete(_ object: ScannedObject, context: ModelContext) throws {
        let id = object.id
        context.delete(object)
        try saveOrRollback(context)
        removeFiles(id)
    }

    func delete(_ collection: ScanCollection, context: ModelContext) throws {
        let ids = collection.objects.map(\.id)
        context.delete(collection)
        try saveOrRollback(context)
        ids.forEach(removeFiles)
    }

    private func saveOrRollback(_ context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func removeFiles(_ id: UUID) {
        tasks[id]?.cancel()
        tasks[id] = nil
        builds[id] = nil
        storage.deleteScan(id)
    }

    // MARK: Crear modelos

    /// Crea lo que falte del objeto: el modelo a partir de las fotos y la miniatura.
    func build(_ id: UUID) {
        guard tasks[id] == nil else { return }
        builds[id] = .queued
        let previous = lastTask
        let task = Task {
            await previous?.value
            await run(id)
        }
        tasks[id] = task
        lastTask = task
    }

    private func run(_ id: UUID) async {
        guard !Task.isCancelled else { return }
        builds[id] = .building(0)
        // Si la pantalla se bloquea, iOS suspende la app y el modelo no termina.
        UIApplication.shared.isIdleTimerDisabled = true
        defer { UIApplication.shared.isIdleTimerDisabled = false }

        do {
            if !storage.hasModel(id) {
                try await ModelReconstruction.run(
                    photos: storage.photos(id), output: storage.partialModel(id)
                ) { [weak self] fraction in
                    Task { @MainActor in self?.report(fraction, for: id) }
                }
                try Task.checkCancellation()
                try storage.promotePartialModel(id)
            }
            try await ModelScene.writeThumbnail(of: storage.model(id), to: storage.thumbnail(id))
            guard !Task.isCancelled else { return }
            builds[id] = nil
        } catch {
            guard !Task.isCancelled else {
                storage.deleteScan(id)
                return
            }
            // Sin miniatura el objeto sigue siendo útil; sin modelo, no.
            builds[id] = storage.hasModel(id) ? nil : .failed(error.localizedDescription)
        }
        tasks[id] = nil
    }

    private func report(_ fraction: Double, for id: UUID) {
        if case .building = builds[id] { builds[id] = .building(fraction) }
    }
}
