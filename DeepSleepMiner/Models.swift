import SwiftUI

// MARK: - Mineral Model

struct Mineral: Identifiable, Codable {
    let id: UUID
    let name: String
    let nameJP: String
    let formula: String
    let hardness: String
    let luster: String
    let crystalSystem: String
    let colorHex: String
    let glowHex: String
    let description: String
    let layer: DepthLayer
    let rarity: MineralRarity

    init(
        name: String, nameJP: String, formula: String,
        hardness: String, luster: String, crystalSystem: String,
        colorHex: String, glowHex: String,
        description: String, layer: DepthLayer, rarity: MineralRarity
    ) {
        self.id = UUID()
        self.name = name
        self.nameJP = nameJP
        self.formula = formula
        self.hardness = hardness
        self.luster = luster
        self.crystalSystem = crystalSystem
        self.colorHex = colorHex
        self.glowHex = glowHex
        self.description = description
        self.layer = layer
        self.rarity = rarity
    }

    var color: Color { Color(hex: colorHex) }
    var glowColor: Color { Color(hex: glowHex) }
}

enum DepthLayer: String, Codable, CaseIterable {
    case shallow = "浅層"
    case mid = "中層"
    case deep = "深層"
    case deepest = "最深部"

    var hoursRange: String {
        switch self {
        case .shallow: return "0–3時間"
        case .mid:     return "4–6時間"
        case .deep:    return "7–8時間"
        case .deepest: return "8時間以上"
        }
    }

    var depthKm: ClosedRange<Double> {
        switch self {
        case .shallow: return 0...2
        case .mid:     return 2...5
        case .deep:    return 5...8
        case .deepest: return 8...12
        }
    }
}

enum MineralRarity: String, Codable {
    case common = "一般"
    case uncommon = "珍しい"
    case rare = "希少"
    case legendary = "伝説"
}

// MARK: - Sleep Quality

enum SleepQuality: String, Codable, CaseIterable {
    case low = "塊状"
    case mid = "原石"
    case high = "自形結晶"

    var label: String { rawValue }
    var englishLabel: String {
        switch self {
        case .low:  return "Massive"
        case .mid:  return "Raw"
        case .high: return "Euhedral"
        }
    }
    var description: String {
        switch self {
        case .low:  return "内部に不純物が多く、ひび割れがある"
        case .mid:  return "一部欠けているが、結晶の形が見える"
        case .high: return "完璧な幾何学的形状、博物館級の標本"
        }
    }
}

// MARK: - Sleep Record

struct SleepRecord: Identifiable, Codable {
    let id: UUID
    let date: Date
    let hoursSlept: Double
    var quality: SleepQuality   // HealthKit取得後に手動補正可能
    var mineral: Mineral        // quality変更時に再生成
    var cleaningProgress: Double // 0.0 – 1.0
    var notes: String

    init(date: Date = Date(), hoursSlept: Double, quality: SleepQuality, mineral: Mineral) {
        self.id = UUID()
        self.date = date
        self.hoursSlept = hoursSlept
        self.quality = quality
        self.mineral = mineral
        self.cleaningProgress = quality == .high ? 1.0 : (quality == .mid ? 0.4 : 0.0)
        self.notes = ""
    }

    var depthLayer: DepthLayer {
        switch hoursSlept {
        case ..<3:   return .shallow
        case 3..<7:  return .mid
        case 7..<8:  return .deep
        default:     return .deepest
        }
    }

    var depthKm: Double {
        min(hoursSlept / 9.0 * 12.0, 12.0)
    }

    var hasFault: Bool {
        quality == .low || hoursSlept < 4
    }

    var strataThickness: Double {
        max(0.2, min(hoursSlept / 10.0, 1.0))
    }

    var formattedDate: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "MM/dd"
        return f.string(from: date)
    }

    var dayOfWeek: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "E"
        return f.string(from: date)
    }
}

// MARK: - Mineral Database

struct MineralDatabase {
    static let all: [DepthLayer: [Mineral]] = [
        .shallow: [
            Mineral(
                name: "Quartz", nameJP: "石英",
                formula: "SiO₂",
                hardness: "7", luster: "ガラス光沢", crystalSystem: "六方晶系",
                colorHex: "#8ab4c8", glowHex: "#4a7fa8",
                description: "地殻で最も豊富な鉱物。短い眠りでも形成される安定した結晶。透明から乳白色まで多様な外観を持つ。",
                layer: .shallow, rarity: .common
            ),
            Mineral(
                name: "Feldspar", nameJP: "長石",
                formula: "KAlSi₃O₈",
                hardness: "6–6.5", luster: "ガラス光沢", crystalSystem: "単斜晶系",
                colorHex: "#c8b4a8", glowHex: "#8a6a58",
                description: "造岩鉱物の代表格。眠りが浅く短い夜に多く見られる。劈開が二方向に発達する。",
                layer: .shallow, rarity: .common
            )
        ],
        .mid: [
            Mineral(
                name: "Fluorite", nameJP: "蛍石",
                formula: "CaF₂",
                hardness: "4", luster: "ガラス光沢", crystalSystem: "等軸晶系",
                colorHex: "#8a7ab8", glowHex: "#5a4a8a",
                description: "紫外線下で美しい蛍光を発する立方体の結晶。中程度の睡眠が生む均衡の産物。",
                layer: .mid, rarity: .uncommon
            ),
            Mineral(
                name: "Garnet", nameJP: "柘榴石",
                formula: "Fe₃Al₂(SiO₄)₃",
                hardness: "7–7.5", luster: "ガラス光沢", crystalSystem: "等軸晶系",
                colorHex: "#9a3a3a", glowHex: "#6a2020",
                description: "変成岩の指標鉱物。深紅の色彩は中層の圧力と温度の証。菱形十二面体が特徴的。",
                layer: .mid, rarity: .uncommon
            ),
            Mineral(
                name: "Pyrite", nameJP: "黄鉄鉱",
                formula: "FeS₂",
                hardness: "6–6.5", luster: "金属光沢", crystalSystem: "等軸晶系",
                colorHex: "#c8a830", glowHex: "#8a7020",
                description: "愚者の金とも呼ばれる硫化鉱物。完全な立方体結晶と金属光沢が魅力。条痕は緑黒色。",
                layer: .mid, rarity: .uncommon
            )
        ],
        .deep: [
            Mineral(
                name: "Kyanite", nameJP: "藍晶石",
                formula: "Al₂SiO₅",
                hardness: "5–7", luster: "ガラス光沢", crystalSystem: "三斜晶系",
                colorHex: "#4a80c8", glowHex: "#2a5090",
                description: "深部変成作用による珪酸塩鉱物。方向によって硬度が異なる異方性が特徴。青色の板状結晶が美しい。",
                layer: .deep, rarity: .rare
            ),
            Mineral(
                name: "Tourmaline", nameJP: "トルマリン",
                formula: "複合ホウ素珪酸塩",
                hardness: "7–7.5", luster: "ガラス光沢", crystalSystem: "六方晶系",
                colorHex: "#3a9a7a", glowHex: "#1a6a4a",
                description: "多彩な色を持つ環状珪酸塩。深い眠りが複雑な化学組成を可能にする。圧電性・焦電性を持つ。",
                layer: .deep, rarity: .rare
            ),
            Mineral(
                name: "Topaz", nameJP: "トパーズ",
                formula: "Al₂SiO₄(F,OH)₂",
                hardness: "8", luster: "ガラス光沢", crystalSystem: "斜方晶系",
                colorHex: "#c8c0a0", glowHex: "#8a8060",
                description: "高圧環境下で形成される珪酸塩。一方向の完全劈開を持つ。透明度は睡眠の質を映す。",
                layer: .deep, rarity: .rare
            )
        ],
        .deepest: [
            Mineral(
                name: "Diamond", nameJP: "ダイヤモンド",
                formula: "C",
                hardness: "10", luster: "金剛光沢", crystalSystem: "等軸晶系",
                colorHex: "#e8e8f0", glowHex: "#8080c0",
                description: "地球最深部、超高圧下でのみ形成される炭素の純粋な結晶。モース硬度の最高値10。完璧な睡眠の結晶化。",
                layer: .deepest, rarity: .legendary
            ),
            Mineral(
                name: "Jadeite", nameJP: "翡翠",
                formula: "NaAlSi₂O₆",
                hardness: "6.5–7", luster: "ガラス光沢", crystalSystem: "単斜晶系",
                colorHex: "#3a8a5a", glowHex: "#1a5a3a",
                description: "高圧・低温条件下で生まれる輝石の一種。東洋で最も珍重される宝石。深い緑は深睡眠の証。",
                layer: .deepest, rarity: .legendary
            )
        ]
    ]

    static func mineral(for hours: Double, quality: SleepQuality) -> Mineral {
        let layer: DepthLayer
        switch hours {
        case ..<3:   layer = .shallow
        case 3..<7:  layer = .mid
        case 7..<8:  layer = .deep
        default:     layer = .deepest
        }
        let pool = all[layer] ?? all[.mid]!
        return pool[Int.random(in: 0..<pool.count)]
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    static let dsBackground   = Color(hex: "#0d0b08")
    static let dsSurface      = Color(hex: "#13100d")
    static let dsSurface2     = Color(hex: "#1a1610")
    static let dsSurface3     = Color(hex: "#221d16")
    static let dsGold         = Color(hex: "#c8a96e")
    static let dsGoldDim      = Color(hex: "#8a6f45")
    static let dsStone        = Color(hex: "#7a7060")
    static let dsStoneLight   = Color(hex: "#a89880")
    static let dsText         = Color(hex: "#e8dcc8")
    static let dsTextDim      = Color(hex: "#9a8b78")
    static let dsTextMuted    = Color(hex: "#5a5248")
    static let dsBorder       = Color(hex: "#c8a96e").opacity(0.15)
    static let dsBorderDim    = Color(hex: "#c8a96e").opacity(0.08)
}
