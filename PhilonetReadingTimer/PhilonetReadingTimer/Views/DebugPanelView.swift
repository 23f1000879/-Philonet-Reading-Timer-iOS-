import SwiftUI

public struct DebugPanelView: View {
    @ObservedObject private var timerManager = ReadingTimerManager.shared
    @ObservedObject private var logger = DebugLogger.shared
    
    public init() {}
    
    private var persistedValueString: String {
        guard let activeId = timerManager.activeArticleId else { return "No Active Article" }
        let articles = PersistenceManager.shared.loadArticles()
        if let time = articles.first(where: { $0.id == activeId })?.readingTime {
            return String(format: "%.1fs", time)
        }
        return "Not Found"
    }
    
    public var body: some View {
        List {
            // Live Stats Display
            Section(header: Text("Live Synchronization Monitor")) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Active Article ID")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(timerManager.activeArticleId?.uuidString.prefix(8) ?? "None")
                            .font(.system(.body, design: .monospaced))
                            .fontWeight(.medium)
                    }
                    
                    HStack {
                        Text("App State")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(timerManager.currentAppLifecycleState)
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(lifecycleColor(timerManager.currentAppLifecycleState))
                    }
                    
                    Divider()
                        .padding(.vertical, 4)
                    
                    HStack {
                        Text("In-Memory Session Elapsed")
                        Spacer()
                        Text(String(format: "%.1fs", timerManager.sessionElapsedTime))
                            .font(.system(.body, design: .monospaced))
                    }
                    
                    HStack {
                        Text("Baseline (Loaded Disk Time)")
                        Spacer()
                        Text(String(format: "%.1fs", timerManager.baseTime))
                            .font(.system(.body, design: .monospaced))
                    }
                    
                    HStack {
                        Text("Total Memory Time (Display)")
                            .fontWeight(.semibold)
                        Spacer()
                        Text(String(format: "%.1fs", timerManager.currentTotalTime))
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.blue)
                    }
                    
                    HStack {
                        Text("Persisted Disk Time")
                            .fontWeight(.semibold)
                        Spacer()
                        Text(persistedValueString)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.orange)
                    }
                }
                .padding(.vertical, 6)
            }
            
            // Simulation Controls
            Section(header: Text("Event Simulation & Controls")) {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        Button(action: {
                            timerManager.syncWithPersistence()
                        }) {
                            Text("Force Sync")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(timerManager.activeArticleId == nil ? Color.blue.opacity(0.4) : Color.blue)
                                .cornerRadius(8)
                        }
                        .disabled(timerManager.activeArticleId == nil)
                        
                        Button(action: {
                            timerManager.simulateCrash()
                        }) {
                            Text("Simulate Crash")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(timerManager.activeArticleId == nil ? Color.red.opacity(0.4) : Color.red)
                                .cornerRadius(8)
                        }
                        .disabled(timerManager.activeArticleId == nil)
                    }
                    
                    HStack(spacing: 10) {
                        Button(action: {
                            timerManager.simulateExternalDiskWrite(addedSeconds: 30.0)
                        }) {
                            Text("Ext. Disk +30s")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color(.systemGray5))
                                .cornerRadius(8)
                        }
                        .disabled(timerManager.activeArticleId == nil)
                        
                        Button(action: {
                            logger.clear()
                        }) {
                            Text("Clear Log View")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color(.systemGray5))
                                .cornerRadius(8)
                        }
                    }
                }
                .padding(.vertical, 6)
            }
            
            // Live Logs
            Section(header: Text("Synchronization Reasoning Logs (\(logger.logs.count))")) {
                if logger.logs.isEmpty {
                    Text("Empty log history. Start reading an article to trigger events.")
                        .font(.footnote)
                        .italic()
                        .foregroundColor(.secondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(logger.logs) { log in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(log.event)
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(eventColor(log.event).opacity(0.15))
                                    .foregroundColor(eventColor(log.event))
                                    .cornerRadius(4)
                                
                                Spacer()
                                
                                Text(formattedTime(log.timestamp))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            
                            HStack(spacing: 12) {
                                metricItem(label: "Memory", value: log.memoryValue)
                                metricItem(label: "Disk", value: log.diskValue)
                                metricItem(label: "Final", value: log.finalValue, highlight: true)
                            }
                            
                            Text(log.explanation)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(3)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
        .navigationTitle("Developer Debug")
        .listStyle(InsetGroupedListStyle())
    }
    
    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }
    
    private func lifecycleColor(_ state: String) -> Color {
        switch state {
        case "Active": return .green
        case "Inactive": return .orange
        case "Background": return .red
        default: return .gray
        }
    }
    
    private func eventColor(_ event: String) -> Color {
        switch event {
        case "Merge Synchronization": return .blue
        case "Session Started": return .green
        case "Session Ended": return .purple
        case "Simulated Crash", "Persistence Read Failure", "Persistence Write Failure": return .red
        case "Crash Recovery": return .teal
        case "Simulated External Disk Write": return .orange
        default: return .secondary
        }
    }
    
    private func metricItem(label: String, value: Double, highlight: Bool = false) -> some View {
        HStack(spacing: 3) {
            Text("\(label):")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
            Text(String(format: "%.1fs", value))
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(highlight ? .green : .primary)
        }
    }
}
