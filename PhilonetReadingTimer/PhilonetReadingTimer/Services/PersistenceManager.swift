import Foundation

public protocol PersistenceManagerProtocol {
    func loadArticles() -> [Article]
    func saveArticles(_ articles: [Article])
    func addArticle(url: URL, title: String) -> Article
    func updateArticleTime(id: UUID, newTime: Double) -> Article?
    func deleteArticle(id: UUID)
    func clearAll()
}

public final class PersistenceManager: PersistenceManagerProtocol {
    public static let shared = PersistenceManager()
    
    private let articlesKey = "philonet_reading_timer_articles"
    private let userDefaults: UserDefaults
    private let queue = DispatchQueue(label: "com.philonet.PersistenceManager", qos: .userInitiated)
    
    public init(suiteName: String? = "group.com.philonet.ReadingTimer") {
        if let suite = suiteName, let defaults = UserDefaults(suiteName: suite) {
            // Test capabilities for App Group container access
            defaults.set(true, forKey: "philonet_suite_test")
            if defaults.bool(forKey: "philonet_suite_test") {
                self.userDefaults = defaults
            } else {
                self.userDefaults = .standard
            }
        } else {
            self.userDefaults = .standard
        }
    }
    
    public func loadArticles() -> [Article] {
        return queue.sync { () -> [Article] in
            guard let data = userDefaults.data(forKey: articlesKey) else { return [] }
            do {
                return try JSONDecoder().decode([Article].self, from: data)
            } catch {
                DebugLogger.shared.log(
                    event: "Persistence Read Failure",
                    memoryValue: 0,
                    diskValue: 0,
                    finalValue: 0,
                    explanation: "Failed to decode persisted articles: \(error.localizedDescription)"
                )
                return []
            }
        }
    }
    
    public func saveArticles(_ articles: [Article]) {
        queue.sync {
            do {
                let data = try JSONEncoder().encode(articles)
                userDefaults.set(data, forKey: articlesKey)
                userDefaults.synchronize()
            } catch {
                DebugLogger.shared.log(
                    event: "Persistence Write Failure",
                    memoryValue: 0,
                    diskValue: 0,
                    finalValue: 0,
                    explanation: "Failed to encode/save articles: \(error.localizedDescription)"
                )
            }
        }
    }
    
    @discardableResult
    public func addArticle(url: URL, title: String) -> Article {
        var articles = loadArticles()
        if let existing = articles.first(where: { $0.url == url }) {
            return existing
        }
        let newArticle = Article(url: url, title: title)
        articles.append(newArticle)
        saveArticles(articles)
        
        DebugLogger.shared.log(
            event: "Article Added",
            memoryValue: 0,
            diskValue: 0,
            finalValue: 0,
            explanation: "Added article: '\(title)' (\(url.absoluteString))"
        )
        return newArticle
    }
    
    @discardableResult
    public func updateArticleTime(id: UUID, newTime: Double) -> Article? {
        var articles = loadArticles()
        guard let index = articles.firstIndex(where: { $0.id == id }) else { return nil }
        
        let previousDiskValue = articles[index].readingTime
        // In writing to persistence, always ensure we don't regress time
        let authoritativeTime = max(previousDiskValue, newTime)
        
        articles[index].readingTime = authoritativeTime
        articles[index].lastSynced = Date()
        
        saveArticles(articles)
        return articles[index]
    }
    
    public func deleteArticle(id: UUID) {
        var articles = loadArticles()
        if let item = articles.first(where: { $0.id == id }) {
            articles.removeAll(where: { $0.id == id })
            saveArticles(articles)
            DebugLogger.shared.log(
                event: "Article Deleted",
                memoryValue: item.readingTime,
                diskValue: item.readingTime,
                finalValue: 0,
                explanation: "Removed article: '\(item.title)'"
            )
        }
    }
    
    public func clearAll() {
        queue.sync {
            userDefaults.removeObject(forKey: articlesKey)
            userDefaults.synchronize()
            DebugLogger.shared.log(
                event: "Storage Cleared",
                memoryValue: 0,
                diskValue: 0,
                finalValue: 0,
                explanation: "All articles and timers deleted from persistent storage."
            )
        }
    }
}
