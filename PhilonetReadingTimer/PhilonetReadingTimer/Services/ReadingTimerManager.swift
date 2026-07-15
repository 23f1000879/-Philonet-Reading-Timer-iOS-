import Foundation
import Combine
import UIKit

public final class ReadingTimerManager: ObservableObject {
    public static let shared = ReadingTimerManager()
    
    @Published public private(set) var activeArticleId: UUID?
    @Published public private(set) var baseTime: Double = 0.0
    @Published public private(set) var sessionElapsedTime: Double = 0.0
    @Published public private(set) var isRunning: Bool = false
    @Published public private(set) var currentAppLifecycleState: String = "Active"
    
    // Computed value for UI display representing in-memory progression
    public var currentTotalTime: Double {
        return baseTime + sessionElapsedTime
    }
    
    private var cancellables = Set<AnyCancellable>()
    private var timerCancellable: AnyCancellable?
    
    private let persistenceManager: PersistenceManagerProtocol
    private var isScreenVisible: Bool = false
    private var isAppActive: Bool = true
    
    public init(persistenceManager: PersistenceManagerProtocol = PersistenceManager.shared) {
        self.persistenceManager = persistenceManager
        setupLifecycleObservers()
    }
    
    private func setupLifecycleObservers() {
        // App active observer
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                self?.handleAppLifecycleChange(isActive: true, stateName: "Active")
            }
            .store(in: &cancellables)
            
        // App inactive observer
        NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
            .sink { [weak self] _ in
                self?.handleAppLifecycleChange(isActive: false, stateName: "Inactive")
            }
            .store(in: &cancellables)
            
        // App background observer
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                self?.handleAppLifecycleChange(isActive: false, stateName: "Background")
                // Synchronous save to disk to prevent data loss on suspension
                self?.syncWithPersistence()
            }
            .store(in: &cancellables)
    }
    
    @MainActor
    public func startSession(articleId: UUID, initialDiskTime: Double) {
        if activeArticleId != nil {
            syncWithPersistence()
        }
        
        self.activeArticleId = articleId
        self.baseTime = initialDiskTime
        self.sessionElapsedTime = 0.0
        self.isScreenVisible = true
        
        DebugLogger.shared.log(
            event: "Session Started",
            memoryValue: initialDiskTime,
            diskValue: initialDiskTime,
            finalValue: initialDiskTime,
            explanation: "User opened reader. Set baseline time to \(initialDiskTime)s."
        )
        
        updateTimerState()
    }
    
    @MainActor
    public func endSession() {
        guard activeArticleId != nil else { return }
        
        DebugLogger.shared.log(
            event: "Session Ended",
            memoryValue: currentTotalTime,
            diskValue: 0,
            finalValue: currentTotalTime,
            explanation: "User exited reader. Running final state synchronization."
        )
        
        syncWithPersistence()
        
        self.isScreenVisible = false
        self.activeArticleId = nil
        self.baseTime = 0.0
        self.sessionElapsedTime = 0.0
        
        updateTimerState()
    }
    
    @MainActor
    public func setScreenVisibility(_ visible: Bool) {
        self.isScreenVisible = visible
        
        DebugLogger.shared.log(
            event: "Visibility Changed",
            memoryValue: currentTotalTime,
            diskValue: 0,
            finalValue: currentTotalTime,
            explanation: "Screen visibility changed to \(visible)."
        )
        
        if !visible {
            syncWithPersistence()
        }
        updateTimerState()
    }
    
    private func handleAppLifecycleChange(isActive: Bool, stateName: String) {
        let work = { [weak self] in
            guard let self = self else { return }
            self.currentAppLifecycleState = stateName
            self.isAppActive = isActive
            
            DebugLogger.shared.log(
                event: "Lifecycle Transition",
                memoryValue: self.currentTotalTime,
                diskValue: 0,
                finalValue: self.currentTotalTime,
                explanation: "App state shifted to: \(stateName). isAppActive = \(isActive)."
            )
            
            if !isActive {
                self.syncWithPersistence()
            }
            self.updateTimerState()
        }
        
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }
    
    private func updateTimerState() {
        let shouldRun = isScreenVisible && isAppActive && activeArticleId != nil
        
        if shouldRun && !isRunning {
            isRunning = true
            startTimer()
        } else if !shouldRun && isRunning {
            isRunning = false
            stopTimer()
        }
    }
    
    private func startTimer() {
        timerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.incrementTimer()
            }
    }
    
    private func stopTimer() {
        timerCancellable = nil
    }
    
    private func incrementTimer() {
        sessionElapsedTime += 1.0
        
        // Auto-save to persistence every 5 seconds to reduce data loss on app crashes
        if Int(sessionElapsedTime) % 5 == 0 {
            syncWithPersistence()
        }
    }
    
    public func syncWithPersistence() {
        let work = { [weak self] in
            guard let self = self, let articleId = self.activeArticleId else { return }
            
            let articles = self.persistenceManager.loadArticles()
            let diskValue = articles.first(where: { $0.id == articleId })?.readingTime ?? 0.0
            
            let result = MergeEngine.merge(
                diskValue: diskValue,
                baseTime: self.baseTime,
                sessionElapsedTime: self.sessionElapsedTime
            )
            
            let oldMemory = self.currentTotalTime
            
            // Sync to persistence
            self.persistenceManager.updateArticleTime(id: articleId, newTime: result.finalValue)
            
            // Re-align base and reset elapsed time
            self.baseTime = result.finalValue
            self.sessionElapsedTime = 0.0
            
            DebugLogger.shared.log(
                event: "Merge Synchronization",
                memoryValue: oldMemory,
                diskValue: diskValue,
                finalValue: result.finalValue,
                explanation: result.explanation
            )
        }
        
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.sync(execute: work)
        }
    }
    
    // MARK: - Simulation Utilities (Debug Panel)
    
    @MainActor
    public func simulateElapsedTime(_ seconds: Double) {
        self.sessionElapsedTime += seconds
        
        DebugLogger.shared.log(
            event: "Simulated Elapsed Time",
            memoryValue: currentTotalTime,
            diskValue: 0,
            finalValue: currentTotalTime,
            explanation: "Simulated \(seconds)s of reading time elapsed in memory."
        )
        
        // Auto-save logic if needed
        if Int(sessionElapsedTime) % 5 == 0 {
            syncWithPersistence()
        }
    }
    
    @MainActor
    public func simulateCrash() {
        DebugLogger.shared.log(
            event: "Simulating Crash",
            memoryValue: currentTotalTime,
            diskValue: 0,
            finalValue: 0,
            explanation: "Simulating process crash. In-memory changes will not be saved. Reinitializing..."
        )
        
        stopTimer()
        self.isRunning = false
        self.sessionElapsedTime = 0.0
        
        if let articleId = activeArticleId {
            let articles = persistenceManager.loadArticles()
            let diskValue = articles.first(where: { $0.id == articleId })?.readingTime ?? 0.0
            self.baseTime = diskValue
            
            DebugLogger.shared.log(
                event: "Crash Recovery",
                memoryValue: diskValue,
                diskValue: diskValue,
                finalValue: diskValue,
                explanation: "Relaunched session. Restored state using latest disk value: \(diskValue)s."
            )
        }
        updateTimerState()
    }
    
    @MainActor
    public func simulateExternalDiskWrite(addedSeconds: Double) {
        guard let articleId = activeArticleId else { return }
        
        var articles = persistenceManager.loadArticles()
        if let index = articles.firstIndex(where: { $0.id == articleId }) {
            let newDiskValue = articles[index].readingTime + addedSeconds
            articles[index].readingTime = newDiskValue
            persistenceManager.saveArticles(articles)
            
            DebugLogger.shared.log(
                event: "Simulated External Disk Write",
                memoryValue: currentTotalTime,
                diskValue: newDiskValue,
                finalValue: currentTotalTime,
                explanation: "Simulated external change to persistent database (+\(addedSeconds)s). Disk is now \(newDiskValue)s."
            )
        }
    }
}
