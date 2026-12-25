import SwiftUI
import CoreMotion

struct DiscoverTab: View {
    @EnvironmentObject private var app: AppState
    @Namespace private var ns

    var body: some View {
        NavigationStack(path: $app.pathDiscover) {
            DiscoverScreen(ns: ns)
                .toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .navigationDestination(for: Route.self) { RouteView(route: $0, ns: ns) }
        }
    }
}

/// Device tilt for the top card (PREMIUM_LAYER.md §4). Device motion needs no permission.
final class TiltModel: ObservableObject {
    @Published var roll: Double = 0
    @Published var pitch: Double = 0
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let a = motion?.attitude else { return }
            // Low-pass filter, clamped to ±1.
            self.roll = self.roll * 0.85 + max(-1, min(1, a.roll * 1.6)) * 0.15
            self.pitch = self.pitch * 0.85 + max(-1, min(1, (a.pitch - 0.7) * 1.6)) * 0.15
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        roll = 0
        pitch = 0
    }
}

struct DiscoverScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.lzReduceMotion) private var reduceMotion
    var ns: Namespace.ID
    @State private var showFilters = false
    @State private var command: SwipeCommand? = nil
    @State private var celebratedEnd = false

    var body: some View {
        let deck = app.deck
        VStack(spacing: 0) {
            header
            FeedBanner()
            quickFilters
            if app.offline && !app.hasFeed {
                offlineState
            } else if !app.hasFeed {
                TicketSkeleton()
            } else if let top = deck.first {
                deckView(top, deck.count > 1 ? deck[1] : nil)
                actions(top)
            } else if app.count(app.filters) > 0 {
                outOfCards
            } else {
                noMatch
            }
        }
        .background(p.canvas)
        .sheet(isPresented: $showFilters) {
            FiltersSheet(filters: $app.filters).environmentObject(app).environment(\.palette, p)
        }
    }

    // MARK: Header

    private var filterLabel: String {
        let f = app.filters
        let place = f.cities.isEmpty ? app.t("allLatvia") : f.cities.sorted().map { app.cityName($0) }.joined(separator: ", ")
        let when = f.when == .date ? (f.date.map { app.shortDate($0) } ?? app.t("anytime")) : app.t(f.when.copyKey)
        return "\(place) · \(when)"
    }

    private var header: some View {
        HStack(spacing: 8) {
            Wordmark(size: 22)
            Spacer(minLength: 4)
            Button { showFilters = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: "mappin").font(.system(size: 14, weight: .semibold))
                    Text(filterLabel).font(LZFont.body(15, 700, .subheadline)).lineLimit(1)
                    Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(p.ink)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            IconButton(symbol: "slider.horizontal.3", label: app.t("filters"), filled: app.filters.extraCount > 0) { showFilters = true }
                .accessibilityIdentifier("deck.filters")
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
    }

    private var quickFilters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                quickWhen(.today)
                quickWhen(.tomorrow)
                quickWhen(.weekend)
                Chip(label: app.t("free"), isOn: app.filters.price == .free) { app.filters.price = app.filters.price == .free ? .all : .free }
                Chip(label: app.cat("music"), symbol: "music.note", isOn: app.filters.cats.contains("music")) {
                    if app.filters.cats.contains("music") { app.filters.cats.remove("music") } else { app.filters.cats.insert("music") }
                }
                Chip(label: app.t("kidsOk"), isOn: app.filters.kids) { app.filters.kids.toggle() }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
    }

    private func quickWhen(_ w: WhenFilter) -> some View {
        Chip(label: app.t(w.copyKey), isOn: app.filters.when == w) {
            app.filters.when = app.filters.when == w ? .any : w
            app.filters.date = nil
        }
    }

    // MARK: Deck

    private func deckView(_ top: Event, _ next: Event?) -> some View {
        ZStack {
            // Poster-driven aura (§3): decorative only.
            RoundedRectangle(cornerRadius: 60, style: .continuous)
                .fill(Color(hex: top.accent))
                .opacity(p.isDark ? 0.4 : 0.55)
                .blur(radius: 28)
                .padding(.horizontal, -8)
                .padding(.top, 30)
                .animation(.easeInOut(duration: 0.3), value: top.id)
            if let next {
                TicketCard(event: next)
                    .scaleEffect(0.94)
                    .offset(y: 16)
                    .id("next-\(next.id)")
                    .transition(.asymmetric(insertion: .scale(scale: 0.84).combined(with: .opacity), removal: .identity))
                    .accessibilityHidden(true)
            }
            SwipeCard(event: top, ns: ns, command: $command)
                .id(top.id)
                .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .offset(y: 16)), removal: .identity))
        }
        .padding(.horizontal, LZ.deckMargin)
        .padding(.top, 2)
        .frame(maxHeight: .infinity)
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.68), value: top.id)
    }

    private func actions(_ top: Event) -> some View {
        HStack(spacing: 10) {
            Button { app.undoSwipe() } label: {
                Image(systemName: "arrow.uturn.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(p.ink).frame(width: 48, height: 48)
                    .background(p.card, in: Circle()).overlay { Circle().strokeBorder(p.line, lineWidth: 1.5) }
            }
            .buttonStyle(.plain)
            .disabled(app.history.isEmpty)
            .opacity(app.history.isEmpty ? 0.35 : 1)
            .accessibilityLabel(app.t("undo"))

            Button { command = SwipeCommand(right: false) } label: {
                ViewThatFits(in: .horizontal) {
                    Label(app.t("skip"), systemImage: "xmark")
                    Text(app.t("skip")).minimumScaleFactor(0.5)
                }
                .padding(.horizontal, 12)   // drop the icon before the text crowds the capsule
                .font(LZFont.body(16, 700)).foregroundStyle(p.ink).lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(p.card, in: Capsule()).overlay { Capsule().strokeBorder(p.ink, lineWidth: 2) }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("deck.skip")

            Button { command = SwipeCommand(right: true) } label: {
                ViewThatFits(in: .horizontal) {
                    Label(app.t("interested"), systemImage: "heart.fill")
                    Text(app.t("interested")).minimumScaleFactor(0.5)
                }
                .padding(.horizontal, 12)
                .font(LZFont.body(16, 700)).foregroundStyle(p.onBrand).lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(p.brand, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("deck.interested")

            Button { app.open(.event(top.id)) } label: {
                Image(systemName: "info").font(.system(size: 17, weight: .bold)).foregroundStyle(p.ink).frame(width: 48, height: 48)
                    .background(p.card, in: Circle()).overlay { Circle().strokeBorder(p.line, lineWidth: 1.5) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(app.t("details"))
            .accessibilityIdentifier("deck.details")
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    // MARK: States

    private var offlineState: some View {
        EmptyStateView(title: app.t("offH"), text: app.t("offP")) {
            LottieBox(name: "offline", loop: true, width: 200, height: 167)
        } actions: {
            Button(app.t("retry")) { Task { await app.loadFeed() } }.buttonStyle(LZButtonStyle())
            Button(app.t("viewPlans")) { app.tab = .plans }.buttonStyle(LZButtonStyle(kind: .secondary))
        }
    }

    private var outOfCards: some View {
        EmptyStateView(title: app.t("outH"), text: app.t("outP")) {
            LottieBox(name: "out_of_cards", loop: true, width: 240, height: 189)
        } actions: {
            Button(app.t("changeFilters")) { showFilters = true }.buttonStyle(LZButtonStyle())
            Button(app.t("viewPlans")) { app.tab = .plans }.buttonStyle(LZButtonStyle(kind: .secondary))
            Button(app.t("viewAll")) { app.filters.cities = [] }.buttonStyle(LZButtonStyle(kind: .text))
        }
        .onAppear {
            guard !celebratedEnd else { return }
            celebratedEnd = true
            app.confettiOrigin = CGPoint(x: 200, y: 120)
            app.confettiCount += 1
        }
    }

    private var noMatch: some View {
        EmptyStateView(title: app.t("noMatchH"), text: app.t("noMatchP")) {
            Image(systemName: "magnifyingglass").font(.system(size: 30, weight: .bold)).foregroundStyle(p.ink).frame(width: 72, height: 72)
                .background(p.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(p.line, lineWidth: 1.5) }
        } actions: {
            if !app.filters.cities.isEmpty {
                Button(app.t("widen")) { app.widenToNearby() }.buttonStyle(LZButtonStyle())
            }
            if app.filters.when != .any {
                Button(app.t("anyDate")) { app.filters.when = .any; app.filters.date = nil }.buttonStyle(LZButtonStyle(kind: .secondary))
            }
            Button(app.t("viewAll")) { app.filters.cities = [] }.buttonStyle(LZButtonStyle(kind: .secondary))
            Button(app.t("reset")) { app.filters = Filters() }.buttonStyle(LZButtonStyle(kind: .text))
        }
    }
}

/// "Offline, showing saved data" (tap = try again) or "Data checked 21 Dec" when the nightly feed is old.
struct FeedBanner: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        Group {
            if app.offline {
                Button { Task { await app.loadFeed() } } label: {
                    BannerView(kind: .warn, symbol: "wifi.slash", text: app.t("offBar"))
                }
                .buttonStyle(.plain)
                .accessibilityHint(app.t("retry"))
                .accessibilityIdentifier("feed.offline")
            } else if let d = app.staleFeedDate {
                BannerView(kind: .warn, symbol: "clock", text: app.t("verified", ["d": app.shortDate(d)]))
                    .accessibilityIdentifier("feed.stale")
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, app.offline || app.staleFeedDate != nil ? 8 : 0)
    }
}

/// First load: a ticket of the final size with the loader (STATE_MATRIX "First load").
struct TicketSkeleton: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            p.tint.overlay { LottieBox(name: "loader_tick", loop: true, width: 160, height: 80) }
            Perforation()
            VStack(alignment: .leading, spacing: 12) {
                ForEach([0.8, 0.55, 0.65], id: \.self) { share in
                    GeometryReader { g in
                        Capsule().fill(p.line).frame(width: g.size.width * share)
                    }
                    .frame(height: 16)
                }
            }
            .padding(20)
        }
        .background(p.card)
        .clipShape(RoundedRectangle(cornerRadius: LZ.rTicket, style: .continuous))
        .padding(.horizontal, LZ.deckMargin)
        .padding(.bottom, 16)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(app.t("loading"))
        .accessibilityIdentifier("deck.loading")
    }
}

struct SwipeCommand: Equatable {
    let id = UUID()
    let right: Bool
}

/// The draggable top card: 1:1 drag, threshold tick, stamps, sheen, tilt, tear-off on commit.
struct SwipeCard: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.lzReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let event: Event
    var ns: Namespace.ID
    @Binding var command: SwipeCommand?
    @StateObject private var tilt = TiltModel()
    @State private var offset: CGSize = .zero
    @State private var past = false
    @State private var leaving = false
    @State private var stubGone = false

    private var progress: Double { Double(offset.width / 90) }

    var body: some View {
        TicketCard(event: event,
                   stampRight: max(0, min(1, progress)),
                   stampLeft: max(0, min(1, -progress)),
                   sheen: offset == .zero ? tilt.roll * 0.6 : max(-1, min(1, Double(offset.width / 160))),
                   reportStub: true,
                   hideStub: stubGone)
            .zoomSource(event.id, ns)
            .rotation3DEffect(.degrees(offset == .zero ? tilt.pitch * -3 : 0), axis: (x: 1, y: 0, z: 0))
            .rotation3DEffect(.degrees(offset == .zero ? tilt.roll * 3.5 : 0), axis: (x: 0, y: 1, z: 0))
            .offset(x: offset.width, y: offset.height * 0.25)
            .rotationEffect(.degrees(Double(offset.width) * 0.05))
            .gesture(drag)
            .onTapGesture { app.open(.event(event.id)) }
            .onChange(of: command) { _, new in
                guard let new else { return }
                commit(right: new.right)
                command = nil
            }
            .onAppear { if !reduceMotion { tilt.start() } }
            // The deck stays alive behind the other tabs: no motion sensor for a card nobody sees.
            .onChange(of: app.tab) { _, tab in
                if tab == .discover && !reduceMotion { tilt.start() } else { tilt.stop() }
            }
            .onDisappear { tilt.stop() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active && !reduceMotion { tilt.start() } else { tilt.stop() }
            }
            .accessibilityAction(named: app.t("interested")) { commit(right: true) }
            .accessibilityAction(named: app.t("skip")) { commit(right: false) }
            .accessibilityAction(named: app.t("details")) { app.open(.event(event.id)) }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !leaving else { return }
                offset = value.translation
                let nowPast = abs(value.translation.width) > LZ.swipeThreshold
                if nowPast != past {
                    past = nowPast
                    if nowPast { Haptics.pattern("threshold_tick") }
                }
            }
            .onEnded { value in
                guard !leaving else { return }
                let fast = abs(value.predictedEndTranslation.width) > 600
                if abs(value.translation.width) > LZ.swipeThreshold || (fast && abs(value.translation.width) > 40) {
                    commit(right: value.translation.width > 0)
                } else {
                    past = false
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { offset = .zero }
                }
            }
    }

    private func commit(right: Bool) {
        guard !leaving else { return }
        leaving = true
        if reduceMotion {
            app.swipe(event, right: right)
            return
        }
        var launched = false
        if right, let frame = app.frames["stub"] {
            // The reported frame already includes the drag offset.
            stubGone = true
            app.launchStub(event, from: frame)
            launched = true
        }
        withAnimation(.easeIn(duration: 0.28)) {
            offset = CGSize(width: right ? 520 : -520, height: offset.height)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            app.swipe(event, right: right, stubLaunched: launched)
        }
    }
}

// MARK: - Filters

struct FiltersSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss
    @Binding var filters: Filters
    @State private var draft = Filters()

    var body: some View {
        let n = app.count(draft)
        VStack(spacing: 0) {
            HStack {
                Text(app.t("filters")).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink)
                Spacer()
                Button(app.t("reset")) {
                    let q = draft.query
                    draft = Filters()
                    draft.query = q
                }
                .buttonStyle(LZButtonStyle(kind: .text, fullWidth: false))
            }
            .padding(.horizontal, LZ.margin)
            .padding(.top, 16)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    whenSection
                    whereSection
                    categorySection
                    priceSection
                    otherSection
                }
                .padding(LZ.margin)
            }
            VStack {
                Button(n > 0 ? app.t("showN", ["n": "\(n)"]) : app.t("show0")) {
                    filters = draft
                    dismiss()
                }
                .buttonStyle(LZButtonStyle(kind: n > 0 ? .primary : .secondary))
            }
            .padding(.horizontal, LZ.margin)
            .padding(.vertical, 12)
            .overlay(alignment: .top) { Rectangle().fill(p.line).frame(height: 1.5) }
        }
        .background(p.canvas)
        .onAppear { draft = filters }
        .presentationDragIndicator(.visible)
    }

    private var whenSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: app.t("fWhen"))
            FlowLayout {
                ForEach(WhenFilter.presets, id: \.self) { w in
                    Chip(label: app.t(w.copyKey), isOn: draft.when == w) { draft.when = w; draft.date = nil }
                }
            }
            Text(app.t("oneDate")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(0..<14, id: \.self) { i in
                        dayChip(DateKit.day(i))
                    }
                }
            }
            Text(app.t("weekNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
        }
    }

    private func dayChip(_ d: Date) -> some View {
        let on = draft.when == .date && draft.date.map { DateKit.key($0) } == DateKit.key(d)
        return Button {
            Haptics.tick()
            draft.when = .date
            draft.date = d
        } label: {
            VStack(spacing: 0) {
                Text(app.weekdayHeaders[DateKit.weekdayIndex(d)]).font(LZFont.body(11, 600, .caption2))
                Text("\(DateKit.calendar.component(.day, from: d))").font(LZFont.body(16, 700))
            }
            .foregroundStyle(on ? p.canvas : p.ink)
            .frame(width: 48, height: 56)
            .background(on ? p.ink : p.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay { if !on { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(p.line, lineWidth: 1.5) } }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(app.longDate(d))
    }

    private var whereSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: app.t("fWhere"))
            FlowLayout {
                Chip(label: app.t("allLatvia"), symbol: "globe.europe.africa", isOn: draft.cities.isEmpty) { draft.cities = [] }
                ForEach(Demo.cities) { c in
                    Chip(label: c.name, isOn: draft.cities.contains(c.id)) {
                        if draft.cities.contains(c.id) { draft.cities.remove(c.id) } else { draft.cities.insert(c.id) }
                    }
                }
            }
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: app.t("fCat"))
            FlowLayout {
                ForEach(Demo.categories) { c in
                    Chip(label: c.names[app.langIndex], symbol: c.symbol, isOn: draft.cats.contains(c.id)) {
                        if draft.cats.contains(c.id) { draft.cats.remove(c.id) } else { draft.cats.insert(c.id) }
                    }
                }
            }
        }
    }

    private var priceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: app.t("fPrice"))
            FlowLayout {
                Chip(label: app.t("allEvents"), isOn: draft.price == .all) { draft.price = .all }
                Chip(label: app.t("bFree"), isOn: draft.price == .free) { draft.price = .free }
                Chip(label: app.t("b10"), isOn: draft.price == .upTo(10)) { draft.price = .upTo(10) }
                Chip(label: app.t("b20"), isOn: draft.price == .upTo(20)) { draft.price = .upTo(20) }
                Chip(label: app.t("b50"), isOn: draft.price == .upTo(50)) { draft.price = .upTo(50) }
            }
            Toggle(app.t("inclUnknown"), isOn: $draft.includeUnknownPrice).font(LZFont.body(15, 500, .subheadline)).foregroundStyle(p.ink)
        }
    }

    private var otherSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: app.t("fOther"))
            Toggle(app.t("kidsOk"), isOn: $draft.kids).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
            Toggle(app.t("outdoor"), isOn: $draft.outdoor).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
        }
    }
}
