import Foundation

public struct MergeResult: Equatable {
    public let finalValue: Double
    public let newBaseTime: Double
    public let explanation: String
    
    public init(finalValue: Double, newBaseTime: Double, explanation: String) {
        self.finalValue = finalValue
        self.newBaseTime = newBaseTime
        self.explanation = explanation
    }
}

public final class MergeEngine {
    private init() {}
    
    /// Merges current in-memory timer progress with persistent disk storage.
    ///
    /// - Parameters:
    ///   - diskValue: The value currently saved on disk/persistence.
    ///   - baseTime: The baseline reading time loaded from disk when the reading session started or was last merged.
    ///   - sessionElapsedTime: The active time accumulated in memory since the timer started or since the last merge operation.
    /// - Returns: A `MergeResult` containing the final value, the new base time, and a detailed reasoning explanation.
    public static func merge(diskValue: Double, baseTime: Double, sessionElapsedTime: Double) -> MergeResult {
        let memoryValue = baseTime + sessionElapsedTime
        
        if diskValue > baseTime {
            // Scenario A: Disk was updated externally (e.g., share extension active, another process, background sync, iCloud update).
            // To prevent duplicate counting and preserve progress, we apply the session's elapsed time on top of the new disk baseline.
            let finalValue = diskValue + sessionElapsedTime
            let explanation = "Disk (\(diskValue)s) > Base (\(baseTime)s) [External Update Detected]. Merged active session elapsed time (\(sessionElapsedTime)s) on top of new disk baseline. Selected authoritative value: \(finalValue)s."
            return MergeResult(finalValue: finalValue, newBaseTime: diskValue, explanation: explanation)
        } else {
            // Scenario B: Disk matches or is behind our session baseline.
            // Our memory state is authoritative as it represents the active running session.
            let finalValue = max(memoryValue, diskValue)
            let explanation = "Disk (\(diskValue)s) <= Base (\(baseTime)s) [Memory Authoritative]. Session memory progressed from baseline of \(baseTime)s to \(memoryValue)s. Selected authoritative value: \(finalValue)s."
            return MergeResult(finalValue: finalValue, newBaseTime: finalValue, explanation: explanation)
        }
    }
}
