// LAIŽAM! design tokens — generated from tokens.json (direction A · Electric Weekend)
import SwiftUI
import UIKit

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
}

enum LZColor {
    static let canvas = Color(light: 0xFFF7EC, dark: 0x120E26)
    static let card = Color(light: 0xFFFFFF, dark: 0x1D1838)
    static let elev = Color(light: 0xFFFFFF, dark: 0x262048)
    static let ink = Color(light: 0x1A1333, dark: 0xFFF7EC)
    static let ink2 = Color(light: 0x5E5873, dark: 0xB9B3CF)
    static let line = Color(light: 0xEADFCF, dark: 0x3A3263)
    static let brand = Color(light: 0xFF5A1F, dark: 0xFF6A33)
    static let brandP = Color(light: 0xE64A12, dark: 0xFF8656)
    static let onBrand = Color(light: 0x1A1333, dark: 0x1A1333)
    static let go = Color(light: 0x5B3DF5, dark: 0x9C8BFF)
    static let onGo = Color(light: 0xFFFFFF, dark: 0x120E26)
    static let sun = Color(light: 0xFFD23F, dark: 0xFFD23F)
    static let tint = Color(light: 0xFFE9D6, dark: 0x3A2318)
    static let goTint = Color(light: 0xECE7FF, dark: 0x2A2360)
    static let err = Color(light: 0xC81E3A, dark: 0xFF8795)
    static let errTint = Color(light: 0xFFE3E6, dark: 0x3D1620)
    static let warn = Color(light: 0x8A4B00, dark: 0xFFC766)
    static let warnTint = Color(light: 0xFFEFC7, dark: 0x3A2A0C)
    static let info = Color(light: 0x1F4FCC, dark: 0x9DB9FF)
    static let infoTint = Color(light: 0xE3ECFF, dark: 0x17244A)
}

enum LZSpace { static let xs: CGFloat = 4, sm: CGFloat = 8, md: CGFloat = 12, lg: CGFloat = 16, xl: CGFloat = 20, xxl: CGFloat = 24, section: CGFloat = 32 }
enum LZRadius { static let banner: CGFloat = 16, button: CGFloat = 18, listCard: CGFloat = 20, pill: CGFloat = 22, ticket: CGFloat = 28 }
enum LZSize { static let touchMin: CGFloat = 44, button: CGFloat = 54, swipeAction: CGFloat = 58, thumb: CGFloat = 84, hero: CGFloat = 300 }
enum LZMotion { static let swipeThreshold: CGFloat = 96, rotationPerPoint: Double = 0.05, cardExit: Double = 0.28 }

extension Font {
    /// Scales with Dynamic Type via relativeTo.
    static func lzDisplay(_ size: CGFloat, weight: String = "Bold", relativeTo: Font.TextStyle = .title) -> Font { .custom("Unbounded-\(weight)", size: size, relativeTo: relativeTo) }
    static func lzBody(_ size: CGFloat = 16, weight: String = "Regular", relativeTo: Font.TextStyle = .body) -> Font { .custom("Onest-\(weight)", size: size, relativeTo: relativeTo) }
}
