import XCTest
@testable import PhilonetReadingTimer

final class PersistenceManagerTests: XCTestCase {
    private var persistence: PersistenceManager!
    private let testSuiteName = "group.com.philonet.ReadingTimer.test"
    
    override func setUp() {
        super.setUp()
        // Initialize a clean test-specific UserDefaults suite to avoid polluting the app's standard storage
        persistence = PersistenceManager(suiteName: testSuiteName)
        persistence.clearAll()
    }
    
    override func tearDown() {
        persistence.clearAll()
        persistence = nil
        super.tearDown()
    }
    
    func testAddArticle() {
        let url = URL(string: "https://example.com/art1")!
        let art = persistence.addArticle(url: url, title: "Test Article 1")
        
        let loaded = persistence.loadArticles()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.id, art.id)
        XCTAssertEqual(loaded.first?.url, url)
        XCTAssertEqual(loaded.first?.title, "Test Article 1")
    }
    
    func testAddDuplicateArticle() {
        let url = URL(string: "https://example.com/art1")!
        let art1 = persistence.addArticle(url: url, title: "Test Article 1")
        let art2 = persistence.addArticle(url: url, title: "Test Article 1 Duplicate")
        
        let loaded = persistence.loadArticles()
        XCTAssertEqual(loaded.count, 1) // Count remains 1
        XCTAssertEqual(loaded.first?.id, art1.id)
        XCTAssertEqual(art1.id, art2.id) // Handled duplicate request correctly
    }
    
    func testUpdateArticleTime() {
        let url = URL(string: "https://example.com/art2")!
        let art = persistence.addArticle(url: url, title: "Test Article 2")
        
        let updated = persistence.updateArticleTime(id: art.id, newTime: 120.0)
        XCTAssertNotNil(updated)
        XCTAssertEqual(updated?.readingTime, 120.0)
        
        let loaded = persistence.loadArticles()
        XCTAssertEqual(loaded.first?.readingTime, 120.0)
    }
    
    func testUpdateArticleTimeRegressionDefense() {
        let url = URL(string: "https://example.com/art3")!
        let art = persistence.addArticle(url: url, title: "Test Article 3")
        
        // Perform valid incremental update
        _ = persistence.updateArticleTime(id: art.id, newTime: 150.0)
        
        // Attempt update with smaller value (regression)
        _ = persistence.updateArticleTime(id: art.id, newTime: 100.0)
        
        // Persisted reading time must remain 150.0 (ignoring the regression request)
        let loaded = persistence.loadArticles()
        XCTAssertEqual(loaded.first?.readingTime, 150.0)
    }
    
    func testDeleteArticle() {
        let url = URL(string: "https://example.com/art4")!
        let art = persistence.addArticle(url: url, title: "Test Article 4")
        
        persistence.deleteArticle(id: art.id)
        
        let loaded = persistence.loadArticles()
        XCTAssertTrue(loaded.isEmpty)
    }
}
