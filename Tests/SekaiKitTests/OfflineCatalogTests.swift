import Foundation
import XCTest
@testable import SekaiKit

final class OfflineCatalogTests: XCTestCase {
    func testFailedRefreshPreservesInstalledGeneration() async throws {
        let fm = FileManager.default
        let temporary = fm.temporaryDirectory.appending(path: UUID().uuidString)
        let source = temporary.appending(path: "source")
        let destination = temporary.appending(path: "installed")
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: temporary) }

        // All regional lists use field 1 for JP. This payload holds one record with ID 1.
        let record = Data([0x0a, 0x02, 0x08, 0x01])
        for name in ["card", "character", "comic", "episode", "event", "fixture", "gacha", "honor",
                     "release_condition", "skill", "song", "sticker", "virtual_live"] {
            try writeProtobufArchive(record, to: source.appending(path: name + ".aar"))
        }
        let card = source.appending(path: "card.aar")
        let last = source.appending(path: "virtual_live.aar")
        let original = try Data(contentsOf: card)
        let catalog = OfflineCatalog(root: destination)
        try await SekaiProtobuf.$baseURL.withValue(source) {
            try await catalog.download()
            try writeProtobufArchive(Data([0x0a, 0x02, 0x08, 0x02]), to: card)
            let updated = try Data(contentsOf: card)
            // The last archive extracts correctly but its protobuf is truncated.
            try writeProtobufArchive(Data([0x0a]), to: last)
            do {
                try await catalog.download()
                XCTFail("An invalid replacement must fail")
            } catch {}
            let reopened = OfflineCatalog(root: destination)
            let preserved = await reopened.data(for: "card.aar")
            XCTAssertEqual(preserved, original)
            try writeProtobufArchive(record, to: last)
            try await reopened.download()
            let replacement = await reopened.data(for: "card.aar")
            XCTAssertEqual(replacement, updated)
        }
    }

    func testOfflineReadAfterSourceDisappears() async throws {
        guard let path = ProcessInfo.processInfo.environment["SEKAI_OFFLINE_ARCHIVES"] else {
            throw XCTSkip("Set SEKAI_OFFLINE_ARCHIVES to the published archives directory")
        }
        let fm = FileManager.default
        let source = fm.temporaryDirectory.appending(path: UUID().uuidString)
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: source) }
        let archives = try fm.contentsOfDirectory(at: URL(filePath: path), includingPropertiesForKeys: nil)
        for archive in archives where archive.pathExtension == "aar" {
            try fm.copyItem(at: archive, to: source.appending(path: archive.lastPathComponent))
        }
        try await SekaiProtobuf.$baseURL.withValue(source) {
            do {
                try await OfflineCatalog.shared.download()
                try fm.removeItem(at: source)
                do {
                    try await OfflineCatalog.shared.download()
                    XCTFail("An unavailable source should fail")
                } catch {}
                for locale in SekaiLocale.allCases {
                    let cards = await Card.allInLocale(locale)
                    XCTAssertFalse(cards?.isEmpty ?? true, "Offline cards for \(locale)")
                }
                try await OfflineCatalog.shared.remove()
                let installed = await OfflineCatalog.shared.installed
                XCTAssertFalse(installed)
            } catch {
                try? await OfflineCatalog.shared.remove()
                throw error
            }
        }
    }
}
