import SwiftUI
import UIKit
import CoreText
import CoreHaptics
import AudioToolbox

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(.sRGB, red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255, opacity: 1)
    }
}

/// Semantic colour tokens (tokens.json → color). Three sets: light, dark and the Šovakar (dusk) override.
struct Palette {
    let canvas: Color
    let card: Color
    let ink: Color
    let ink2: Color
    let line: Color
    let brand: Color
    let onBrand: Color
    let go: Color
    let onGo: Color
    let sun: Color
    let tint: Color
    let goTint: Color
    let err: Color
    let errTint: Color
    let warn: Color
    let warnTint: Color
    let info: Color
    let infoTint: Color
    let isDark: Bool

    static let light = Palette(canvas: Color(hex: "#FFF7EC"), card: Color(hex: "#FFFFFF"), ink: Color(hex: "#1A1333"), ink2: Color(hex: "#5E5873"), line: Color(hex: "#EADFCF"), brand: Color(hex: "#FF5A1F"), onBrand: Color(hex: "#1A1333"), go: Color(hex: "#5B3DF5"), onGo: Color(hex: "#FFFFFF"), sun: Color(hex: "#FFD23F"), tint: Color(hex: "#FFE9D6"), goTint: Color(hex: "#ECE7FF"), err: Color(hex: "#C81E3A"), errTint: Color(hex: "#FFE3E6"), warn: Color(hex: "#8A4B00"), warnTint: Color(hex: "#FFEFC7"), info: Color(hex: "#1F4FCC"), infoTint: Color(hex: "#E3ECFF"), isDark: false)

    static let dusk = Palette(canvas: Color(hex: "#FFE7D2"), card: Color(hex: "#FFF9F3"), ink: Color(hex: "#1A1333"), ink2: Color(hex: "#5A4A63"), line: Color(hex: "#EDC7A8"), brand: Color(hex: "#FF5A1F"), onBrand: Color(hex: "#1A1333"), go: Color(hex: "#5B3DF5"), onGo: Color(hex: "#FFFFFF"), sun: Color(hex: "#FFC83D"), tint: Color(hex: "#FFD4B5"), goTint: Color(hex: "#E6DDFF"), err: Color(hex: "#B5132D"), errTint: Color(hex: "#FFD9DE"), warn: Color(hex: "#7A4200"), warnTint: Color(hex: "#FFE0A8"), info: Color(hex: "#1F4FCC"), infoTint: Color(hex: "#DCE4FF"), isDark: false)

    static let dark = Palette(canvas: Color(hex: "#120E26"), card: Color(hex: "#1D1838"), ink: Color(hex: "#FFF7EC"), ink2: Color(hex: "#B9B3CF"), line: Color(hex: "#3A3263"), brand: Color(hex: "#FF6A33"), onBrand: Color(hex: "#1A1333"), go: Color(hex: "#9C8BFF"), onGo: Color(hex: "#120E26"), sun: Color(hex: "#FFD23F"), tint: Color(hex: "#3A2318"), goTint: Color(hex: "#2A2360"), err: Color(hex: "#FF8795"), errTint: Color(hex: "#3D1620"), warn: Color(hex: "#FFC766"), warnTint: Color(hex: "#3A2A0C"), info: Color(hex: "#9DB9FF"), infoTint: Color(hex: "#17244A"), isDark: true)
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.light
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

enum LZ {
    static let margin: CGFloat = 20
    static let deckMargin: CGFloat = 16
    static let rTicket: CGFloat = 28
    static let rCard: CGFloat = 20
    static let rButton: CGFloat = 18
    static let rBanner: CGFloat = 16
    static let swipeThreshold: CGFloat = 96
}

/// Unbounded (display) and Onest (text) are variable fonts bundled in Resources/Fonts. Falls back to the system font if they fail to register.
enum LZFont {
    private static let wghtAxis = NSNumber(value: 2003265652) // 'wght'
    private static var registered = false
    private static var families: Set<String> = []

    static func register() {
        guard !registered else { return }
        registered = true
        for name in ["Unbounded", "Onest"] {
            if let url = Res.url(name, "ttf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
        families = Set(UIFont.familyNames)
    }

    static func display(_ size: CGFloat, _ weight: CGFloat = 700, _ style: UIFont.TextStyle = .title2) -> Font {
        make("Unbounded", size, weight, style)
    }

    static func body(_ size: CGFloat = 16, _ weight: CGFloat = 400, _ style: UIFont.TextStyle = .body, max: CGFloat = .infinity) -> Font {
        make("Onest", size, weight, style, max)
    }

    private static func make(_ family: String, _ size: CGFloat, _ weight: CGFloat, _ style: UIFont.TextStyle, _ max: CGFloat = .infinity) -> Font {
        register()
        let scaled = min(max, UIFontMetrics(forTextStyle: style).scaledValue(for: size))
        if families.contains(family) {
            let variation: [NSNumber: NSNumber] = [wghtAxis: NSNumber(value: Double(weight))]
            let attributes: [UIFontDescriptor.AttributeName: Any] = [
                .family: family,
                UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variation,
            ]
            let descriptor = UIFontDescriptor(fontAttributes: attributes)
            return Font(UIFont(descriptor: descriptor, size: scaled) as CTFont)
        }
        let w: Font.Weight = weight >= 800 ? .black : (weight >= 700 ? .bold : (weight >= 600 ? .semibold : (weight >= 500 ? .medium : .regular)))
        return Font.system(size: scaled, weight: w, design: family == "Unbounded" ? .rounded : .default)
    }
}

/// Bundle lookup that works whether SwiftPM flattened the resource folders or kept them.
enum Res {
    static func url(_ name: String, _ ext: String) -> URL? {
        if let u = Bundle.main.url(forResource: name, withExtension: ext) { return u }
        if let u = Bundle.main.url(forResource: name, withExtension: ext) { return u }
        guard let root = Bundle.main.resourceURL,
              let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return nil }
        for case let u as URL in walker where u.lastPathComponent == "\(name).\(ext)" { return u }
        return nil
    }

    private static var imageCache: [String: UIImage] = [:]

    static func image(_ name: String) -> UIImage? {
        if let hit = imageCache[name] { return hit }
        guard let u = url(name, "png"), let img = UIImage(contentsOfFile: u.path) else { return nil }
        imageCache[name] = img
        return img
    }
}

/// Designed haptics (PREMIUM_LAYER.md §6). The .ahap files are in Resources/Haptics.
enum Haptics {
    private static var engine: CHHapticEngine?

    static func tick() { UISelectionFeedbackGenerator().selectionChanged() }
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, _ intensity: CGFloat = 1) {
        UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: intensity)
    }
    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    /// Plays tear / stamp_interested / going_double / threshold_tick. Falls back to a plain impact.
    static func pattern(_ name: String) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics, let url = Res.url(name, "ahap") else {
            impact(.medium)
            return
        }
        do {
            if engine == nil {
                engine = try CHHapticEngine()
                engine?.resetHandler = { try? engine?.start() }
            }
            try engine?.start()
            try engine?.playPattern(from: url)
        } catch {
            impact(.medium)
        }
    }
}

/// Placeholder UI sounds. The prototype synthesises its sounds; ship real audio files here and respect the silent switch.
enum Sound {
    static var enabled = true
    static func tick() { if enabled && Features.sounds { AudioServicesPlaySystemSound(1104) } }
}
