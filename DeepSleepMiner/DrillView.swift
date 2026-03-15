import SwiftUI
import HealthKit

// MARK: - 「今夜」タブ：HealthKit同期 & 最新標本

struct DrillView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            DrillHeader()

            ScrollView {
                VStack(spacing: 16) {
                    HealthSyncCard()
                        .padding(.horizontal, 16)
                        .padding(.top, 16)

                    if let record = state.currentRecord {
                        LatestRecordCard(record: record)
                            .padding(.horizontal, 16)
                    } else if !state.isLoadingHealth {
                        NoRecordCard()
                            .padding(.horizontal, 16)
                    }

                    TonightForecastCard()
                        .padding(.horizontal, 16)

                    Spacer(minLength: 100)
                }
            }
        }
        .background(Color.dsBackground)
        .task {
            if state.healthKit.authorizationStatus == .authorized {
                await state.syncWithHealthKit()
            }
        }
    }
}

// MARK: - Header

struct DrillHeader: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Deep Sleep Miner")
                        .font(.custom("Georgia", size: 22))
                        .foregroundColor(.dsGold)
                    Text("地質学的睡眠記録")
                        .font(.custom("Courier New", size: 9))
                        .kerning(2)
                        .foregroundColor(.dsTextMuted)
                }
                Spacer()
                GemLogoMark()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)
            Rectangle().fill(Color.dsBorderDim).frame(height: 0.5)
        }
    }
}

struct GemLogoMark: View {
    var body: some View {
        Canvas { ctx, size in
            let cx = size.width / 2, cy = size.height / 2, r: CGFloat = 13
            var gem = Path()
            gem.move(to: CGPoint(x: cx, y: cy - r))
            gem.addLine(to: CGPoint(x: cx + r * 0.7, y: cy - r * 0.3))
            gem.addLine(to: CGPoint(x: cx + r * 0.7, y: cy + r * 0.3))
            gem.addLine(to: CGPoint(x: cx, y: cy + r))
            gem.addLine(to: CGPoint(x: cx - r * 0.7, y: cy + r * 0.3))
            gem.addLine(to: CGPoint(x: cx - r * 0.7, y: cy - r * 0.3))
            gem.closeSubpath()
            ctx.stroke(gem, with: .color(Color.dsGold.opacity(0.7)), lineWidth: 1)
            var v = Path(); v.move(to: CGPoint(x: cx, y: cy - r)); v.addLine(to: CGPoint(x: cx, y: cy + r))
            ctx.stroke(v, with: .color(Color.dsGold.opacity(0.25)), lineWidth: 0.5)
        }
        .frame(width: 32, height: 32)
    }
}

// MARK: - HealthKit Sync Card

struct HealthSyncCard: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "heart.fill")
                    .font(.system(size: 11))
                    .foregroundColor(Color(hex: "#e05070"))
                Text("ヘルスケア連動")
                    .font(.custom("Courier New", size: 10))
                    .kerning(1.5)
                    .foregroundColor(.dsTextMuted)
                Spacer()
                Text(state.lastSyncText)
                    .font(.custom("Courier New", size: 9))
                    .kerning(0.8)
                    .foregroundColor(.dsTextMuted.opacity(0.6))
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider().background(Color.dsBorderDim)

            Group {
                if state.isLoadingHealth {
                    LoadingRow()
                } else if let err = state.healthError {
                    ErrorRow(message: err)
                } else if state.healthKit.authorizationStatus != .authorized {
                    AuthRequestRow()
                } else {
                    SyncedRow()
                }
            }
        }
        .background(Color.dsSurface)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.dsBorder, lineWidth: 0.5))
        .cornerRadius(4)
    }
}

struct LoadingRow: View {
    @State private var dots = 0
    @State private var timerActive = false
    var body: some View {
        HStack(spacing: 10) {
            ProgressView().tint(.dsGold).scaleEffect(0.8)
            Text("睡眠データを取得中" + String(repeating: ".", count: dots))
                .font(.custom("Georgia", size: 13))
                .foregroundColor(.dsTextDim)
            Spacer()
        }
        .padding(14)
        .onAppear {
            timerActive = true
            startDots()
        }
    }
    func startDots() {
        guard timerActive else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            dots = (dots + 1) % 4
            startDots()
        }
    }
}

struct ErrorRow: View {
    let message: String
    @EnvironmentObject var state: AppState
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(message)
                .font(.custom("Georgia", size: 12))
                .italic()
                .foregroundColor(Color(hex: "#c85050"))
                .lineSpacing(3)
            Button { Task { await state.syncWithHealthKit() } } label: {
                Text("再試行")
                    .font(.custom("Courier New", size: 10))
                    .kerning(1)
                    .foregroundColor(.dsGold)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color.dsGoldDim, lineWidth: 0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
    }
}

struct AuthRequestRow: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ヘルスケアの睡眠データと連動して、睡眠時間・深度から自動的に鉱物を生成します。")
                .font(.custom("Georgia", size: 13))
                .italic()
                .foregroundColor(.dsTextDim)
                .lineSpacing(4)
            Button { Task { await state.syncWithHealthKit() } } label: {
                HStack(spacing: 8) {
                    Image(systemName: "heart.fill").font(.system(size: 11)).foregroundColor(Color(hex: "#e05070"))
                    Text("ヘルスケアと連動する")
                        .font(.custom("Courier New", size: 11)).kerning(1).foregroundColor(.dsGold)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .background(Color.dsGold.opacity(0.07))
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color.dsGoldDim, lineWidth: 0.5))
                .cornerRadius(2)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
    }
}

struct SyncedRow: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(state.records.count)日分の記録を取得済み")
                    .font(.custom("Georgia", size: 13)).foregroundColor(.dsTextDim)
                Text("就寝するとヘルスケアが自動記録します")
                    .font(.custom("Courier New", size: 9)).kerning(0.8).foregroundColor(.dsTextMuted)
            }
            Spacer()
            Button { Task { await state.syncWithHealthKit() } } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13)).foregroundColor(.dsGoldDim)
                    .padding(8).background(Color.dsSurface2).clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
    }
}

// MARK: - Latest Record Card

struct LatestRecordCard: View {
    let record: SleepRecord
    @EnvironmentObject var state: AppState

    private var isToday: Bool { Calendar.current.isDateInToday(record.date) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(isToday ? "本日の採掘標本" : "直近の採掘標本")
                    .font(.custom("Courier New", size: 10)).kerning(1.5).foregroundColor(.dsTextMuted)
                Spacer()
                Text(record.formattedDate)
                    .font(.custom("Courier New", size: 10)).kerning(1).foregroundColor(.dsTextMuted.opacity(0.7))
            }
            .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 10)

            Divider().background(Color.dsBorderDim)

            HStack(spacing: 16) {
                ZStack {
                    Circle().fill(record.mineral.glowColor.opacity(0.15)).frame(width: 72, height: 72)
                    GemView(mineral: record.mineral, quality: record.quality, size: 56)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(record.mineral.nameJP)
                        .font(.custom("Georgia", size: 20)).foregroundColor(.dsGold)
                    Text(record.mineral.name)
                        .font(.custom("Georgia", size: 12)).italic().foregroundColor(.dsTextMuted)
                    HStack(spacing: 8) {
                        SleepPill(value: String(format: "%.1fh", record.hoursSlept), icon: "moon.fill")
                        SleepPill(value: record.quality.rawValue, icon: "sparkles")
                    }
                }
                Spacer()
            }
            .padding(14)

            Divider().background(Color.dsBorderDim)

            Button { state.selectedTab = .assay } label: {
                HStack {
                    Text("標本を鑑定する")
                        .font(.custom("Courier New", size: 10)).kerning(1.2).foregroundColor(.dsGold)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 10)).foregroundColor(.dsGoldDim)
                }
                .padding(.horizontal, 14).padding(.vertical, 11)
            }
            .buttonStyle(.plain)
        }
        .background(Color.dsSurface)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.dsBorder, lineWidth: 0.5))
        .cornerRadius(4)
    }
}

struct SleepPill: View {
    let value: String
    let icon: String
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 8)).foregroundColor(.dsTextMuted)
            Text(value).font(.custom("Courier New", size: 9)).kerning(0.5).foregroundColor(.dsTextDim)
        }
        .padding(.horizontal, 7).padding(.vertical, 4)
        .background(Color.dsSurface3)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.dsBorderDim, lineWidth: 0.5))
        .cornerRadius(10)
    }
}

struct NoRecordCard: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "moon.zzz").font(.system(size: 24)).foregroundColor(.dsTextMuted.opacity(0.4))
            VStack(alignment: .leading, spacing: 4) {
                Text("今夜の掘削データはまだありません")
                    .font(.custom("Georgia", size: 14)).foregroundColor(.dsTextDim)
                Text("就寝するとヘルスケアが自動記録します")
                    .font(.custom("Courier New", size: 9)).kerning(0.8).foregroundColor(.dsTextMuted)
            }
            Spacer()
        }
        .padding(16)
        .background(Color.dsSurface)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.dsBorderDim, lineWidth: 0.5))
        .cornerRadius(4)
    }
}

// MARK: - Tonight Forecast (Mineral Guide)

struct TonightForecastCard: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("鉱物出現ガイド")
                    .font(.custom("Courier New", size: 10)).kerning(1.5).foregroundColor(.dsTextMuted)
                Spacer()
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            Divider().background(Color.dsBorderDim)
            ForEach(DepthLayer.allCases, id: \.self) { layer in
                LayerGuideRow(layer: layer)
                if layer != .deepest {
                    Divider().background(Color.dsBorderDim).padding(.leading, 14)
                }
            }
        }
        .background(Color.dsSurface)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.dsBorderDim, lineWidth: 0.5))
        .cornerRadius(4)
    }
}

struct LayerGuideRow: View {
    let layer: DepthLayer
    private var minerals: [Mineral] { MineralDatabase.all[layer] ?? [] }
    private var layerColor: Color {
        switch layer {
        case .shallow: return Color(hex: "#8a7060")
        case .mid:     return Color(hex: "#4a7fa8")
        case .deep:    return Color(hex: "#7a5a9a")
        case .deepest: return Color(hex: "#c8a96e")
        }
    }
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(layer.rawValue).font(.custom("Courier New", size: 9)).kerning(1).foregroundColor(layerColor)
                Text(layer.hoursRange).font(.custom("Courier New", size: 8)).kerning(0.5).foregroundColor(layerColor.opacity(0.6))
            }
            .frame(width: 52, alignment: .leading)
            HStack(spacing: 8) {
                ForEach(minerals) { mineral in
                    HStack(spacing: 4) {
                        Circle().fill(mineral.color).frame(width: 7, height: 7)
                            .shadow(color: mineral.color.opacity(0.5), radius: 2)
                        Text(mineral.nameJP).font(.custom("Georgia", size: 11)).foregroundColor(.dsTextDim)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }
}
