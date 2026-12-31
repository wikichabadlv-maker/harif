import SwiftUI

/// The "Gallery" design language of Harif 2: cream paper and deep ink, one bold
/// flat colour per world, big bold headlines, illustrations made in one
/// consistent gouache style, and Apple's Liquid Glass for every control that
/// floats over content. Light and dark are both first-class.
enum Gallery {
    // MARK: Colours

    static let paper = Color(light: 0xF3EEE4, dark: 0x0E0C09)
    static let raised = Color(light: 0xFFFFFF, dark: 0x1C1813)
    static let ink = Color(light: 0x17130E, dark: 0xF3EEE4)
    static let quiet = Color(light: 0x6B604F, dark: 0xA89C86)
    static let red = Color(hex: 0xE8452C)
    static let blue = Color(hex: 0x2F6FDE)
    static let ochre = Color(hex: 0xF2C14E)
    static let green = Color(hex: 0x1E8C5A)
    static let violet = Color(hex: 0x7A4BA8)
    static let teal = Color(hex: 0x12707A)
    static let coral = Color(hex: 0xF0785A)

    /// The colour of the course that is open now.
    @MainActor static var course: Color { color(of: CourseTrack.open.world) }

    /// The same colour for words, light enough to be read at night.
    @MainActor static var courseWords: Color {
        CourseTrack.open == .studio ? Color(light: 0x12707A, dark: 0x7FCBD2) : Color(light: 0x7A4BA8, dark: 0xC3A3E6)
    }

    /// The accent of controls: vermilion by day, ochre by night.
    static let accent = Color(light: 0xE8452C, dark: 0xF2C14E)

    /// Text on top of the accent, and on top of ink.
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x17130E)
    static let onInk = Color(light: 0xF3EEE4, dark: 0x0E0C09)

    static func color(of world: Atom.World) -> Color {
        switch world {
        case .history: blue
        case .chabad: red
        case .english: green
        case .math: ochre
        case .ux: violet
        case .studio: teal
        }
    }

    static func name(of world: Atom.World) -> String {
        switch world {
        case .history: "היסטוריה"
        case .chabad: "חב״ד"
        case .english: "אנגלית"
        case .math: "חשבון"
        case .ux: "חוויית משתמש"
        case .studio: "עיצוב מוצר"
        }
    }

    /// The illustration that stands for a world, from the bundled art.
    static func art(of world: Atom.World) -> String? {
        switch world {
        case .history: "art-h4-bastille"
        case .chabad: "art-world-chabad"
        case .english: "art-world-english"
        case .math: "art-world-math"
        case .ux: "ux-market"
        case .studio: "ds1-1"
        }
    }

    // MARK: Type

    /// The faces. Headlines are set in Atlas, running text in the system face,
    /// and the rare giant title or number in Oscar. The font files are
    /// licensed: they are added at build time and never committed. A face
    /// that is missing from the build falls back to the system face.
    static let headlineFace = "AtlasDL3.1AAA-Black"
    static let headlineBoldFace = "AtlasDL3.1AAA-Bold"
    static let displayFace = "Oscarv2FM-Regular"
    static let displayLightFace = "Oscarv3FM-Light"

    private static func has(_ face: String) -> Bool { UIFont(name: face, size: 12) != nil }

    /// A headline. The name is historical: the first headline face was a serif.
    static func serif(_ size: CGFloat, black: Bool = true) -> Font {
        let face = black ? headlineFace : headlineBoldFace
        if has(face) { return .custom(face, size: size, relativeTo: .title) }
        return .system(size: size, weight: black ? .black : .bold)
    }

    /// A giant title or number, for the few places that deserve one.
    static func display(_ size: CGFloat, light: Bool = false) -> Font {
        let face = light ? displayLightFace : displayFace
        if has(face) { return .custom(face, size: size, relativeTo: .largeTitle) }
        return .system(size: size, weight: light ? .thin : .heavy)
    }

    // MARK: Motion

    /// Cards have weight: a quick start and a soft, slightly bouncy landing.
    static let land = Animation.spring(response: 0.42, dampingFraction: 0.72)
    static let snap = Animation.spring(response: 0.28, dampingFraction: 0.8)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// A colour that follows the system appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1)
        })
    }
}

/// A full-bleed illustration that fades into the page at its foot.
struct ArtHeader: View {
    var image: String
    var height: CGFloat = 470

    var body: some View {
        Image(image)
            .resizable()
            .scaledToFill()
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .clipped()
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, Gallery.paper], startPoint: .top, endPoint: .bottom)
                    .frame(height: 150)
            }
    }
}

/// A world tile: its illustration (or its colour) under a glass label.
struct WorldTile: View {
    var world: Atom.World
    var detail: String

    var body: some View {
        ZStack(alignment: .bottom) {
            if let art = Gallery.art(of: world) {
                Image(art).resizable().scaledToFill()
            } else {
                Gallery.color(of: world)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(Gallery.name(of: world)).font(Gallery.serif(20))
                Text(detail).font(.caption.weight(.semibold)).opacity(0.85)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .glassEffect(.regular, in: .rect(cornerRadius: 18))
            .padding(8)
        }
        .frame(width: 150, height: 190)
        .clipShape(.rect(cornerRadius: 26))
    }
}

extension View {
    /// A prominent glass button in one of the palette's colours, with a label
    /// colour that stays readable on it in light and in dark.
    func prominent(_ tint: Color, text: Color = .white) -> some View {
        buttonStyle(.glassProminent).tint(tint).foregroundStyle(text)
    }
}
