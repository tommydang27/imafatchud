//
//  SharedModels.swift
//  FBLA
//
//  Put this file in BOTH targets:
//  ✅ FBLA (app)
//  ✅ Share Extension
//

import Foundation
import UIKit

struct SharedPost: Codable, Identifiable, Equatable {
    let id: UUID
    let url: String
    let createdAt: Date
    var isFeatured: Bool          // used for pinning to top (admin-only in app UI)
    var caption: String?
    var thumbnailFilename: String?
    var isOfficial: Bool          // admin-only “official announcement/news” flag

    init(
        url: String,
        isFeatured: Bool = false,
        caption: String? = nil,
        thumbnailFilename: String? = nil,
        isOfficial: Bool = false
    ) {
        self.id = UUID()
        self.url = url
        self.createdAt = Date()
        self.isFeatured = isFeatured
        self.caption = caption
        self.thumbnailFilename = thumbnailFilename
        self.isOfficial = isOfficial
    }
}

enum SharedPostStore {
    static let appGroupID = "group.com.tommydang.fbla"   // must match App Group in BOTH targets
    private static let key = "shared_posts_v2"           // bump key when you change the model

    // MARK: - Posts
    static func load() -> [SharedPost] {
        guard
            let defaults = UserDefaults(suiteName: appGroupID),
            let data = defaults.data(forKey: key)
        else { return [] }

        return (try? JSONDecoder().decode([SharedPost].self, from: data)) ?? []
    }

    static func save(_ posts: [SharedPost]) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else { return }
        let data = (try? JSONEncoder().encode(posts)) ?? Data()
        defaults.set(data, forKey: key)
    }

    static func prepend(_ post: SharedPost, maxCount: Int = 50) {
        var current = load()
        current.removeAll { $0.url == post.url }   // de-dupe by URL
        current.insert(post, at: 0)
        if current.count > maxCount { current = Array(current.prefix(maxCount)) }
        save(current)
    }

    static func update(_ post: SharedPost) {
        var current = load()
        if let idx = current.firstIndex(where: { $0.id == post.id }) {
            current[idx] = post
            save(current)
        }
    }

    static func delete(_ post: SharedPost) {
        var current = load()
        current.removeAll { $0.id == post.id }
        save(current)
    }

    // MARK: - Thumbnails (App Group container)
    static func appGroupFolderURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    static func saveThumbnailImage(_ image: UIImage) -> String? {
        guard let folder = appGroupFolderURL() else { return nil }
        let filename = "thumb-\(UUID().uuidString).jpg"
        let fileURL = folder.appendingPathComponent(filename)

        guard let data = image.jpegData(compressionQuality: 0.85) else { return nil }
        do {
            try data.write(to: fileURL, options: [.atomic])
            return filename
        } catch {
            return nil
        }
    }

    static func loadThumbnailImage(filename: String) -> UIImage? {
        guard let folder = appGroupFolderURL() else { return nil }
        let fileURL = folder.appendingPathComponent(filename)
        return UIImage(contentsOfFile: fileURL.path)
    }
}
