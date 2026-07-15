import Foundation

public struct Article: Identifiable, Codable, Equatable {
    public let id: UUID
    public let url: URL
    public let title: String
    public let dateAdded: Date
    public var readingTime: Double // in seconds
    public var lastSynced: Date
    
    public init(id: UUID = UUID(), url: URL, title: String, dateAdded: Date = Date(), readingTime: Double = 0, lastSynced: Date = Date()) {
        self.id = id
        self.url = url
        self.title = title
        self.dateAdded = dateAdded
        self.readingTime = readingTime
        self.lastSynced = lastSynced
    }
    
    // Helper to get domain string for clean UI presentation
    public var domain: String {
        return url.host ?? url.absoluteString
    }
    
    // Helper to format reading time in a human-readable format
    public var formattedReadingTime: String {
        let totalSeconds = Int(readingTime)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return String(format: "%dh %dm %ds", hours, minutes, seconds)
        } else if minutes > 0 {
            return String(format: "%dm %ds", minutes, seconds)
        } else {
            return String(format: "%ds", seconds)
        }
    }
}
