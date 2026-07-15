import Foundation
#if canImport(Combine)
import Combine
#endif

public struct LogEntry: Identifiable, Equatable {
    public let id: UUID
    public let timestamp: Date
    public let event: String
    public let memoryValue: Double
    public let diskValue: Double
    public let finalValue: Double
    public let explanation: String
    
    public init(id: UUID = UUID(), timestamp: Date = Date(), event: String, memoryValue: Double, diskValue: Double, finalValue: Double, explanation: String) {
        self.id = id
        self.timestamp = timestamp
        self.event = event
        self.memoryValue = memoryValue
        self.diskValue = diskValue
        self.finalValue = finalValue
        self.explanation = explanation
    }
}

public final class DebugLogger {
    public static let shared = DebugLogger()
    
    #if canImport(Combine)
    @Published public private(set) var logs: [LogEntry] = []
    #else
    public private(set) var logs: [LogEntry] = []
    #endif
    
    private let queue = DispatchQueue(label: "com.philonet.DebugLogger", attributes: .concurrent)
    
    private init() {}
    
    /// Log an event with full metrics and explanation
    public func log(event: String, memoryValue: Double, diskValue: Double, finalValue: Double, explanation: String) {
        let entry = LogEntry(
            event: event,
            memoryValue: memoryValue,
            diskValue: diskValue,
            finalValue: finalValue,
            explanation: explanation
        )
        
        queue.async(flags: .barrier) {
            let work = { [weak self] in
                guard let self = self else { return }
                self.logs.insert(entry, at: 0) // Newest logs first
                if self.logs.count > 200 { // Cap the log list to avoid performance issues
                    self.logs.removeLast()
                }
            }
            
            #if canImport(Combine)
            DispatchQueue.main.async(execute: work)
            #else
            work()
            #endif
        }
    }
    
    /// Clear logs
    public func clear() {
        queue.async(flags: .barrier) {
            let work = { [weak self] in
                self?.logs.removeAll()
            }
            
            #if canImport(Combine)
            DispatchQueue.main.async(execute: work)
            #else
            work()
            #endif
        }
    }
}

#if canImport(Combine)
extension DebugLogger: ObservableObject {}
#endif
