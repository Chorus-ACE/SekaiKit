import Foundation

/// The last filter and sort selections for one list on this device.
public struct ListPreferences {
    private let prefix: String
    private let defaults: UserDefaults

    public init(scope: String, defaults: UserDefaults = .standard) {
        self.prefix = "SekaiKit.list." + scope
        self.defaults = defaults
    }

    public func filter(for keys: [SekaiFilter.Key]) -> SekaiFilter {
        var result = SekaiFilter(forKeys: keys)
        if let data = defaults.data(forKey: prefix + ".filter"),
           let saved = try? JSONDecoder().decode(SekaiFilter.self, from: data) {
            for key in keys {
                if let selection = saved[key.id] { result[key.id] = selection }
            }
        }
        return result
    }

    public func sorter(for keywords: [SekaiSorter.Keyword], fallback: SekaiSorter) -> SekaiSorter {
        guard let data = defaults.data(forKey: prefix + ".sorter"),
              let saved = try? JSONDecoder().decode(SekaiSorter.self, from: data),
              keywords.contains(saved.keyword) else { return fallback }
        return saved
    }

    public func save(_ filter: SekaiFilter) {
        if let data = try? JSONEncoder().encode(filter) {
            defaults.set(data, forKey: prefix + ".filter")
        }
    }

    public func save(_ sorter: SekaiSorter) {
        if let data = try? JSONEncoder().encode(sorter) {
            defaults.set(data, forKey: prefix + ".sorter")
        }
    }
}
