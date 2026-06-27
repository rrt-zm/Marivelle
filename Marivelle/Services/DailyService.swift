import Foundation

struct DailyService {
    let content: ContentLibrary

    func dateKey(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    func dailyLevel(for date: Date = Date()) -> LevelDefinition {
        let key = dateKey(for: date)
        var hash: UInt64 = 1469598103934665603
        for byte in key.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        let index = Int(hash % UInt64(max(1, content.allLevels.count)))
        return content.allLevels[index]
    }
}
