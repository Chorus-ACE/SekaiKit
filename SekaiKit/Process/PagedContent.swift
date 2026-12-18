//
//  PagedContent.swift
//  SekaiKit
//
//  Created by ThreeManager785 on 2026/1/16.
//

import Foundation

/// A type containing a page of records and its position in a larger result set.
public protocol PagedContent {
    /// The type of record stored on a page.
    associatedtype Content
    
    /// The total number of records across all pages.
    var total: Int { get }
    /// The zero-based offset of the current page in the complete result set.
    var currentOffset: Int { get }
    /// The requested number of records per full page.
    var pageCapacity: Int { get }
    /// The records on the current page.
    var content: [Content] { get }
}

extension PagedContent {
    /// A Boolean value indicating whether records remain after the current page.
    @inlinable
    public var hasMore: Bool {
        !content.isEmpty && nextOffset < total
    }
    /// The offset immediately after the last record on the current page.
    @inlinable
    public var nextOffset: Int {
        currentOffset + content.count
    }
    /// The total number of pages, or zero for an empty result or invalid capacity.
    @inlinable
    public var pageCount: Int {
        guard total > 0, pageCapacity > 0 else { return 0 }
        return (total - 1) / pageCapacity + 1
    }
    /// The one-based page number, or zero when there is no current page.
    @inlinable
    public var currentPage: Int {
        guard pageCapacity > 0, currentOffset >= 0, currentOffset < total,
              !content.isEmpty else { return 0 }
        return currentOffset / pageCapacity + 1
    }
}
