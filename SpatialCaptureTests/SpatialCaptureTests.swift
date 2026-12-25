import SwiftData
import UIKit
import XCTest
@testable import SpatialCapture

@MainActor
final class ScanLibraryTests: XCTestCase {
    private var root: URL!
    private var container: ModelContainer!
    private var library: ScanLibrary!
    private var context: ModelContext { container.mainContext }
    private let fixture = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appending(path: "Fixtures/pera.usdz")

    override func setUp() async throws {
        root = .temporaryDirectory.appending(path: UUID().uuidString)
        container = try ModelContainer(
            for: ScanCollection.self, ScannedObject.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        library = ScanLibrary(storage: ScanStorage(root: root))
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func makeCollection() -> ScanCollection {
        let collection = ScanCollection(name: "Fruta")
        context.insert(collection)
        return collection
    }

    private func importPear(into collection: ScanCollection) throws -> ScannedObject {
        let draft = try library.storage.createDraft(importing: fixture)
        return try library.save(draft: draft, name: "Pera", category: .fruta, notes: "", in: collection, context: context)
    }

    private func waitForBuild(_ id: UUID) async throws {
        for _ in 0..<200 {
            switch library.builds[id] {
            case nil, .failed: return
            default: try await Task.sleep(for: .milliseconds(50))
            }
        }
        XCTFail("El modelo no terminó a tiempo")
    }

    func testSavedModelGetsVisibleTransparentThumbnail() async throws {
        let object = try importPear(into: makeCollection())
        try await waitForBuild(object.id)

        XCTAssertTrue(library.storage.hasModel(object.id))
        let image = try XCTUnwrap(UIImage(contentsOfFile: library.storage.thumbnail(object.id).path()))
        XCTAssertEqual(try alpha(of: image, x: 0.5, y: 0.6), 255, "El objeto debe verse en el centro")
        XCTAssertEqual(try alpha(of: image, x: 0.02, y: 0.02), 0, "El fondo debe ser transparente")
    }

    func testCollectionPersistsObjects() throws {
        let collection = makeCollection()
        let object = try importPear(into: collection)

        let stored = try ModelContext(container).fetch(FetchDescriptor<ScanCollection>())
        XCTAssertEqual(stored.first?.objects.map(\.id), [object.id])
        XCTAssertEqual(stored.first?.objects.first?.category, .fruta)
    }

    func testDeletingCollectionRemovesItsObjectsAndFiles() async throws {
        let collection = makeCollection()
        let id = try importPear(into: collection).id
        try await waitForBuild(id)

        try library.delete(collection, context: context)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ScannedObject>()), 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: library.storage.scanFolder(id).path()))
    }

    func testFailedReconstructionKeepsPhotosForRetry() async throws {
        let draft = try library.storage.createDraftForCapture()
        try Data(count: 1000).write(to: library.storage.draftPhotos(draft).appending(path: "1.heic"))
        let object = try library.save(
            draft: draft, name: "Bota", category: .calzado, notes: "", in: makeCollection(), context: context)
        try await waitForBuild(object.id)

        // El simulador no tiene fotogrametría, así que siempre falla.
        guard case .failed = library.builds[object.id] else { return XCTFail("Debía fallar") }
        XCTAssertEqual(library.storage.photosSize(object.id), 1000)
    }

    func testDiscardingDraftsKeepsSavedScans() throws {
        let object = try importPear(into: makeCollection())
        let draft = try library.storage.createDraft(importing: fixture)

        library.storage.discardAllDrafts()

        XCTAssertFalse(FileManager.default.fileExists(atPath: library.storage.draftFolder(draft).path()))
        XCTAssertTrue(library.storage.hasModel(object.id))
    }

    func testRejectsFileThatIsNotAModel() async throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let fake = root.appending(path: "falso.usdz")
        try Data("hola".utf8).write(to: fake)
        do {
            _ = try await ModelScene.load(fake)
            XCTFail("Debía rechazar el archivo")
        } catch {}
    }

    private func alpha(of image: UIImage, x: Double, y: Double) throws -> UInt8 {
        let source = try XCTUnwrap(image.cgImage)
        var pixel = [UInt8](repeating: 0, count: 4)
        let bitmap = try XCTUnwrap(CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let width = Double(source.width), height = Double(source.height)
        bitmap.draw(source, in: CGRect(x: -x * width, y: -(1 - y) * height, width: width, height: height))
        return pixel[3]
    }
}
