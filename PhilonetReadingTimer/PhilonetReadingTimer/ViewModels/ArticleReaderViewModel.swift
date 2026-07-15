import Foundation
import Combine

@MainActor
public final class ArticleReaderViewModel: ObservableObject {
    @Published public private(set) var article: Article
    @Published public private(set) var formattedReadingTime: String = "0s"
    @Published public private(set) var rawReadingTime: Double = 0.0
    
    private let timerManager: ReadingTimerManager
    private var cancellables = Set<AnyCancellable>()
    
    public init(article: Article, timerManager: ReadingTimerManager = ReadingTimerManager.shared) {
        self.article = article
        self.timerManager = timerManager
        self.rawReadingTime = article.readingTime
        self.formattedReadingTime = article.formattedReadingTime
        
        setupTimerObserver()
    }
    
    private func setupTimerObserver() {
        // Observe timer manager ticks and synchronize active reading time UI
        timerManager.objectWillChange
            .sink { [weak self] _ in
                guard let self = self else { return }
                Task { @MainActor in
                    if self.timerManager.activeArticleId == self.article.id {
                        let currentTotal = self.timerManager.currentTotalTime
                        self.rawReadingTime = currentTotal
                        
                        // Temporarily format display
                        let tempArticle = Article(
                            id: self.article.id,
                            url: self.article.url,
                            title: self.article.title,
                            dateAdded: self.article.dateAdded,
                            readingTime: currentTotal,
                            lastSynced: self.article.lastSynced
                        )
                        self.formattedReadingTime = tempArticle.formattedReadingTime
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    public func startReading() {
        timerManager.startSession(articleId: article.id, initialDiskTime: article.readingTime)
    }
    
    public func stopReading() {
        timerManager.endSession()
    }
    
    public func setVisibility(_ visible: Bool) {
        timerManager.setScreenVisibility(visible)
    }
}
