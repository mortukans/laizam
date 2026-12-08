import SwiftUI
import UIKit
#if canImport(Lottie)
import Lottie
#endif

// MARK: - Brand

struct TickShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.10, y: r.minY + r.height * 0.36))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.40, y: r.minY + r.height * 0.84))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.90, y: r.minY + r.height * 0.14))
        return p
    }
}

/// "laižam!" with the caron drawn as a tick.
struct Wordmark: View {
    @Environment(\.palette) private var p
    var size: CGFloat = 22
    var color: Color? = nil

    var body: some View {
        HStack(spacing: 0) {
            Text("lai")
            Text("z").overlay(alignment: .top) {
                TickShape()
                    .stroke(p.brand, style: StrokeStyle(lineWidth: size * 0.09, lineCap: .round, lineJoin: .round))
                    .frame(width: size * 0.5, height: size * 0.28)
                    .offset(y: size * 0.02)
            }
            Text("am")
            Text("!").foregroundStyle(p.brand)
        }
        .font(LZFont.display(size, 900, .largeTitle))
        .tracking(-size * 0.04)
        .foregroundStyle(color ?? p.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("laižam!")
    }
}

// MARK: - Buttons, chips, pills

enum LZButtonKind { case primary, going, secondary, text, link, danger }

struct LZButtonStyle: ButtonStyle {
    @Environment(\.palette) private var p
    @Environment(\.isEnabled) private var enabled
    var kind: LZButtonKind = .primary
    var fullWidth = true

    func makeBody(configuration: Configuration) -> some View {
        let fg: Color
        let bg: Color
        switch kind {
        case .primary: fg = p.onBrand; bg = p.brand
        case .going: fg = p.onGo; bg = p.go
        case .secondary: fg = p.ink; bg = p.card
        case .text, .link: fg = p.ink; bg = .clear
        case .danger: fg = p.canvas; bg = p.err
        }
        return configuration.label
            .font(LZFont.body(16, 700))
            .underline(kind == .text || kind == .link)
            .foregroundStyle(fg)
            .padding(.horizontal, kind == .link ? 0 : 20)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: kind == .text || kind == .link ? 44 : 54,
                   alignment: kind == .link ? .leading : .center)
            .background(bg, in: RoundedRectangle(cornerRadius: LZ.rButton, style: .continuous))
            .overlay {
                if kind == .secondary {
                    RoundedRectangle(cornerRadius: LZ.rButton, style: .continuous).strokeBorder(p.ink, lineWidth: 1.5)
                }
            }
            .opacity(enabled ? 1 : 0.38)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct Chip: View {
    @Environment(\.palette) private var p
    let label: String
    var symbol: String? = nil
    var isOn = false
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tick()
            action()
        } label: {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).font(.system(size: 14, weight: .semibold)) }
                Text(label).font(LZFont.body(14, 600, .subheadline)).lineLimit(1)
            }
            .foregroundStyle(isOn ? p.canvas : p.ink)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(isOn ? p.ink : p.card, in: Capsule())
            .overlay { if !isOn { Capsule().strokeBorder(p.line, lineWidth: 1.5) } }
            .scaleEffect(isOn ? 1 : 0.98)
            .animation(.spring(response: 0.28, dampingFraction: 0.55), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

enum PillKind { case tint, free, line, ink, interested, going, warn, err }

struct Pill: View {
    @Environment(\.palette) private var p
    let text: String
    var kind: PillKind = .tint
    var symbol: String? = nil

    var body: some View {
        let colors = pair
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).font(.system(size: 10, weight: .bold)) }
            Text(text).font(LZFont.body(12, 700, .caption1)).lineLimit(1)
        }
        .foregroundStyle(colors.0)
        .padding(.horizontal, 10)
        .frame(minHeight: 26)
        .background(colors.1, in: Capsule())
        .overlay { if kind == .line { Capsule().strokeBorder(p.line, lineWidth: 1.5) } }
    }

    private var pair: (Color, Color) {
        switch kind {
        case .tint: return (p.ink, p.tint)
        case .free: return (Color(hex: "#1A1333"), p.sun)
        case .line: return (p.ink, .clear)
        case .ink: return (p.canvas, p.ink)
        case .interested: return (p.onBrand, p.brand)
        case .going: return (p.onGo, p.go)
        case .warn: return (p.warn, p.warnTint)
        case .err: return (p.canvas, p.err)
        }
    }
}

struct SectionLabel: View {
    @Environment(\.palette) private var p
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(LZFont.body(12, 700, .caption1))
            .tracking(0.7)
            .foregroundStyle(p.ink2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

enum BannerKind { case err, warn, info }

struct BannerView: View {
    @Environment(\.palette) private var p
    let kind: BannerKind
    let symbol: String
    var title: String? = nil
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(kind == .err ? p.err : (kind == .warn ? p.warn : p.info))
            VStack(alignment: .leading, spacing: 2) {
                if let title { Text(title).font(LZFont.body(14, 700, .subheadline)) }
                Text(text).font(LZFont.body(14, 500, .subheadline))
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(p.ink)
        .padding(12)
        .background(kind == .err ? p.errTint : (kind == .warn ? p.warnTint : p.infoTint), in: RoundedRectangle(cornerRadius: LZ.rBanner, style: .continuous))
    }
}

struct IconButton: View {
    @Environment(\.palette) private var p
    let symbol: String
    let label: String
    var filled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(filled ? p.onBrand : p.ink)
                .frame(width: 44, height: 44)
                .background(filled ? p.brand : p.card, in: Circle())
                .overlay { if !filled { Circle().strokeBorder(p.line, lineWidth: 1.5) } }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Wrapping row of chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: maxWidth == .infinity ? widest : maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Poster, ticket, rows

/// Posters are never cropped on cards and heroes (fit on their own colour); thumbnails crop to fill.
struct PosterView: View {
    let event: Event
    var fit = true

    var body: some View {
        ZStack {
            Color(hex: event.bg)
            if let img = Res.image(event.poster) {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: fit ? .fit : .fill)
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("DEMO: \(event.title)")
    }
}

struct Thumb: View {
    let event: Event
    var size: CGFloat = 84
    var radius: CGFloat = 14
    var body: some View {
        // Crop from the top so poster titles stay readable (design review: "TRĪS MĀSAS" was cut).
        PosterView(event: event, fit: false)
            .frame(width: size, height: size, alignment: .top)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct PricePill: View {
    @EnvironmentObject private var app: AppState
    let event: Event
    var body: some View {
        Pill(text: app.priceText(event), kind: event.price.type == .free ? .free : (event.price.type == .unknown ? .line : .tint))
    }
}

struct StatusPills: View {
    @EnvironmentObject private var app: AppState
    let event: Event
    var body: some View {
        HStack(spacing: 4) {
            if event.status == .cancelled { Pill(text: app.t("cancelled"), kind: .err, symbol: "xmark") }
            if event.status == .postponed { Pill(text: app.t("postponed"), kind: .warn, symbol: "clock") }
            if let plan = app.plans[event.id] {
                if plan.status == .going {
                    Pill(text: app.t("going"), kind: .going, symbol: "checkmark")
                } else {
                    Pill(text: app.t("interested"), kind: .interested, symbol: "heart.fill")
                }
            }
        }
    }
}

struct MetaLine: View {
    @Environment(\.palette) private var p
    let symbol: String
    let text: String
    var trailing: String? = nil
    var trailingMuted = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 14, weight: .semibold)).foregroundStyle(p.ink2).frame(width: 18)
            Text(text).lineLimit(1)
            if let trailing {
                Text(trailing).italic(trailingMuted).foregroundStyle(trailingMuted ? p.ink2 : p.ink).lineLimit(1).layoutPriority(1)
            }
            Spacer(minLength: 0)
        }
        .font(LZFont.body(15, 500, .subheadline))
        .foregroundStyle(p.ink)
    }
}

/// The lower half of the ticket: everything the user needs without reading the poster.
struct TicketStub: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let event: Event

    var body: some View {
        let s = app.planSession(event)
        VStack(alignment: .leading, spacing: 8) {
            Text(event.title).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink).lineLimit(2)
            MetaLine(symbol: "calendar", text: app.dateLine(s), trailing: app.timeLine(s) ?? app.t("timeUnknown"), trailingMuted: app.timeLine(s) == nil)
            MetaLine(symbol: "mappin.and.ellipse", text: "\(event.venue) · \(app.cityName(event.city))")
            HStack(spacing: 8) {
                PricePill(event: event)
                if let c = event.cats.first { Pill(text: app.cat(c), kind: .line) }
                if event.sessions.count > 1 { Pill(text: app.t("sessions", ["n": "\(event.sessions.count)"]), kind: .line) }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Perforation: View {
    @Environment(\.palette) private var p
    var body: some View {
        Line()
            .stroke(p.line, style: StrokeStyle(lineWidth: 2.5, dash: [7, 6]))
            .frame(height: 2.5)
            .overlay(alignment: .leading) { Circle().fill(p.canvas).frame(width: 22, height: 22).offset(x: -11) }
            .overlay(alignment: .trailing) { Circle().fill(p.canvas).frame(width: 22, height: 22).offset(x: 11) }
    }
}

struct Line: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        return p
    }
}

struct FrameKey: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Reports this view's frame in the root coordinate space under `key` (used by the tear-off stub).
    func reportFrame(_ key: String) -> some View {
        background(GeometryReader { g in
            Color.clear.preference(key: FrameKey.self, value: [key: g.frame(in: .named("root"))])
        })
    }

    @ViewBuilder
    func zoomSource(_ id: String, _ ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            self.matchedTransitionSource(id: id, in: ns)
        } else {
            self
        }
    }

    @ViewBuilder
    func zoomDestination(_ id: String, _ ns: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            self.navigationTransition(.zoom(sourceID: id, in: ns))
        } else {
            self
        }
    }
}

/// Ticket card, layout B: poster on top, perforation, stub below. Text never sits on the image.
struct TicketCard: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let event: Event
    var stampRight: Double = 0
    var stampLeft: Double = 0
    var sheen: Double = 0
    var reportStub = false
    var hideStub = false

    var body: some View {
        VStack(spacing: 0) {
            PosterView(event: event)
                .overlay(alignment: .topLeading) { badges.padding(12) }
                .overlay { sheenLayer }
                .overlay(alignment: .topLeading) { stamp(app.t("stampI"), "heart.fill", p.brand, p.onBrand, -10).opacity(stampRight).scaleEffect(stampRight >= 1 ? 1 : 1.25).padding(.top, 56).padding(.leading, 18) }
                .overlay(alignment: .topTrailing) { stamp(app.t("stampS"), "xmark", .white, Color(hex: "#1A1333"), 10).opacity(stampLeft).scaleEffect(stampLeft >= 1 ? 1 : 1.25).padding(.top, 56).padding(.trailing, 18) }
            VStack(spacing: 0) {
                Perforation()
                TicketStub(event: event)
            }
            .opacity(hideStub ? 0 : 1)
            .background { if reportStub { Color.clear.reportFrame("stub") } }
        }
        .background(p.card)
        .clipShape(RoundedRectangle(cornerRadius: LZ.rTicket, style: .continuous))
        .overlay {
            if app.duskActive && !p.isDark && app.isTonight(event) {
                RoundedRectangle(cornerRadius: LZ.rTicket, style: .continuous).strokeBorder(p.brand, lineWidth: 3)
            }
        }
        .shadow(color: (app.duskActive && app.isTonight(event) ? p.brand : Color(hex: "#1A1333")).opacity(app.duskActive && app.isTonight(event) ? 0.5 : 0.12), radius: app.duskActive && app.isTonight(event) ? 22 : 15, y: 10)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var badges: some View {
        HStack(spacing: 6) {
            if event.status == .postponed {
                Pill(text: app.t("postponed"), kind: .warn, symbol: "clock")
            } else if app.isTonight(event) {
                Pill(text: app.t("tonight"), kind: .ink)
            }
            if event.limited { Pill(text: app.t("limited"), kind: .free) }
            if let age = event.age { Pill(text: age, kind: .ink) }
        }
    }

    private var sheenLayer: some View {
        LinearGradient(colors: [.white.opacity(0), .white.opacity(0.34), .white.opacity(0)], startPoint: .topLeading, endPoint: .bottomTrailing)
            .opacity(abs(sheen) * 0.7)
            .offset(x: CGFloat(sheen) * 120)
            .allowsHitTesting(false)
    }

    private func stamp(_ text: String, _ symbol: String, _ bg: Color, _ fg: Color, _ angle: Double) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
            Text(text)
        }
        .font(LZFont.display(18, 900, .headline))
        .foregroundStyle(fg)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(hex: "#1A1333"), lineWidth: 3) }
        .rotationEffect(.degrees(angle))
        .animation(.spring(response: 0.2, dampingFraction: 0.5), value: stampRight >= 1 || stampLeft >= 1)
    }
}

/// Compact card for lists, plans and map previews.
struct EventRow: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let event: Event
    var ns: Namespace.ID
    var planMode = false
    var onMenu: (() -> Void)? = nil

    var body: some View {
        let s = app.planSession(event)
        HStack(spacing: 12) {
            Button {
                app.open(.event(event.id))
            } label: {
                HStack(spacing: 12) {
                    Thumb(event: event).zoomSource(event.id, ns)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.title).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink).lineLimit(2).multilineTextAlignment(.leading)
                        Text("\(app.dateLine(s)) · \(app.timeLine(s) ?? app.t(planMode ? "timeTba" : "timeUnknown"))").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2).lineLimit(1)
                        Text("\(event.venue) · \(app.cityName(event.city))").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2).lineLimit(1)
                        HStack(spacing: 4) {
                            PricePill(event: event)
                            StatusPills(event: event)
                        }
                        if planMode, let key = app.conflictKey(event) {
                            Label(app.t(key), systemImage: "exclamationmark.triangle")
                                .font(LZFont.body(13, 700, .footnote))
                                .foregroundStyle(p.warn)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(p.warnTint, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)
            if planMode {
                IconButton(symbol: "ellipsis", label: app.t("change")) { onMenu?() }
            } else {
                let saved = app.plans[event.id] != nil
                IconButton(symbol: saved ? "heart.fill" : "heart", label: app.t(saved ? "remove" : "interested"), filled: saved) {
                    if saved { app.removePlan(event) } else { app.setInterested(event) }
                }
            }
        }
        .padding(10)
        .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }
}

struct EmptyStateView<Art: View, Actions: View>: View {
    @Environment(\.palette) private var p
    let title: String
    let text: String
    @ViewBuilder var art: () -> Art
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 12)
            art()
            Text(title).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink).multilineTextAlignment(.center)
            Text(text).font(LZFont.body(16)).foregroundStyle(p.ink2).multilineTextAlignment(.center)
            VStack(spacing: 8) { actions() }
            Spacer(minLength: 12)
        }
        .padding(.horizontal, LZ.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Toast

struct ToastView: View {
    @Environment(\.palette) private var p
    @EnvironmentObject private var app: AppState
    let data: ToastData

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: data.symbol)
            Text(data.text).font(LZFont.body(15, 600, .subheadline))
            Spacer(minLength: 0)
            if let undo = data.undo {
                Button(app.t("undo")) {
                    undo()
                    app.toast = nil
                    Haptics.impact(.light)
                }
                .font(LZFont.body(15, 700, .subheadline))
                .foregroundStyle(p.sun)
                .frame(minHeight: 44)
            }
        }
        .foregroundStyle(p.canvas)
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .frame(minHeight: 52)
        .background(p.ink, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
        .padding(.horizontal, 12)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Lottie

/// Plays a bundled Lottie JSON. Shows the last frame (middle frame for loops) with Reduce Motion.
struct LottieBox: View {
    @Environment(\.lzReduceMotion) private var reduceMotion
    @Environment(\.palette) private var p
    let name: String
    var loop = false
    var width: CGFloat = 220
    var height: CGFloat = 180

    var body: some View {
        Group {
            #if canImport(Lottie)
            LottiePlayer(name: name, loop: loop, still: reduceMotion, palette: p)
                .id(p.isDark)
            #else
            TickShape().stroke(p.brand, style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round)).padding(40)
            #endif
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

#if canImport(Lottie)
struct LottiePlayer: UIViewRepresentable {
    let name: String
    let loop: Bool
    let still: Bool
    var palette: Palette = .light

    /// The files name their fills and strokes by colour role. In dark mode those roles are remapped
    /// to the dark tokens (design review round 1: ink strokes vanished on the dark canvas).
    private func recolor(_ view: LottieAnimationView) {
        guard palette.isDark else { return }
        let roles: [(String, Color)] = [("ink", palette.ink), ("ink2", palette.ink2), ("card", palette.card), ("line", palette.line)]
        for (role, color) in roles {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
            view.setValueProvider(ColorValueProvider(LottieColor(r: Double(r), g: Double(g), b: Double(b), a: Double(a))),
                                  keypath: AnimationKeypath(keypath: "**.\(role).Color"))
        }
    }

    func makeUIView(context: Context) -> UIView {
        let host = UIView()
        let view = LottieAnimationView()
        if let url = Res.url(name, "json") {
            view.animation = LottieAnimation.filepath(url.path)
        }
        recolor(view)
        view.contentMode = .scaleAspectFit
        view.loopMode = loop ? .loop : .playOnce
        view.backgroundBehavior = .pauseAndRestore
        view.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            view.topAnchor.constraint(equalTo: host.topAnchor),
            view.bottomAnchor.constraint(equalTo: host.bottomAnchor),
        ])
        if still {
            view.currentProgress = loop ? 0.5 : 1
        } else {
            view.play()
        }
        return host
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}
#endif

// MARK: - Particles

/// Ticket-punch confetti. Bump `trigger` to fire a burst from `origin`.
struct ConfettiView: View {
    @Environment(\.lzReduceMotion) private var reduceMotion
    let trigger: Int
    let origin: CGPoint

    private struct Bit {
        let vx: Double
        let vy: Double
        let spin: Double
        let color: Color
        let tick: Bool
    }

    @State private var bits: [Bit] = []
    @State private var start: Date? = nil

    var body: some View {
        Group {
            if let start {
                TimelineView(.animation) { timeline in
                    Canvas { ctx, _ in
                        let t = timeline.date.timeIntervalSince(start)
                        guard t < 1.4 else { return }
                        for b in bits {
                            var c = ctx
                            c.opacity = max(0, 1 - t / 1.3)
                            c.translateBy(x: origin.x + b.vx * t, y: origin.y + b.vy * t + 450 * t * t)
                            c.rotate(by: .radians(b.spin * t))
                            if b.tick {
                                c.stroke(TickShape().path(in: CGRect(x: -7, y: -5, width: 14, height: 10)), with: .color(b.color), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            } else {
                                c.fill(Path(roundedRect: CGRect(x: -4, y: -6, width: 8, height: 12), cornerRadius: 2), with: .color(b.color))
                            }
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in fire() }
    }

    private func fire() {
        guard !reduceMotion else { return }
        let colors = [Color(hex: "#FF5A1F"), Color(hex: "#5B3DF5"), Color(hex: "#FFD23F"), Color(hex: "#1A1333")]
        bits = (0..<28).map { i in
            let angle = Double.random(in: 0..<(2 * Double.pi))
            let speed = Double.random(in: 90...260)
            return Bit(vx: cos(angle) * speed, vy: sin(angle) * speed - 180, spin: Double.random(in: -8...8), color: colors[i % colors.count], tick: i % 4 == 0)
        }
        start = Date()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { start = nil }
    }
}

/// The "EJU" stamp that hits the screen when Plānoju iet is confirmed.
struct SlamStamp: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @State private var phase = 0

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark").font(.system(size: 36, weight: .black))
            Text(app.t("stampGo")).font(LZFont.display(44, 900, .largeTitle))
        }
        .foregroundStyle(p.go)
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background(p.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(p.go, lineWidth: 7) }
        .rotationEffect(.degrees(-8))
        .scaleEffect(phase == 0 ? 2.8 : 1)
        .opacity(phase == 1 ? 1 : 0)
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
                withAnimation(.easeOut(duration: 0.2)) { phase = 2 }
            }
        }
    }
}

struct StickerBadge: View {
    @Environment(\.palette) private var p
    let sticker: Sticker
    var size: CGFloat = 46
    var locked = false

    var body: some View {
        ZStack {
            if locked {
                Circle().strokeBorder(p.ink2, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                Image(systemName: "lock.fill").font(.system(size: size * 0.36)).foregroundStyle(p.ink2)
            } else {
                Circle().fill(Color(hex: sticker.bg))
                Circle().strokeBorder(p.ink, lineWidth: 3)
                Image(systemName: sticker.symbol).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(Color(hex: sticker.fg))
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(locked ? 0 : -8))
    }
}
