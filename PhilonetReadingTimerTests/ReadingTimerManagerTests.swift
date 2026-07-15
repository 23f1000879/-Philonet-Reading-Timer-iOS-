import XCTest
@testable import PhilonetReadingTimer

// Mock persistence layer for deterministic isolated unit testing
final class MockPersistenceManager: PersistenceManagerProtocol {
    var articles: [Article] = []
    
    func loadArticles() -> [Article] {
        return articles
    }
    
    func saveArticles(_ articles: [Article]) {
        self.articles = articles
    }
    
    func addArticle(url: URL, title: String) -> Article {
        let art = Article(url: url, title: title)
        articles.append(art)
        return art
    }
    
    func updateArticleTime(id: UUID, newTime: Double) -> Article? {
        guard let index = articles.firstIndex(where: { $0.id == id }) else { return nil }
        articles[index].readingTime = newTime
        return articles[index]
    }
    
    func deleteArticle(id: UUID) {
        articles.removeAll(where: { $0.id == id })
    }
    
    func clearAll() {
        articles.removeAll()
    }
}

final class ReadingTimerManagerTests: XCTestCase {
    private var persistence: MockPersistenceManager!
    private var timerManager: ReadingTimerManager!
    private var testArticle: Article!
    
    @MainActor
    override func setUp() {
        super.setUp()
        persistence = MockPersistenceManager()
        timerManager = ReadingTimerManager(persistenceManager: persistence)
        
        let url = URL(string: "https://example.com/swift")!
        testArticle = persistence.addArticle(url: url, title: "Swift Guide")
    }
    
    @MainActor
    override func tearDown() {
        timerManager = nil
        persistence = nil
        testArticle = nil
        super.tearDown()
    }
    
    @MainActor
    func testStartSessionLoadsBaseTime() {
        // GIVEN: Article has 50s reading time on disk
        _ = persistence.updateArticleTime(id: testArticle.id, newTime: 50.0)
        
        // WHEN: Session starts
        timerManager.startSession(articleId: testArticle.id, initialDiskTime: 50.0)
        
        // THEN: Active article is set, baseTime loaded, and elapsed initialized to 0
        XCTAssertEqual(timerManager.activeArticleId, testArticle.id)
        XCTAssertEqual(timerManager.baseTime, 50.0)
        XCTAssertEqual(timerManager.sessionElapsedTime, 0.0)
        XCTAssertEqual(timerManager.currentTotalTime, 50.0)
    }
    
    @MainActor
    func testIncrementSessionTime() {
        // GIVEN: Started session
        timerManager.startSession(articleId: testArticle.id, initialDiskTime: 10.0)
        
        // WHEN: Simulating 8 seconds elapsed in memory
        timerManager.simulateElapsedTime(8.0)
        
        // THEN: Session elapsed time increases, and display shows 18s
        XCTAssertEqual(timerManager.sessionElapsedTime, 8.0)
        XCTAssertEqual(timerManager.currentTotalTime, 18.0)
    }
    
    @MainActor
    func testSyncWithPersistence() {
        // GIVEN: Active session with 10s base and 15s elapsed (Memory displays 25s)
        timerManager.startSession(articleId: testArticle.id, initialDiskTime: 10.0)
        timerManager.simulateElapsedTime(15.0)
        
        // WHEN: Forcing sync
        timerManager.syncWithPersistence()
        
        // THEN: Disk matches, base aligns to 25s, and elapsed resets to 0s
        let diskArticles = persistence.loadArticles()
        let diskTime = diskArticles.first(where: { $0.id == testArticle.id })?.readingTime
        XCTAssertEqual(diskTime, 25.0)
        XCTAssertEqual(timerManager.baseTime, 25.0)
        XCTAssertEqual(timerManager.sessionElapsedTime, 0.0)
        XCTAssertEqual(timerManager.currentTotalTime, 25.0)
    }
    
    @MainActor
    func testSimulateCrashRecovery() {
        // GIVEN: Active session with 10s base and 5s elapsed (total 15s, not written to disk yet)
        timerManager.startSession(articleId: testArticle.id, initialDiskTime: 10.0)
        timerManager.simulateElapsedTime(5.0)
        
        // WHEN: Simulating crash (loses memory state)
        timerManager.simulateCrash()
        
        // THEN: Memory elapsed is lost, timer manager restores base value from disk (10s)
        XCTAssertEqual(timerManager.sessionElapsedTime, 0.0)
        XCTAssertEqual(timerManager.baseTime, 10.0)
        XCTAssertEqual(timerManager.currentTotalTime, 10.0)
    }
    
    @MainActor
    func testExternalDiskWriteConflictResolution() {
        // GIVEN: Active session with 100s base and 10s elapsed (Memory = 110s)
        timerManager.startSession(articleId: testArticle.id, initialDiskTime: 100.0)
        timerManager.simulateElapsedTime(10.0)
        
        // WHEN: Simulating an external disk write (adds 30s to disk, disk is now 130s)
        timerManager.simulateExternalDiskWrite(addedSeconds: 30.0)
        
        // WHEN: Running sync
        timerManager.syncWithPersistence()
        
        // THEN: The 10s elapsed in memory must be merged on top of the external 130s disk value to yield 140s.
        // This validates that concurrent/external modifications are handled cleanly.
        let diskArticles = persistence.loadArticles()
        let diskTime = diskArticles.first(where: { $0.id == testArticle.id })?.readingTime
        XCTAssertEqual(diskTime, 140.0)
        XCTAssertEqual(timerManager.baseTime, 140.0)
        XCTAssertEqual(timerManager.sessionElapsedTime, 0.0)
    }
}
