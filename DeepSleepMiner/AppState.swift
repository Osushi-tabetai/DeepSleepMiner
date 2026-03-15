import SwiftUI
import Combine

@MainActor
class AppState: ObservableObject {
    @Published var records: [SleepRecord] = []
    @Published var selectedTab: Tab = .drill
    @Published var isLoadingHealth = false
    @Published var healthError: String?
    @Published var lastSyncDate: Date?

    // 鑑定画面の対象レコード
    @Published var currentRecord: SleepRecord?

    let healthKit = HealthKitManager()

    enum Tab: String, CaseIterable {
        case drill     = "今夜"
        case assay     = "鑑定"
        case chronicle = "地層"
    }

    init() {
        loadRecords()
        currentRecord = records.first
        healthKit.checkAuthorizationStatus()
    }

    // MARK: - HealthKit Sync

    func syncWithHealthKit() async {
        isLoadingHealth = true
        healthError = nil

        if healthKit.authorizationStatus != .authorized {
            await healthKit.requestAuthorization()
        }

        guard healthKit.authorizationStatus == .authorized else {
            healthError = "ヘルスケアへのアクセスが許可されていません。\n設定 > プライバシーとセキュリティ > ヘルスケア から許可してください。"
            isLoadingHealth = false
            return
        }

        let sessions = await healthKit.fetchSleepSessions(days: 30)
        mergeSessionsIntoRecords(sessions)
        lastSyncDate = Date()
        isLoadingHealth = false
    }

    private func mergeSessionsIntoRecords(_ sessions: [SleepSession]) {
        let calendar = Calendar.current
        var added = false

        for session in sessions {
            let alreadyExists = records.contains { record in
                calendar.isDate(record.date, inSameDayAs: session.wakeDate)
            }
            guard !alreadyExists, session.totalHours >= 0.5 else { continue }

            let mineral = MineralDatabase.mineral(for: session.totalHours, quality: session.quality)
            var record = SleepRecord(
                date: session.wakeDate,
                hoursSlept: session.totalHours,
                quality: session.quality,
                mineral: mineral
            )
            record.cleaningProgress = session.quality == .high ? 1.0 :
                                      session.quality == .mid  ? 0.4 : 0.0
            records.append(record)
            added = true
        }

        if added {
            records.sort { $0.date > $1.date }
            currentRecord = records.first
            saveRecords()
        }
    }

    // MARK: - Quality Override

    func overrideQuality(_ quality: SleepQuality, for recordID: UUID) {
        guard let idx = records.firstIndex(where: { $0.id == recordID }) else { return }
        let hours = records[idx].hoursSlept
        records[idx].quality = quality
        records[idx].mineral = MineralDatabase.mineral(for: hours, quality: quality)
        records[idx].cleaningProgress = quality == .high ? 1.0 : (quality == .mid ? 0.4 : 0.0)
        if currentRecord?.id == recordID { currentRecord = records[idx] }
        saveRecords()
    }

    // MARK: - Cleaning

    func updateCleaningProgress(_ progress: Double, for recordID: UUID) {
        guard let idx = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[idx].cleaningProgress = min(1.0, progress)
        if currentRecord?.id == recordID { currentRecord = records[idx] }
        saveRecords()
    }

    // MARK: - Persistence

    private let recordsKey = "dsm_records_v2"

    func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: recordsKey)
        }
    }

    func loadRecords() {
        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let decoded = try? JSONDecoder().decode([SleepRecord].self, from: data) {
            records = decoded
        }
    }

    // MARK: - Helpers

    var todayRecord: SleepRecord? {
        records.first { Calendar.current.isDateInToday($0.date) }
    }

    var lastSyncText: String {
        guard let d = lastSyncDate else { return "未同期" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ja_JP")
        fmt.dateFormat = "HH:mm 同期"
        return fmt.string(from: d)
    }
}
