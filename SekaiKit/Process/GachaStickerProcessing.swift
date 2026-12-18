import Foundation

private func categoryFilter(id: String, values: [String]) -> SekaiFilter.Key {
    SekaiFilter.Key(id: id, options: values.enumerated().map { index, value in
        .init(id: index, selectorName: categoryOptionName(id: id, value: value))
    }).withOtherOption
}

extension Gacha: TitleDescribable, SekaiSearchable, SekaiFilterable, SekaiSortable {
    private static let statusKeyID = "gachaStatus"
    private static let costKeyID = "gachaCost"
    private static let costs = ["free", "jewel", "paid_jewel", "gacha_ticket"]
    /// Whether a regional edition is upcoming, open, or closed.
    public static var statusFilterKey: SekaiFilter.Key { categoryFilter(id: statusKeyID, values: ["upcoming", "open", "closed"]) }
    /// The resources accepted by at least one payment option.
    public static var costFilterKey: SekaiFilter.Key { categoryFilter(id: costKeyID, values: costs) }
    public var _searchLocalizedStrings: [LocalizableData<String>] { [title, summary] }
    public static var filterKeys: [SekaiFilter.Key] { [SekaiLocale.filterKey, GachaType.filterKey, statusFilterKey, costFilterKey] }

    public func _matches(_ filter: SekaiFilter) -> Bool { matches(filter, at: Date()) }

    /// Evaluates all filters against the same regional edition at a supplied time.
    public func matches(_ filter: SekaiFilter, at date: Date) -> Bool {
        guard filter.permits(type) else { return false }
        let statuses = filter[Self.statusKeyID]
        let costs = filter[Self.costKeyID]
        return availableLocales.contains(where: { (locale: SekaiLocale) in
            guard filter.permits(locale), let configuration = configuration.value(in: locale) else { return false }
            if let statuses, !statuses.isEmpty {
                let start = startDate.value(in: locale)
                let end = endDate.value(in: locale)
                let status: Int?
                if let start, date < start { status = 0 }
                else if let end, date >= end { status = 2 }
                else if let start, let end, start <= date, date < end { status = 1 }
                else { status = nil }
                guard statuses.contains(status) else { return false }
            }
            guard let costs, !costs.isEmpty else { return true }
            if configuration.behaviors.isEmpty { return costs.contains(nil) }
            return configuration.behaviors.contains {
                let cost = $0.costQuantity == 0 ? "free" : $0.costResourceType
                return costs.contains(cost.flatMap { Self.costs.firstIndex(of: $0) })
            }
        })
    }

    public static var applicableSortingTypes: [SekaiSorter.Keyword] {
        SekaiLocale.allCases.map { .releaseDate(in: $0) } + [.id]
    }
    public static var hasEndingDate: Bool { true }
    public static func _compare<ValueType>(usingSekaiSorter sorter: SekaiSorter, lhs: ValueType, rhs: ValueType) -> Bool? {
        guard let lhs = lhs as? Self, let rhs = rhs as? Self else { return nil }
        switch sorter.keyword {
        case .releaseDate(let locale):
            return sorter.strictCompare(lhs.startDate.value(in: locale), rhs.startDate.value(in: locale)) ?? sorter.compare(lhs.id, rhs.id)
        case .id: return sorter.compare(lhs.id, rhs.id)
        default: return nil
        }
    }
}

extension Sticker: TitleDescribable, SekaiSearchable, SekaiFilterable, SekaiSortable {
    public var _searchLocalizedStrings: [LocalizableData<String>] { [title, description] }
    public static var filterKeys: [SekaiFilter.Key] {
        [SekaiLocale.filterKey, StickerType.filterKey, Character.filterKey.withOtherOption, Character.matchingStrategyKey]
    }
    public func _matches(_ filter: SekaiFilter) -> Bool {
        availableLocales.contains { locale in
            guard filter.permits(locale),
                  filter.permits(type.value(in: locale)) else { return false }
            let ids = (characterIDs.value(in: locale) ?? []).map { Character.mapVirtualSingerID($0, includeMiku: true) }
            guard let selected = filter[Character.filterKey.id], !selected.isEmpty else { return true }
            if filter[Character.matchingStrategyKey]?.first == 1 {
                let actual: Set<Int?> = ids.isEmpty ? [nil] : Set(ids.map { Optional($0) })
                return selected.isSubset(of: actual)
            }
            if ids.isEmpty { return selected.contains(nil) }
            return ids.contains { selected.contains($0) }
        }
    }
    public static var applicableSortingTypes: [SekaiSorter.Keyword] {
        SekaiLocale.allCases.map { .releaseDate(in: $0) } + [.id]
    }
    public static var hasEndingDate: Bool { false }
    public static func _compare<ValueType>(usingSekaiSorter sorter: SekaiSorter, lhs: ValueType, rhs: ValueType) -> Bool? {
        guard let lhs = lhs as? Self, let rhs = rhs as? Self else { return nil }
        switch sorter.keyword {
        case .releaseDate(let locale):
            return sorter.strictCompare(lhs.releaseDate.value(in: locale), rhs.releaseDate.value(in: locale)) ?? sorter.compare(lhs.id, rhs.id)
        case .id: return sorter.compare(lhs.id, rhs.id)
        default: return nil
        }
    }
}


private func categoryOptionName(id: String, value: String) -> String {
    switch "\(id).\(value)" {
    case "gachaCost.free": NSLocalizedString("Filter.option.gachaCost.free", bundle: #bundle, comment: "")
    case "gachaCost.gacha_ticket": NSLocalizedString("Filter.option.gachaCost.gacha_ticket", bundle: #bundle, comment: "")
    case "gachaCost.jewel": NSLocalizedString("Filter.option.gachaCost.jewel", bundle: #bundle, comment: "")
    case "gachaCost.paid_jewel": NSLocalizedString("Filter.option.gachaCost.paid_jewel", bundle: #bundle, comment: "")
    case "gachaStatus.closed": NSLocalizedString("Filter.option.gachaStatus.closed", bundle: #bundle, comment: "")
    case "gachaStatus.open": NSLocalizedString("Filter.option.gachaStatus.open", bundle: #bundle, comment: "")
    case "gachaStatus.upcoming": NSLocalizedString("Filter.option.gachaStatus.upcoming", bundle: #bundle, comment: "")
    default: value
    }
}
