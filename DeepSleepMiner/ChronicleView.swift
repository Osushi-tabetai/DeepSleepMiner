import SwiftUI

struct ChronicleView: View {
    @EnvironmentObject var state: AppState
    @State private var selectedRecord: SleepRecord?

    private var sortedRecords: [SleepRecord] {
        state.records.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("地層クロニクル")
                        .font(.custom("Georgia", size: 22))
                        .foregroundColor(.dsGold)
                    Text("睡眠の地質学的記録")
                        .font(.custom("Courier New", size: 9))
                        .kerning(1.8)
                        .foregroundColor(.dsTextMuted)
                }
                Spacer()
                ChronicleStats(records: state.records)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            // Legend
            StrataLegend()
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

            Rectangle()
                .fill(Color.dsBorderDim)
                .frame(height: 0.5)

            // Strata list
            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: []) {
                    ForEach(sortedRecords) { record in
                        StratumRow(record: record, isSelected: selectedRecord?.id == record.id)
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    selectedRecord = selectedRecord?.id == record.id ? nil : record
                                }
                            }

                        if record.id != sortedRecords.last?.id {
                            Rectangle()
                                .fill(Color.dsBorderDim)
                                .frame(height: 0.5)
                        }
                    }
                }
                .padding(.bottom, 100)
            }
        }
        .background(Color.dsBackground)
        .sheet(item: $selectedRecord) { record in
            RecordDetailSheet(record: record)
                .environmentObject(state)
        }
    }
}

// MARK: - Chronicle Stats

struct ChronicleStats: View {
    let records: [SleepRecord]

    var avgHours: Double {
        guard !records.isEmpty else { return 0 }
        return records.map(\.hoursSlept).reduce(0, +) / Double(records.count)
    }

    var streak: Int {
        let sorted = records.sorted { $0.date > $1.date }
        var count = 0
        let calendar = Calendar.current
        var checkDate = calendar.startOfDay(for: Date())
        for record in sorted {
            let recordDay = calendar.startOfDay(for: record.date)
            if recordDay == checkDate {
                count += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else { break }
        }
        return count
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 2) {
                Text(String(format: "%.1f", avgHours))
                    .font(.custom("Georgia", size: 20))
                    .foregroundColor(.dsText)
                    .monospacedDigit()
                Text("h avg")
                    .font(.custom("Courier New", size: 9))
                    .foregroundColor(.dsTextMuted)
                    .padding(.top, 2)
            }
            Text("\(streak)日連続採掘")
                .font(.custom("Courier New", size: 9))
                .kerning(0.8)
                .foregroundColor(.dsTextMuted)
        }
    }
}

// MARK: - Legend

struct StrataLegend: View {
    private let items: [(String, Color)] = [
        ("最深部", Color(hex: "#2a3a4a")),
        ("深層", Color(hex: "#1a2a38")),
        ("中層", Color(hex: "#1e2a28")),
        ("浅層", Color(hex: "#2a1e18"))
    ]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(items, id: \.0) { label, color in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(color)
                        .frame(width: 18, height: 9)
                        .overlay(
                            RoundedRectangle(cornerRadius: 1)
                                .stroke(Color.dsBorderDim, lineWidth: 0.5)
                        )
                    Text(label)
                        .font(.custom("Courier New", size: 8))
                        .kerning(0.8)
                        .foregroundColor(.dsTextMuted)
                }
            }
            Spacer()
            HStack(spacing: 5) {
                HStack(spacing: 2) {
                    ForEach(0..<4, id: \.self) { i in
                        Rectangle()
                            .fill(Color(hex: "#c84038").opacity(0.5))
                            .frame(width: 3, height: 6)
                        Rectangle()
                            .fill(Color.clear)
                            .frame(width: 2, height: 6)
                    }
                }
                .frame(width: 18, height: 6)
                Text("断層")
                    .font(.custom("Courier New", size: 8))
                    .kerning(0.8)
                    .foregroundColor(.dsTextMuted)
            }
        }
    }
}

// MARK: - Stratum Row

struct StratumRow: View {
    let record: SleepRecord
    let isSelected: Bool

    private var strataColor: Color {
        switch record.depthLayer {
        case .deepest: return Color(hex: "#2a3a4a")
        case .deep:    return Color(hex: "#1a2a38")
        case .mid:     return Color(hex: "#1e2a28")
        case .shallow: return Color(hex: "#2a1e18")
        }
    }

    private var barHeight: CGFloat {
        max(20, CGFloat(record.strataThickness) * 56)
    }

    var body: some View {
        HStack(spacing: 10) {
            // Date column
            VStack(alignment: .leading, spacing: 2) {
                Text(record.formattedDate)
                    .font(.custom("Courier New", size: 12))
                    .foregroundColor(.dsTextDim)
                    .monospacedDigit()
                Text(record.dayOfWeek)
                    .font(.custom("Courier New", size: 9))
                    .kerning(0.5)
                    .foregroundColor(.dsTextMuted)
            }
            .frame(width: 44, alignment: .leading)

            // Strata bar
            ZStack(alignment: .leading) {
                // Main bar
                RoundedRectangle(cornerRadius: 2)
                    .fill(strataColor)
                    .frame(height: barHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color.dsBorderDim, lineWidth: 0.5)
                    )

                // Stratification texture
                StrataTexture(height: barHeight)

                // Fault line
                if record.hasFault {
                    FaultLine()
                        .frame(height: barHeight)
                }

                // Gem dot
                HStack {
                    Spacer()
                    Circle()
                        .fill(record.mineral.color)
                        .frame(width: 9, height: 9)
                        .shadow(color: record.mineral.color.opacity(0.6), radius: 3)
                        .padding(.trailing, 8)
                }
            }
            .frame(maxWidth: .infinity)

            // Info column
            VStack(alignment: .trailing, spacing: 3) {
                Text(record.mineral.nameJP)
                    .font(.custom("Georgia", size: 11))
                    .foregroundColor(.dsTextDim)
                    .lineLimit(1)
                HStack(spacing: 3) {
                    Text(String(format: "%.1fh", record.hoursSlept))
                        .font(.custom("Courier New", size: 9))
                        .foregroundColor(.dsTextMuted)
                        .monospacedDigit()
                    Text("·")
                        .font(.custom("Courier New", size: 9))
                        .foregroundColor(.dsTextMuted.opacity(0.4))
                    Text(record.quality.rawValue)
                        .font(.custom("Courier New", size: 9))
                        .foregroundColor(.dsTextMuted)
                }
            }
            .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(isSelected ? Color.dsGold.opacity(0.04) : Color.clear)
        .contentShape(Rectangle())
    }
}

// MARK: - Strata Texture

struct StrataTexture: View {
    let height: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let lineCount = max(2, Int(size.height / 6))
            for i in 0..<lineCount {
                let y = size.height * CGFloat(i) / CGFloat(lineCount) + 3
                var path = Path()
                path.move(to: CGPoint(x: 4, y: y + CGFloat.random(in: -0.5...0.5)))
                path.addLine(to: CGPoint(x: size.width - 20, y: y + CGFloat.random(in: -0.5...0.5)))
                ctx.stroke(path, with: .color(Color.white.opacity(0.04)), lineWidth: 0.5)
            }
        }
        .frame(height: height)
    }
}

// MARK: - Fault Line

struct FaultLine: View {
    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                var path = Path()
                path.move(to: CGPoint(x: 0, y: size.height - 2))
                path.addLine(to: CGPoint(x: size.width - 20, y: size.height - 2))
                ctx.stroke(
                    path,
                    with: .color(Color(hex: "#c84038").opacity(0.5)),
                    style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])
                )
            }
        }
    }
}

// MARK: - Record Detail Sheet

struct RecordDetailSheet: View {
    let record: SleepRecord
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Gem preview
                    ZStack {
                        Color(hex: "#080605")
                        Circle()
                            .fill(record.mineral.glowColor)
                            .frame(width: 100, height: 100)
                            .blur(radius: 30)
                            .opacity(0.35)
                        GemView(mineral: record.mineral, quality: record.quality, size: 90)
                    }
                    .frame(height: 160)

                    SpecimenDataPanel(mineral: record.mineral)
                        .padding(.horizontal, 16)
                        .padding(.top, 16)

                    Text(record.mineral.description)
                        .font(.custom("Georgia", size: 13))
                        .italic()
                        .foregroundColor(.dsTextDim)
                        .lineSpacing(4)
                        .padding(20)

                    SleepStatsRow(record: record)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 32)
                }
            }
            .background(Color.dsBackground)
            .navigationTitle(record.mineral.nameJP)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") { dismiss() }
                        .foregroundColor(.dsGold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
