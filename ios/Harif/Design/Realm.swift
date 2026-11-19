import SwiftUI

/// The five worlds of the app. Each has its own colours, so a glance at the
/// screen tells which one you are in.
enum Realm: String, CaseIterable, Codable, Identifiable {
    case english, chabad, history, math, wit

    var id: String { rawValue }

    var name: String {
        switch self {
        case .english: "אנגלית"
        case .chabad: "חב״ד וחסידות"
        case .history: "היסטוריה"
        case .math: "מתמטיקה"
        case .wit: "חידוד"
        }
    }

    var symbol: String {
        switch self {
        case .english: "bubble.left.and.text.bubble.right.fill"
        case .chabad: "flame.fill"
        case .history: "globe.europe.africa.fill"
        case .math: "function"
        case .wit: "bolt.fill"
        }
    }

    /// Deep, middle and bright tones, in that order.
    var tones: [Color] {
        switch self {
        case .english: [Color(hex: 0x1E1B6B), Color(hex: 0x5B4BE0), Color(hex: 0x9F8CFF)]
        case .chabad: [Color(hex: 0x5A1E0B), Color(hex: 0xD9731A), Color(hex: 0xFFC56B)]
        case .history: [Color(hex: 0x053B46), Color(hex: 0x0E9AA7), Color(hex: 0x7CE7DA)]
        case .math: [Color(hex: 0x5C0B3A), Color(hex: 0xE23B7A), Color(hex: 0xFFA1B8)]
        case .wit: [Color(hex: 0x0B4A2A), Color(hex: 0x1FB86A), Color(hex: 0xC6F36B)]
        }
    }

    var tint: Color { tones[1] }

    var gradient: LinearGradient {
        LinearGradient(colors: [tones[1], tones[0]], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

enum Palette {
    /// The colours of the home screen: a night sky that is not any one realm.
    static let night: [Color] = [Color(hex: 0x0B0A2A), Color(hex: 0x3A1D8A), Color(hex: 0xE0568F)]
    static let ink = Color(hex: 0x0A0920)
    /// The accent for controls: bright enough to read on a dark ground.
    static let glow = Color(hex: 0x8E7BFF)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
