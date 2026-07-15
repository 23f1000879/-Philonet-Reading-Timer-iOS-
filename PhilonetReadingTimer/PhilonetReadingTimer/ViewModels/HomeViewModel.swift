import Foundation
import Combine
import UIKit

@MainActor
public final class HomeViewModel: ObservableObject {
    @Published public private(set) var articles: [Article] = []
    
    private let persistenceManager: PersistenceManagerProtocol
    private var cancellables = Set<AnyCancellable>()
    
    public init(persistenceManager: PersistenceManagerProtocol = PersistenceManager.shared) {
        self.persistenceManager = persistenceManager
        loadArticles()
        
        // Automatically refresh articles when the user comes back to the app from Safari/Share Sheet
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.loadArticles()
                }
            }
            .store(in: &cancellables)
    }
    
    public func loadArticles() {
        self.articles = persistenceManager.loadArticles().sorted(by: { $0.dateAdded > $1.dateAdded })
    }
    
    public func addArticle(url: URL, title: String) {
        persistenceManager.addArticle(url: url, title: title)
        loadArticles()
    }
    
    public func deleteArticle(at offsets: IndexSet) {
        for index in offsets {
            let article = articles[index]
            persistenceManager.deleteArticle(id: article.id)
        }
        loadArticles()
    }
    
    public func clearAllArticles() {
        persistenceManager.clearAll()
        loadArticles()
    }
}
