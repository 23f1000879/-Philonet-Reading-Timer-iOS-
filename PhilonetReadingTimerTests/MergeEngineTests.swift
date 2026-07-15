import XCTest
@testable import PhilonetReadingTimer

final class MergeEngineTests: XCTestCase {
    
    func testMergeMemoryAheadOfDisk() {
        // GIVEN: Loaded baseline is 100s. We read for 20s in memory (Memory display = 120s).
        // Disk remains at 100s.
        let baseTime: Double = 100.0
        let elapsed: Double = 20.0
        let diskValue: Double = 100.0
        
        // WHEN: Synchronization runs
        let result = MergeEngine.merge(diskValue: diskValue, baseTime: baseTime, sessionElapsedTime: elapsed)
        
        // THEN: Memory is authoritative. Final value should be 120s. Base should align to 120s.
        XCTAssertEqual(result.finalValue, 120.0)
        XCTAssertEqual(result.newBaseTime, 120.0)
        XCTAssertTrue(result.explanation.contains("Memory Authoritative"))
    }
    
    func testMergeDiskAheadOfMemoryNoElapsed() {
        // GIVEN: Loaded baseline is 100s. No time spent reading in memory yet.
        // Meanwhile, an external write updated disk to 120s.
        let baseTime: Double = 100.0
        let elapsed: Double = 0.0
        let diskValue: Double = 120.0
        
        // WHEN: Synchronization runs
        let result = MergeEngine.merge(diskValue: diskValue, baseTime: baseTime, sessionElapsedTime: elapsed)
        
        // THEN: The external update is integrated. Final value is 120s. Base becomes 120s.
        XCTAssertEqual(result.finalValue, 120.0)
        XCTAssertEqual(result.newBaseTime, 120.0)
        XCTAssertTrue(result.explanation.contains("External Update Detected"))
    }
    
    func testMergeDiskAheadOfMemoryWithElapsed() {
        // GIVEN: Loaded baseline is 100s. We read for 10s in current memory session.
        // Meanwhile, another process/extension updated disk to 120s.
        let baseTime: Double = 100.0
        let elapsed: Double = 10.0
        let diskValue: Double = 120.0
        
        // WHEN: Synchronization runs
        let result = MergeEngine.merge(diskValue: diskValue, baseTime: baseTime, sessionElapsedTime: elapsed)
        
        // THEN: Current memory session elapsed progress (10s) must be added on top of the new disk baseline (120s) to give 130s.
        // The base is aligned to the disk value (120s) so future increments are tracked relative to it.
        XCTAssertEqual(result.finalValue, 130.0)
        XCTAssertEqual(result.newBaseTime, 120.0)
        XCTAssertTrue(result.explanation.contains("External Update Detected"))
    }
    
    func testMonotonicProgressionIsGuaranteed() {
        // GIVEN: Disk value somehow corrupted/decreased to 50s. Baseline in memory is 100s. Elapsed is 5s.
        let baseTime: Double = 100.0
        let elapsed: Double = 5.0
        let diskValue: Double = 50.0
        
        // WHEN: Synchronization runs
        let result = MergeEngine.merge(diskValue: diskValue, baseTime: baseTime, sessionElapsedTime: elapsed)
        
        // THEN: Final value is 105s, preventing time regression.
        XCTAssertEqual(result.finalValue, 105.0)
        XCTAssertEqual(result.newBaseTime, 105.0)
    }
}
