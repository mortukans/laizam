import SwiftUI
import UIKit

/// Event image.
/// - DEMO events: the bundled poster, aspect-fit on its own colour (thumbnails fill).
/// - Feed events: the source's poster, filled into the frame — but only when that needs a small
///   crop (≤ 25 % of either side). A photo that would need more cropping, a missing image or a
///   failed download shows `PosterIllustration` instead. Owner's rule, 2026-12-09.
struct PosterView: View {
    let event: Event
    var fit = true
    var adaptive = false
    /// Show the whole picture in the given frame, never cropped or replaced (detail page, full screen).
    var whole = false

    var body: some View {
        if event.isDemo {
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
        } else {
            RemotePoster(event: event, adaptive: adaptive, whole: whole)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(event.title)
        }
    }
}

/// How much of a picture may be cut away to fill a frame. 0.75 = up to 25 % of one side.
enum PosterFit {
    static let minKept: CGFloat = 0.75

    /// Share of the picture that stays visible when it is scaled to fill `frame`.
    static func kept(image: CGSize, frame: CGSize) -> CGFloat {
        guard image.width > 0, image.height > 0, frame.width > 0, frame.height > 0 else { return 0 }
        let a = image.width / image.height
        let b = frame.width / frame.height
        return min(a, b) / max(a, b)
    }

    static func fits(image: CGSize, frame: CGSize) -> Bool { kept(image: image, frame: frame) >= minKept }
}

/// Small in-memory cache so a poster decodes once while the user swipes.
@MainActor
final class PosterCache {
    static let shared = PosterCache()
    private let cache = NSCache<NSURL, UIImage>()
    private var failed: Set<URL> = []

    func image(_ url: URL) -> UIImage? { cache.object(forKey: url as NSURL) }
    func didFail(_ url: URL) -> Bool { failed.contains(url) }

    private var running: [URL: Task<UIImage?, Never>] = [:]

    /// One download per poster, shared by every view that wants it. It goes on when a view
    /// disappears: a card swiped away early used to cancel it and mark the poster as broken.
    func load(_ url: URL) async -> UIImage? {
        if let hit = image(url) { return hit }
        if failed.contains(url) { return nil }
        if let task = running[url] { return await task.value }
        let task = Task { await self.download(url) }
        running[url] = task
        let img = await task.value
        running[url] = nil
        return img
    }

    private func download(_ url: URL) async -> UIImage? {
        var req = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 20)
        req.setValue("image/*", forHTTPHeaderField: "Accept")
        // No answer (offline, timeout) is not the poster's fault: try again next time.
        guard let (data, resp) = try? await URLSession.shared.data(for: req) else { return nil }
        guard (resp as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) ?? true,
              let img = UIImage(data: data) else {
            failed.insert(url)
            return nil
        }
        cache.setObject(img, forKey: url as NSURL)
        return img
    }
}

/// Gives its child the full proposed width and a height of `width / aspect`, never taller than
/// offered. `aspect == nil` takes the whole proposal (fixed-frame behaviour).
struct CappedHeight: Layout {
    var aspect: CGFloat?

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 320
        let offered = proposal.height ?? w
        guard let aspect, aspect > 0 else { return CGSize(width: w, height: offered) }
        return CGSize(width: w, height: min(offered, w / aspect))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for s in subviews { s.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size)) }
    }
}

struct RemotePoster: View {
    let event: Event
    /// Deck card: the image area takes the photo's own shape (clamped 4:3 … 3:4) so photos keep
    /// almost everything instead of being cut to a near-square. Owner's choice, 2026-12-09.
    var adaptive = false
    var whole = false
    @State private var image: UIImage?
    @State private var done = false

    init(event: Event, adaptive: Bool = false, whole: Bool = false) {
        self.event = event
        self.adaptive = adaptive
        self.whole = whole
        // Already downloaded: draw it at once (no flash, and ImageRenderer never runs `.task`).
        let hit = event.imageURL.flatMap { PosterCache.shared.image($0) }
        _image = State(initialValue: hit)
        _done = State(initialValue: hit != nil || event.imageURL.map { PosterCache.shared.didFail($0) } ?? true)
    }

    static let aspectRange: ClosedRange<CGFloat> = (3.0 / 4.0)...(4.0 / 3.0)

    private var aspect: CGFloat? {
        guard adaptive, let s = image?.size, s.width > 0, s.height > 0 else { return nil }
        return min(max(s.width / s.height, Self.aspectRange.lowerBound), Self.aspectRange.upperBound)
    }

    var body: some View {
        CappedHeight(aspect: aspect) { content }
            .animation(.easeOut(duration: 0.25), value: aspect)
    }

    private var content: some View {
        GeometryReader { g in
            ZStack {
                if let image, !whole, PosterFit.fits(image: image.size, frame: g.size) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: g.size.width, height: g.size.height)
                        .clipped()
                        .transition(.opacity)
                } else if let image, adaptive || whole {
                    // Deck card capped by screen height: show the whole poster (no crop) over a
                    // soft blurred copy of itself instead of cutting it.
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height)
                        .blur(radius: 24).opacity(0.85).clipped()
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(width: g.size.width, height: g.size.height)
                        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
                        .transition(.opacity)
                } else if done || event.imageURL == nil {
                    PosterIllustration(event: event, compact: min(g.size.width, g.size.height) < 160)
                } else {
                    Color(hex: event.bg)
                    ProgressView().tint(Color(hex: event.fg))
                }
            }
            .animation(.easeOut(duration: 0.25), value: image != nil)
        }
        .task(id: event.imageURL) {
            guard let url = event.imageURL else { done = true; return }
            if let hit = PosterCache.shared.image(url) { image = hit; done = true; return }
            image = await PosterCache.shared.load(url)
            done = true
        }
    }
}

private struct NoImageLabelKey: EnvironmentKey { static let defaultValue = "" }

extension EnvironmentValues {
    /// Localised "Attēls nav pieejams", set once at the root (the illustration is also rendered
    /// inside ImageRenderer, where the AppState environment object isn't available).
    var noImageLabel: String {
        get { self[NoImageLabelKey.self] }
        set { self[NoImageLabelKey.self] = newValue }
    }
}

/// Designed stand-in for a missing or unusable poster: the category colour, its icon on a tilted
/// ticket sticker, ticket-punch confetti, and a small "no image" label.
struct PosterIllustration: View {
    @Environment(\.noImageLabel) private var label
    let event: Event
    var compact = false

    private var symbol: String {
        Demo.categories.first { $0.id == event.cats.first }?.symbol ?? "ticket"
    }

    var body: some View {
        let bg = Color(hex: event.bg)
        let fg = Color(hex: event.fg)
        let accent = Color(hex: event.accent)
        GeometryReader { g in
            let side = min(g.size.width, g.size.height)
            ZStack {
                LinearGradient(colors: [bg, bg.opacity(0.82)], startPoint: .topLeading, endPoint: .bottomTrailing)
                // Ticket-punch confetti, placed deterministically from the event id.
                ForEach(0..<14, id: \.self) { i in
                    let seed = Self.seed(event.id, i)
                    Circle()
                        .fill(i.isMultiple(of: 3) ? fg.opacity(0.16) : accent.opacity(0.55))
                        .frame(width: side * (0.03 + 0.05 * seed.2), height: side * (0.03 + 0.05 * seed.2))
                        .position(x: g.size.width * seed.0, y: g.size.height * seed.1)
                }
                // Dashed perforation line, the brand's ticket motif.
                Path { p in
                    p.move(to: CGPoint(x: 0, y: g.size.height * 0.78))
                    p.addLine(to: CGPoint(x: g.size.width, y: g.size.height * 0.78))
                }
                .stroke(fg.opacity(0.22), style: StrokeStyle(lineWidth: max(1.5, side * 0.008), dash: [side * 0.03, side * 0.025]))

                VStack(spacing: side * 0.06) {
                    Image(systemName: symbol)
                        .font(.system(size: side * (compact ? 0.34 : 0.22), weight: .semibold))
                        .foregroundStyle(bg)
                        .frame(width: side * (compact ? 0.62 : 0.42), height: side * (compact ? 0.62 : 0.42))
                        .background(fg, in: RoundedRectangle(cornerRadius: side * 0.09, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: side * 0.09, style: .continuous)
                                .strokeBorder(accent, lineWidth: max(2, side * 0.012))
                        }
                        .rotationEffect(.degrees(-6))
                        .shadow(color: .black.opacity(0.18), radius: side * 0.03, y: side * 0.02)
                    if !compact && !label.isEmpty {
                        Label(label, systemImage: "photo")
                            .font(LZFont.body(13, 700, .caption1))
                            .foregroundStyle(fg)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(fg.opacity(0.14), in: Capsule())
                    }
                }
            }
        }
        .clipped()
    }

    /// Three stable pseudo-random numbers in 0…1 for confetti dot `i` of event `id`.
    static func seed(_ id: String, _ i: Int) -> (CGFloat, CGFloat, CGFloat) {
        var h: UInt64 = 1469598103934665603
        for b in "\(id)#\(i)".utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        let f = { (shift: UInt64) in CGFloat((h >> shift) & 0xFFFF) / 65535 }
        return (0.06 + 0.88 * f(0), 0.06 + 0.66 * f(16), f(32))
    }
}
