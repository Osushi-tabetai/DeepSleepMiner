import HealthKit
import SwiftUI
import Combine

class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()

    @Published var authorizationStatus: AuthStatus = .notDetermined
    @Published var isLoading = false
    @Published var errorMessage: String?

    enum AuthStatus {
        case notDetermined
        case authorized
        case denied
    }

    // HealthKitが利用可能か
    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    // MARK: - Authorization

    func requestAuthorization() async {
        guard isAvailable else {
            await MainActor.run { errorMessage = "このデバイスはHealthKitに対応していません" }
            return
        }
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        do {
            try await store.requestAuthorization(toShare: [], read: [sleepType])
            let status = store.authorizationStatus(for: sleepType)
            await MainActor.run {
                authorizationStatus = (status == .sharingAuthorized) ? .authorized : .denied
            }
        } catch {
            await MainActor.run {
                errorMessage = "ヘルスケアの認証に失敗しました: \(error.localizedDescription)"
                authorizationStatus = .denied
            }
        }
    }

    func checkAuthorizationStatus() {
        guard isAvailable else { return }
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        let status = store.authorizationStatus(for: sleepType)
        DispatchQueue.main.async {
            self.authorizationStatus = (status == .sharingAuthorized) ? .authorized : .notDetermined
        }
    }

    // MARK: - Fetch Sleep Data

    /// 指定日数分の睡眠セッションを取得してSleepSessionのリストで返す
    func fetchSleepSessions(days: Int = 30) async -> [SleepSession] {
        guard isAvailable else { return [] }
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -days, to: Date())!
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                guard let samples = samples as? [HKCategorySample], error == nil else {
                    continuation.resume(returning: [])
                    return
                }
                let sessions = Self.groupIntoSessions(samples: samples)
                continuation.resume(returning: sessions)
            }
            store.execute(query)
        }
    }

    // MARK: - Group samples into nightly sessions

    /// HKCategorySampleを「一晩のセッション」単位にグループ化
    static func groupIntoSessions(samples: [HKCategorySample]) -> [SleepSession] {
        // InBed / Asleep どちらも合算して「一晩」を構成
        let relevant = samples.filter { sample in
            let v = HKCategoryValueSleepAnalysis(rawValue: sample.value)
            // iOS 16以降: asleepCore/Deep/REM/Unspecified も含める
            switch v {
            case .inBed, .asleepUnspecified: return true
            default:
                if #available(iOS 16.0, *) {
                    return v == .asleepCore || v == .asleepDeep || v == .asleepREM
                }
                return false
            }
        }

        // 日付でグループ化（「起床日」を基準に同じ夜を束ねる）
        var groups: [String: [HKCategorySample]] = [:]
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"

        for sample in relevant {
            // 正午以前に終わる → その日の朝起床 → キーはその日
            // 正午以降に終わる → その日の夜 → キーは翌日
            let endHour = Calendar.current.component(.hour, from: sample.endDate)
            let keyDate: Date
            if endHour < 12 {
                keyDate = sample.endDate
            } else {
                keyDate = Calendar.current.date(byAdding: .day, value: 1, to: sample.endDate)!
            }
            let key = fmt.string(from: keyDate)
            groups[key, default: []].append(sample)
        }

        var sessions: [SleepSession] = []
        for (_, daysamples) in groups {
            guard !daysamples.isEmpty else { continue }
            let start = daysamples.map(\.startDate).min()!
            let end   = daysamples.map(\.endDate).max()!
            let totalSec = daysamples.map { $0.endDate.timeIntervalSince($0.startDate) }.reduce(0, +)
            let hours = totalSec / 3600.0

            // DeepSleep比率でqualityを判定（iOS 16+）
            let deepQuality = Self.qualityFrom(samples: daysamples)

            sessions.append(SleepSession(startDate: start, endDate: end, totalHours: hours, quality: deepQuality))
        }

        return sessions.sorted { $0.endDate > $1.endDate }
    }

    private static func qualityFrom(samples: [HKCategorySample]) -> SleepQuality {
        guard #available(iOS 16.0, *) else {
            // iOS 16未満はInBed割合で判定
            let inBedSec = samples
                .filter { $0.value == HKCategoryValueSleepAnalysis.inBed.rawValue }
                .map { $0.endDate.timeIntervalSince($0.startDate) }.reduce(0, +)
            let totalSec = samples
                .map { $0.endDate.timeIntervalSince($0.startDate) }.reduce(0, +)
            guard totalSec > 0 else { return .mid }
            let ratio = inBedSec / totalSec
            if ratio < 0.3 { return .high }
            if ratio < 0.6 { return .mid }
            return .low
        }

        // iOS 16+: Deep/REM比率で判定
        let deepSec = samples
            .filter {
                $0.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                $0.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue
            }
            .map { $0.endDate.timeIntervalSince($0.startDate) }.reduce(0, +)

        let totalSec = samples
            .filter { $0.value != HKCategoryValueSleepAnalysis.inBed.rawValue }
            .map { $0.endDate.timeIntervalSince($0.startDate) }.reduce(0, +)

        guard totalSec > 0 else { return .mid }
        let ratio = deepSec / totalSec

        if ratio >= 0.3 { return .high }
        if ratio >= 0.15 { return .mid }
        return .low
    }
}

// MARK: - SleepSession (HealthKit raw data → app model変換の中間)

struct SleepSession: Identifiable {
    let id = UUID()
    let startDate: Date
    let endDate: Date
    let totalHours: Double
    let quality: SleepQuality

    var wakeDate: Date { endDate }
}
