import SwiftUI
import MapKit

struct ExploreTab: View {
    @EnvironmentObject private var app: AppState
    @Namespace private var ns

    var body: some View {
        NavigationStack(path: $app.pathExplore) {
            ExploreScreen(ns: ns)
                .toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .navigationDestination(for: Route.self) { RouteView(route: $0, ns: ns) }
        }
    }
}

struct ExploreScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    var ns: Namespace.ID
    @FocusState private var searching: Bool
    @State private var resultsMode = false
    @State private var mapMode = false
    @State private var sort = "best"
    @State private var showFilters = false
    @State private var recent: [String] = []

    private var active: Bool { resultsMode || !app.explore.query.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            Text(app.t("exH")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).frame(minHeight: 56)
            searchField
            FeedBanner()
            ScrollView {
                if active {
                    results
                } else if searching {
                    suggestions
                } else {
                    home
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(p.canvas)
        .sheet(isPresented: $showFilters) {
            FiltersSheet(filters: $app.explore).environmentObject(app).environment(\.palette, p)
        }
    }

    private func clear() {
        app.explore = Filters()
        resultsMode = false
        mapMode = false
        searching = false
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(p.ink2)
                TextField(app.t("searchPh"), text: $app.explore.query)
                    .accessibilityIdentifier("explore.search")
                    .font(LZFont.body(16))
                    .focused($searching)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .onSubmit {
                        let q = app.explore.query.trimmingCharacters(in: .whitespaces)
                        if !q.isEmpty && !recent.contains(q) { recent.insert(q, at: 0) }
                    }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(p.card, in: Capsule())
            .overlay { Capsule().strokeBorder(p.ink2, lineWidth: 1.5) }
            if active || searching {
                Button(app.t("cancel")) { clear() }.buttonStyle(LZButtonStyle(kind: .text, fullWidth: false))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    // MARK: Home

    private func preset(_ change: (inout Filters) -> Void) {
        var f = Filters()
        change(&f)
        app.explore = f
        resultsMode = true
        searching = false
    }

    private var home: some View {
        let live = app.filtered(Filters())      // not cancelled, not over
        return VStack(alignment: .leading, spacing: 24) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Demo.categories) { c in
                        Chip(label: c.names[app.langIndex], symbol: c.symbol) { app.open(.category(c.id)) }
                    }
                }
                .padding(.horizontal, 16)
            }
            shelf(app.t("tonight"), live.filter { app.isTonight($0) }, Filters(when: .today))
            shelf(app.t("free"), live.filter { $0.price.type == .free }, Filters(price: .free))
            shelf(app.t("kidsOk"), live.filter { $0.kids }, Filters(kids: true))
            shelf(app.t("shelfWeekend"), app.filtered(Filters(when: .weekend)), Filters(when: .weekend))
            Button { app.open(.submit) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus").font(.system(size: 18, weight: .bold)).foregroundStyle(p.canvas).frame(width: 44, height: 44).background(p.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Text(app.t("addCta")).font(LZFont.body(16, 700)).foregroundStyle(p.ink).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(p.ink2)
                }
                .padding(16)
                .overlay { RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous).strokeBorder(p.ink2, style: StrokeStyle(lineWidth: 2, dash: [6, 5])) }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, LZ.margin)
        }
        .padding(.top, 8)
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private func shelf(_ title: String, _ all: [Event], _ filters: Filters) -> some View {
        // A shelf is a taste, "Skatīt visus" has the rest: every card loads its poster at once.
        let list = app.soonestFirst(all, filters).prefix(12)
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
                    Spacer()
                    Button(app.t("seeAll")) { preset { $0 = filters } }.buttonStyle(LZButtonStyle(kind: .text, fullWidth: false))
                }
                .padding(.horizontal, LZ.margin)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(list) { e in
                            Button { app.open(.event(e.id)) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    PosterView(event: e, fit: false).frame(width: 208, height: 148)
                                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                        .zoomSource(e.id, ns)
                                    Text(e.title).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink).lineLimit(2).multilineTextAlignment(.leading)
                                    Text([app.dateLine(app.shownSession(e, filters)), app.cityName(e.city)].filter { !$0.isEmpty }.joined(separator: " · ")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2).lineLimit(1)
                                    HStack(spacing: 4) {
                                        PricePill(event: e)
                                        StatusPills(event: e)
                                    }
                                }
                                .frame(width: 208, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionLabel(text: app.t("suggested"))
            FlowLayout {
                Chip(label: app.t("sug1"), symbol: "magnifyingglass") { preset { $0.cats = ["music"]; $0.cities = ["riga"] } }
                Chip(label: app.t("sug2"), symbol: "magnifyingglass") { preset { $0.query = app.t("sug2") } }
                Chip(label: app.t("sug3"), symbol: "magnifyingglass") { preset { $0.kids = true } }
            }
            if !recent.isEmpty {
                HStack {
                    SectionLabel(text: app.t("recent"))
                    Button(app.t("clearRecent")) { recent = [] }.buttonStyle(LZButtonStyle(kind: .text, fullWidth: false))
                }
                ForEach(recent.prefix(4), id: \.self) { r in
                    Button {
                        app.explore.query = r
                        searching = false
                    } label: {
                        Label(r, systemImage: "clock").font(LZFont.body(16, 600)).foregroundStyle(p.ink).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, LZ.margin)
        .padding(.top, 8)
    }

    // MARK: Results

    private var results: some View {
        let list = app.exploreResults(sort: sort)
        let sortKey = ["best": "sortBest", "soon": "sortSoon", "cheap": "sortCheap"][sort] ?? "sortBest"
        // Lazy: a search can list hundreds of rows, each with a poster to download.
        return LazyVStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Chip(label: app.t("filters"), symbol: "slider.horizontal.3", isOn: app.explore.extraCount > 0 || !app.explore.cities.isEmpty || app.explore.when != .any) { showFilters = true }
                if Features.mapView {
                    Picker("", selection: $mapMode) {
                        Text(app.t("listV")).tag(false)
                        Text(app.t("mapV")).tag(true)
                    }
                    .pickerStyle(.segmented)
                } else {
                    Spacer(minLength: 0)
                }
                Menu {
                    Button(app.t("sortBest")) { sort = "best" }
                    Button(app.t("sortSoon")) { sort = "soon" }
                    Button(app.t("sortCheap")) { sort = "cheap" }
                    Button("\(app.t("sortNear")) — \(app.t("sortNearOff"))") {}.disabled(true)
                } label: {
                    Image(systemName: "arrow.up.arrow.down").font(.system(size: 16, weight: .semibold)).foregroundStyle(p.ink).frame(width: 44, height: 44)
                        .background(p.card, in: Circle()).overlay { Circle().strokeBorder(p.line, lineWidth: 1.5) }
                }
                .accessibilityLabel(app.t("sort"))
            }
            if list.isEmpty {
                EmptyStateView(title: app.t("noResH"), text: app.t("noResP")) {
                    Image(systemName: "magnifyingglass").font(.system(size: 30, weight: .bold)).foregroundStyle(p.ink)
                } actions: {
                    Button(app.t("reset")) { clear() }.buttonStyle(LZButtonStyle(kind: .secondary))
                    Button(app.t("addCta")) { app.open(.submit) }.buttonStyle(LZButtonStyle(kind: .text))
                }
                .padding(.top, 40)
            } else if mapMode {
                ResultsMap(events: list, ns: ns)
            } else {
                Text("\(app.t("results", ["n": "\(list.count)"])) · \(app.t(sortKey))").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                ForEach(list) { e in EventRow(event: e, ns: ns, filters: app.explore) }
                if sort == "cheap" && list.contains(where: { $0.price.type == .unknown }) {
                    Text(app.t("unknownLast")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                }
            }
        }
        .padding(.horizontal, LZ.margin)
        .padding(.bottom, 24)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: list.map { $0.id })
    }
}

/// MapKit with one counted pin per city. Events without coordinates are listed in a note, never guessed.
struct ResultsMap: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let events: [Event]
    var ns: Namespace.ID
    @State private var picked: String? = nil

    var body: some View {
        let geo = events.filter { $0.hasGeo }
        let cities = Demo.cities.filter { c in geo.contains { $0.city == c.id } }
        let missing = events.count - geo.count
        VStack(alignment: .leading, spacing: 12) {
            Map(initialPosition: .region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 56.88, longitude: 24.6), span: MKCoordinateSpan(latitudeDelta: 3.2, longitudeDelta: 7.6)))) {
                ForEach(cities) { c in
                    Annotation(c.name, coordinate: CLLocationCoordinate2D(latitude: c.lat, longitude: c.lon)) {
                        Button {
                            Haptics.tick()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { picked = c.id }
                        } label: {
                            Text("\(geo.filter { $0.city == c.id }.count)")
                                .font(LZFont.body(14, 700, .subheadline))
                                .foregroundStyle(picked == c.id ? p.onBrand : p.canvas)
                                .frame(width: 36, height: 36)
                                .background(picked == c.id ? p.brand : p.ink, in: Circle())
                                .overlay { Circle().strokeBorder(p.canvas, lineWidth: 2.5) }
                                .scaleEffect(picked == c.id ? 1.2 : 1)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("\(c.name): \(geo.filter { $0.city == c.id }.count)")
                    }
                }
            }
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            Text(app.t("demoNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            if missing > 0 { BannerView(kind: .info, symbol: "info.circle", text: app.t("noGeo", ["n": "\(missing)"])) }
            if let id = picked {
                Text(app.cityName(id)).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
                ForEach(geo.filter { $0.city == id }) { e in EventRow(event: e, ns: ns) }
            }
        }
    }
}

struct CategoryView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let catId: String
    var ns: Namespace.ID

    var body: some View {
        let list = app.soonestFirst(app.filtered(Filters(cats: [catId])), Filters())
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Text(app.t("catPg")).font(LZFont.body(16)).foregroundStyle(p.ink2)
                if let subs = Demo.subcategories[catId] {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) { ForEach(subs, id: \.self) { Pill(text: $0, kind: .line) } }
                    }
                }
                Button {
                    app.filters.cats = [catId]
                    app.pathExplore = []
                    app.tab = .discover
                } label: { Label(app.t("swipeCat"), systemImage: "rectangle.stack") }
                    .buttonStyle(LZButtonStyle(kind: .secondary))
                if list.isEmpty {
                    Text(app.t("noMatchH")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                }
                ForEach(list) { e in EventRow(event: e, ns: ns) }
            }
            .padding(LZ.margin)
        }
        .background(p.canvas)
        .navigationTitle(app.cat(catId))
        .navigationBarTitleDisplayMode(.inline)
    }
}
