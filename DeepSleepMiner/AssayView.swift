import SwiftUI

struct AssayView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            DSHeader(title: "鑑定・クリーニング", subtitle: "採掘標本の詳細確認")

            if let record = state.currentRecord {
                ScrollView {
                    VStack(spacing: 0) {
                        // Date badge
                        HStack {
                            Text(recordDateString(record.date))
                                .font(.custom("Courier New", size: 10))
                                .kerning(2)
                                .foregroundColor(.dsTextMuted)
                            Spacer()
                            RarityBadge(rarity: record.mineral.rarity)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .padding(.bottom, 12)

                        // Gem showcase
                        GemShowcaseCard(record: record)
                            .padding(.horizontal, 16)

                        // Specimen data
                        SpecimenDataPanel(mineral: record.mineral)
                            .padding(.horizontal, 16)
                            .padding(.top, 12)

                        // Description
                        Text(record.mineral.description)
                            .font(.custom("Georgia", size: 13))
                            .italic()
                            .foregroundColor(.dsTextDim)
                            .lineSpacing(4)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 14)

                        // Cleaning (for low/mid quality)
                        if record.quality != .high {
                            CleaningPanel(record: record)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 8)
                        }

                        // Sleep stats
                        SleepStatsRow(record: record)
                            .padding(.horizontal, 16)
                            .padding(.top, 4)

                        // Actions
                        HStack(spacing: 10) {
                            ActionButton(title: "新たな掘削へ") {
                                state.selectedTab = .drill
                            }
                            ActionButton(title: "地層を見る") {
                                state.selectedTab = .chronicle
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                        .padding(.bottom, 100)
                    }
                }
            } else {
                EmptyAssayView()
            }
        }
        .background(Color.dsBackground)
    }

    func recordDateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy.MM.dd  採掘記録"
        return f.string(from: date)
    }
}

// MARK: - Gem Showcase Card

struct GemShowcaseCard: View {
    let record: SleepRecord
    @EnvironmentObject var state: AppState
    @State private var rotation: Double = 0
    @State private var glowPulse: Bool = false

    var body: some View {
        ZStack {
            // Dark background
            Color(hex: "#080605")

            // Glow
            Circle()
                .fill(record.mineral.glowColor)
                .frame(width: 130, height: 130)
                .blur(radius: 35)
                .opacity(glowPulse ? 0.45 : 0.25)
                .animation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true), value: glowPulse)

            // Main gem
            GemView(mineral: record.mineral, quality: record.quality, size: 120)
                .rotationEffect(.degrees(rotation))
                .animation(.easeInOut(duration: 0.4), value: rotation)
                .offset(y: glowPulse ? -3 : 0)
                .animation(.easeInOut(duration: 3).repeatForever(autoreverses: true), value: glowPulse)

            // Tap hint
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text("タップで回転")
                        .font(.custom("Courier New", size: 8))
                        .kerning(1.2)
                        .foregroundColor(Color.dsTextMuted.opacity(0.5))
                        .padding(8)
                }
            }
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.dsBorder, lineWidth: 0.5)
        )
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) {
                rotation += 45
            }
        }
        .onAppear { glowPulse = true }
    }
}

// MARK: - Specimen Data Panel

struct SpecimenDataPanel: View {
    let mineral: Mineral

    private let fields: [(String, KeyPath<Mineral, String>)] = [
        ("名称", \.name),
        ("化学式", \.formula),
        ("モース硬度", \.hardness),
        ("光沢", \.luster),
        ("晶系", \.crystalSystem)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Title row
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(mineral.nameJP)
                        .font(.custom("Georgia", size: 22))
                        .foregroundColor(.dsGold)
                    Text(mineral.name)
                        .font(.custom("Georgia", size: 13))
                        .italic()
                        .foregroundColor(.dsTextMuted)
                }
                Spacer()
                LayerBadge(layer: mineral.layer)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Divider().background(Color.dsBorderDim)

            // Stats grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 0) {
                StatCell(value: mineral.hardness, key: "硬度")
                StatCell(value: mineral.luster, key: "光沢")
                StatCell(value: mineral.crystalSystem, key: "晶系")
            }

            Divider().background(Color.dsBorderDim)

            HStack {
                Text(mineral.formula)
                    .font(.custom("Courier New", size: 12))
                    .kerning(0.5)
                    .foregroundColor(.dsTextDim)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                Spacer()
            }
        }
        .background(Color.dsSurface)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.dsBorder, lineWidth: 0.5)
        )
        .cornerRadius(4)
    }
}

struct StatCell: View {
    let value: String
    let key: String

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.custom("Georgia", size: 14))
                .foregroundColor(.dsText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(key)
                .font(.custom("Courier New", size: 8))
                .kerning(1.2)
                .foregroundColor(.dsTextMuted)
                .textCase(.uppercase)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.dsSurface2)
    }
}

struct LayerBadge: View {
    let layer: DepthLayer
    var color: Color {
        switch layer {
        case .shallow: return Color(hex: "#8a7060")
        case .mid:     return Color(hex: "#4a7fa8")
        case .deep:    return Color(hex: "#7a5a9a")
        case .deepest: return Color(hex: "#c8a96e")
        }
    }
    var body: some View {
        VStack(spacing: 2) {
            Text(layer.rawValue)
                .font(.custom("Courier New", size: 9))
                .kerning(1)
                .foregroundColor(color)
            Text(layer.hoursRange)
                .font(.custom("Courier New", size: 8))
                .kerning(0.5)
                .foregroundColor(color.opacity(0.6))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .overlay(
            RoundedRectangle(cornerRadius: 2)
                .stroke(color.opacity(0.4), lineWidth: 0.5)
        )
    }
}

// MARK: - Cleaning Panel

struct CleaningPanel: View {
    let record: SleepRecord
    @EnvironmentObject var state: AppState

    @State private var isDragging = false
    @GestureState private var dragX: CGFloat = 0

    private var progress: Double { record.cleaningProgress }
    private var isComplete: Bool { progress >= 1.0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("クリーニング")
                    .font(.custom("Courier New", size: 10))
                    .kerning(1.5)
                    .textCase(.uppercase)
                    .foregroundColor(.dsTextMuted)
                Spacer()
                Text(isComplete ? "完了" : "\(Int(progress * 100))%")
                    .font(.custom("Courier New", size: 10))
                    .kerning(1)
                    .foregroundColor(isComplete ? .dsGold : .dsTextMuted)
            }

            // Draggable bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Track
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.dsSurface3)
                        .frame(height: 6)

                    // Fill
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isComplete ? Color.dsGold : Color(hex: "#3d8a7a"))
                        .frame(width: geo.size.width * progress, height: 6)
                        .animation(.spring(), value: progress)

                    // Thumb
                    if !isComplete {
                        Circle()
                            .fill(Color.dsGold)
                            .frame(width: 18, height: 18)
                            .offset(x: geo.size.width * progress - 9)
                            .shadow(color: .dsGold.opacity(0.4), radius: 4)
                    }
                }
                .frame(height: 18)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let newProgress = max(record.cleaningProgress,
                                min(1.0, value.location.x / geo.size.width))
                            state.updateCleaningProgress(newProgress, for: record.id)
                        }
                )
            }
            .frame(height: 18)

            // Status text
            Text(cleaningStatusText)
                .font(.custom("Georgia", size: 12))
                .italic()
                .foregroundColor(.dsTextDim)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.dsSurface2)
        .overlay(
            RoundedRectangle(cornerRadius: 3)
                .stroke(Color.dsBorderDim, lineWidth: 0.5)
        )
        .cornerRadius(3)
    }

    var cleaningStatusText: String {
        if isComplete { return "標本が輝きを取り戻した" }
        if progress > 0.7 { return "もう少し..." }
        if progress > 0.3 { return "汚れが落ちてきた" }
        return "スワイプして泥を落とす"
    }
}

// MARK: - Sleep Stats Row

struct SleepStatsRow: View {
    let record: SleepRecord

    var body: some View {
        HStack(spacing: 0) {
            SleepStatItem(value: String(format: "%.1f", record.hoursSlept), unit: "時間", label: "睡眠時間")
            Divider().background(Color.dsBorderDim)
            SleepStatItem(value: String(format: "%.1f", record.depthKm), unit: "km", label: "掘削深度")
            Divider().background(Color.dsBorderDim)
            SleepStatItem(value: record.quality.rawValue, unit: "", label: "結晶度")
        }
        .frame(height: 56)
        .background(Color.dsSurface)
        .overlay(
            RoundedRectangle(cornerRadius: 3)
                .stroke(Color.dsBorderDim, lineWidth: 0.5)
        )
        .cornerRadius(3)
    }
}

struct SleepStatItem: View {
    let value: String
    let unit: String
    let label: String

    var body: some View {
        VStack(spacing: 3) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.custom("Georgia", size: 18))
                    .foregroundColor(.dsText)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.custom("Courier New", size: 9))
                        .foregroundColor(.dsTextMuted)
                }
            }
            Text(label)
                .font(.custom("Courier New", size: 8))
                .kerning(1)
                .foregroundColor(.dsTextMuted)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Action Button

struct ActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.custom("Courier New", size: 10))
                .kerning(1)
                .foregroundColor(.dsTextDim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.dsSurface2)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(Color.dsBorderDim, lineWidth: 0.5)
                )
                .cornerRadius(2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty State

struct EmptyAssayView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            GemIcon(isActive: false)
                .frame(width: 48, height: 48)
                .foregroundColor(.dsTextMuted)

            Text("まだ標本がありません")
                .font(.custom("Georgia", size: 16))
                .foregroundColor(.dsTextMuted)

            Text("掘削タブから睡眠を記録してください")
                .font(.custom("Courier New", size: 11))
                .kerning(0.5)
                .foregroundColor(.dsTextMuted.opacity(0.6))

            Button {
                state.selectedTab = .drill
            } label: {
                Text("掘削画面へ")
                    .font(.custom("Courier New", size: 11))
                    .kerning(1)
                    .foregroundColor(.dsGold)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color.dsGoldDim, lineWidth: 0.5)
                    )
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - RarityBadge

struct RarityBadge: View {
    let rarity: MineralRarity
    var color: Color {
        switch rarity {
        case .common:    return .dsStone
        case .uncommon:  return Color(hex: "#4a7fa8")
        case .rare:      return Color(hex: "#7a5a9a")
        case .legendary: return .dsGold
        }
    }
    var body: some View {
        Text(rarity.rawValue)
            .font(.custom("Courier New", size: 8))
            .kerning(1)
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .overlay(
                RoundedRectangle(cornerRadius: 2)
                    .stroke(color.opacity(0.4), lineWidth: 0.5)
            )
    }
}
