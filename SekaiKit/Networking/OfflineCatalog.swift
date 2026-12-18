import Foundation
internal import SwiftProtobuf

/// A persistent snapshot of the regional master-data archives.
public actor OfflineCatalog {
    public static let shared = OfflineCatalog(root: URL.applicationSupportDirectory.appending(path: "SekaiOfflineCatalog"))
    private let root: URL
    private var installing = false

    init(root: URL) { self.root = root }

    private static let archives: [(String, any SwiftProtobuf.Message.Type)] = [
        ("card", _CardList.self), ("character", _CharacterList.self), ("comic", _ComicList.self),
        ("episode", _EpisodeList.self), ("event", _EventList.self), ("fixture", _FixtureList.self),
        ("gacha", _GachaList.self), ("honor", _HonorList.self), ("release_condition", _ReleaseConditionList.self),
        ("skill", _SkillList.self), ("song", _SongList.self), ("sticker", _StickerList.self),
        ("virtual_live", _VirtualLiveList.self)
    ]

    private var directory: URL { root.appending(path: SekaiProtobuf.cacheKey) }

    public var installed: Bool { FileManager.default.fileExists(atPath: directory.path) }

    /// Identifier for model caches derived from the currently installed archives.
    public var revision: String? {
        guard let value = try? String(contentsOf: directory.appending(path: "revision"), encoding: .utf8)
        else { return nil }
        return UUID(uuidString: value)?.uuidString
    }

    public var archiveBytes: Int64 {
        let folder = directory
        return Self.archives.reduce(into: Int64(0)) { total, archive in
            let file = folder.appending(path: archive.0 + ".aar")
            let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize
            total += Int64(size ?? 0)
        }
    }

    func data(for file: String) -> Data? {
        try? Data(contentsOf: directory.appending(path: file), options: .mappedIfSafe)
    }

    public func download(progress: @Sendable (Int, Int) async -> Void = { _, _ in }) async throws {
        guard !installing else { throw CocoaError(.fileLocking) }
        installing = true
        defer { installing = false }
        let fm = FileManager.default
        let target = directory
        var staging = root.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { if fm.fileExists(atPath: staging.path) { try? fm.removeItem(at: staging) } }
        var metadata = URLResourceValues()
        metadata.isExcludedFromBackup = true
        try staging.setResourceValues(metadata)
        for (index, archive) in Self.archives.enumerated() {
            let (name, type) = archive
            try Task.checkCancellation()
            let file = name + ".aar"
            guard let data = await ProtobufDownloads.shared.data(from: SekaiProtobuf.baseURL.appending(path: file)) else {
                throw URLError(.cannotLoadFromNetwork)
            }
            let payload = try ProtobufArchive.decode(data, expectedFile: name + ".proto")
            _ = try type.init(serializedBytes: payload)
            try data.write(to: staging.appending(path: file))
            await progress(index + 1, Self.archives.count)
        }
        try Task.checkCancellation()
        let previous = revision
        try UUID().uuidString.write(to: staging.appending(path: "revision"), atomically: false, encoding: .utf8)
        if installed {
            _ = try fm.replaceItemAt(target, withItemAt: staging)
        } else {
            try fm.moveItem(at: staging, to: target)
        }
        if let previous { SekaiProtobuf.removeModelCache(revision: previous) }
    }

    public func remove() throws {
        guard !installing else { throw CocoaError(.fileLocking) }
        let previous = revision
        if installed { try FileManager.default.removeItem(at: directory) }
        if let previous { SekaiProtobuf.removeModelCache(revision: previous) }
    }
}
