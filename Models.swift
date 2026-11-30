import Foundation
import SwiftUI
import Combine

// MARK: - Training Steps
struct TrainingStep: Identifiable {
    let id = UUID()
    let number: Int
    let name: String
    let duration: Int = 60
}

let allSteps: [TrainingStep] = [
    TrainingStep(number: 1, name: "いういうトレーニング"),
    TrainingStep(number: 2, name: "おうおうトレーニング"),
    TrainingStep(number: 3, name: "ベロ回し"),
    TrainingStep(number: 4, name: "アヒル口正面首伸ばし"),
    TrainingStep(number: 5, name: "アヒル口右首伸ばし"),
    TrainingStep(number: 6, name: "アヒル口左首伸ばし"),
    TrainingStep(number: 7, name: "顎ライン首ライン摘み"),
    TrainingStep(number: 8, name: "ほほ猫の手グリグリ"),
    TrainingStep(number: 9, name: "両手回し"),
]

// MARK: - Records Store
class RecordsStore: ObservableObject {
    @Published var completedDates: Set<String> = []
    
    private let key = "flowface_completed_dates"
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    
    init() { load() }
    
    func todayString() -> String { dateFormatter.string(from: Date()) }
    
    func recordToday() {
        completedDates.insert(todayString())
        save()
    }
    
    func isDone(date: Date) -> Bool {
        completedDates.contains(dateFormatter.string(from: date))
    }
    
    var currentStreak: Int {
        var streak = 0
        var date = Date()
        let cal = Calendar.current
        while true {
            if completedDates.contains(dateFormatter.string(from: date)) {
                streak += 1
                date = cal.date(byAdding: .day, value: -1, to: date)!
            } else { break }
        }
        return streak
    }
    
    var bestStreak: Int {
        let sorted = completedDates.sorted()
        guard !sorted.isEmpty else { return 0 }
        var best = 1, cur = 1
        for i in 1..<sorted.count {
            let prev = dateFormatter.date(from: sorted[i-1])!
            let curr = dateFormatter.date(from: sorted[i])!
            let diff = Calendar.current.dateComponents([.day], from: prev, to: curr).day ?? 0
            if diff == 1 { cur += 1; best = max(best, cur) } else { cur = 1 }
        }
        return best
    }
    
    var totalDays: Int { completedDates.count }
    
    private func save() {
        UserDefaults.standard.set(Array(completedDates), forKey: key)
    }
    private func load() {
        let arr = UserDefaults.standard.stringArray(forKey: key) ?? []
        completedDates = Set(arr)
    }
}
