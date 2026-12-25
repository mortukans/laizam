import SwiftUI
import SafariServices
import MapKit
import EventKitUI

struct RouteView: View {
    @EnvironmentObject private var app: AppState
    let route: Route
    var ns: Namespace.ID

    var body: some View {
        switch route {
        case .event(let id):
            if let e = app.event(id) {
                EventDetailView(event: e).zoomDestination(id, ns)
            } else {
                EventGoneView()
            }
        case .category(let id): CategoryView(catId: id, ns: ns)
        case .settings(let page): SettingsView(page: page)
        case .submit: SubmitEventView()
        case .submissions: SubmissionsView()
        case .surfaces: SurfacesView()
        }
    }
}

/// The event left the feed while its page was open (STATE_MATRIX "Deleted event").
struct EventGoneView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    var body: some View {
        EmptyStateView(title: app.t("goneH"), text: app.t("goneP")) {
            Image(systemName: "ticket").font(.system(size: 30, weight: .bold)).foregroundStyle(p.ink)
        } actions: {
            Button(app.t("readyCta")) {
                app.pathDiscover = []
                app.pathExplore = []
                app.pathPlans = []
                app.tab = .discover
            }
            .buttonStyle(LZButtonStyle())
        }
        .background(p.canvas)
    }
}

enum DetailSheet: String, Identifiable {
    case sessions, report, share, calendar, external
    var id: String { rawValue }
}

struct EventDetailView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let event: Event
    @State private var sheet: DetailSheet? = nil
    @State private var web: WebLink? = nil
    /// 0 over the hero → 1 once scrolled 270 pt; fades between 230 and 270 pt.
    @State private var band: CGFloat = 0
    @State private var showMenu = false
    @State private var showPoster = false
    @State private var expanded = false

    private var plan: Plan? { app.plans[event.id] }

    var body: some View {
        let s = app.planSession(event)
        ScrollView {
            VStack(spacing: 0) {
                Button { showPoster = true } label: {
                    PosterView(event: event, whole: true).frame(height: 300).frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(app.t("posterView"))
                content(s)
            }
            .background(GeometryReader { g in
                Color.clear.preference(key: DetailScrollKey.self, value: g.frame(in: .named("detailScroll")).minY)
            })
        }
        .coordinateSpace(name: "detailScroll")
        .onPreferenceChange(DetailScrollKey.self) { y in
            let next = min(1, max(0, (-y - 230) / 40))
            if abs(next - band) > 0.01 { withAnimation(.easeOut(duration: 0.2)) { band = next } }
        }
        .ignoresSafeArea(edges: .top)
        // iOS 26 keeps the system bar as see-through glass, so the band is drawn by us behind the
        // system toolbar buttons (kept, so the edge swipe-back still works).
        .overlay(alignment: .top) {
            GeometryReader { g in
                VStack(spacing: 0) {
                    Text(event.title)
                        .font(LZFont.display(15, 600, .headline))
                        .foregroundStyle(p.ink)
                        .lineLimit(1)
                        .padding(.horizontal, 110)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    Rectangle().fill(p.line).frame(height: 1.5)
                }
                .padding(.top, g.safeAreaInsets.top)
                .background(p.canvas)
                .frame(maxWidth: .infinity, alignment: .top)
                .ignoresSafeArea(edges: .top)
                .opacity(band)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .background(p.canvas)
        .safeAreaInset(edge: .bottom) { bottomBar(s) }
        .navigationBarTitleDisplayMode(.inline)
        // Transparent over the hero; solid canvas bar with the title once the hero has scrolled away.
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { sheet = .share } label: { Image(systemName: "square.and.arrow.up") }.accessibilityLabel(app.t("share"))
                Button {
                    if plan == nil { app.setInterested(event) } else { showMenu = true }
                } label: { Image(systemName: plan == nil ? "heart" : "heart.fill") }
                    .accessibilityLabel(app.t(plan == nil ? "interested" : "change"))
            }
        }
        .confirmationDialog(event.title, isPresented: $showMenu, titleVisibility: .visible) { menu }
        .sheet(item: $sheet) { which in
            sheetView(which).environmentObject(app).environment(\.palette, p)
        }
        .sheet(item: $web) { SafariView(url: $0.url).ignoresSafeArea() }
        .fullScreenCover(isPresented: $showPoster) {
            ZStack(alignment: .topTrailing) {
                Color(hex: "#0B0816").ignoresSafeArea()
                PosterView(event: event, whole: true).ignoresSafeArea()
                IconButton(symbol: "xmark", label: app.t("close")) { showPoster = false }.padding(16)
            }
            .environment(\.palette, p)
        }
    }

    /// Feed events: their real coordinates. DEMO events: the city centre, as in the prototype.
    private var venueCoordinate: CLLocationCoordinate2D? {
        if let lat = event.lat, let lon = event.lon { return CLLocationCoordinate2D(latitude: lat, longitude: lon) }
        if event.isDemo, event.hasGeo, let c = Demo.cities.first(where: { $0.id == event.city }) {
            return CLLocationCoordinate2D(latitude: c.lat, longitude: c.lon)
        }
        return nil
    }

    /// "Ticketshop · ticketshop.lv" for feed events; the DEMO line otherwise.
    private var sourceLine: String {
        guard !event.isDemo else { return app.t("srcDemo") }
        let host = event.sourceURL?.host()?.replacingOccurrences(of: "www.", with: "")
        return [event.sourceName, host].compactMap { $0 }.joined(separator: " · ")
    }

    /// Real links open in Safari View Controller (closing it returns here); DEMO events have none.
    private func openExternal(_ url: URL?) {
        if let url { web = WebLink(url: url) } else { sheet = .external }
    }

    // MARK: Content

    private func content(_ s: EventSession) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            FlowLayout {
                ForEach(event.cats, id: \.self) { Pill(text: app.cat($0), kind: .line) }
                if let sub = event.sub { Pill(text: sub, kind: .line) }
                if let age = event.age { Pill(text: age, kind: .ink) }
                if app.isTonight(event) && event.status == .scheduled { Pill(text: app.t("tonight"), kind: .ink) }
                StatusPills(event: event)
            }
            Text(event.title).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
            if event.status == .cancelled {
                BannerView(kind: .err, symbol: "exclamationmark.triangle", title: app.t("cancelBanner"), text: "\(app.t("cancelP")) \(sourceLine)")
            }
            if event.status == .postponed, let was = event.wasDate {
                BannerView(kind: .warn, symbol: "clock", title: "\(app.t("postBanner")): \(app.longDate(s.date))", text: app.t("postP", ["d": app.shortDate(was)]))
            }
            fact("calendar", app.dateLine(s), app.timeLine(s) ?? app.t("timeUnknown"), muted: app.timeLine(s) == nil)
            fact("mappin.and.ellipse", app.placeLine(event), event.addr.isEmpty ? nil : event.addr)
            fact("ticket", app.priceText(event), event.limited ? app.t("limited") : nil)
            if app.openSessions(event).count > 1 { sessionsBlock }
            whereBlock
            if !event.desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { aboutBlock }
            if event.status != .cancelled { ticketsBlock }
            block(app.t("dOrg")) { Text(event.org).font(LZFont.body(16, 600)).foregroundStyle(p.ink) }
            sourceBlock
            Button { sheet = .report } label: { Label(app.t("report"), systemImage: "flag") }
                .buttonStyle(LZButtonStyle(kind: .link, fullWidth: false))
        }
        .padding(.horizontal, LZ.margin)
        .padding(.top, 16)
        .padding(.bottom, 28)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Poster-driven wash (§3): decorative, text keeps token colours.
        .background(alignment: .top) {
            LinearGradient(colors: [Color(hex: event.accent).opacity(0.18), Color(hex: event.accent).opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 220)
        }
    }

    private func fact(_ symbol: String, _ title: String, _ sub: String?, muted: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundStyle(p.ink).frame(width: 40, height: 40)
                .background(p.tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
                if let sub { Text(sub).font(LZFont.body(14, 500, .footnote)).italic(muted).foregroundStyle(p.ink2) }
            }
        }
    }

    private func block<V: View>(_ title: String, @ViewBuilder _ inner: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: title)
            inner()
        }
    }

    private var sessionsBlock: some View {
        block(app.t("dWhen")) {
            VStack(spacing: 0) {
                ForEach(app.openSessions(event)) { x in
                    Button {
                        if event.status != .cancelled { app.setGoing(event, session: x.id) }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "clock").foregroundStyle(p.ink2)
                            Text("\(app.longDate(x.date)) · \(app.timeLine(x) ?? app.t("timeUnknown"))").font(LZFont.body(16, 600)).foregroundStyle(p.ink).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            if plan?.sessionId == x.id { Pill(text: app.t("going"), kind: .going, symbol: "checkmark") } else { Image(systemName: "chevron.right").foregroundStyle(p.ink2) }
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(event.status == .cancelled)
                }
            }
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
        }
    }

    private var whereBlock: some View {
        block(app.t("dWhere")) {
            if let coordinate = venueCoordinate {
                Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)))) {
                    Marker(event.venue, coordinate: coordinate).tint(p.brand)
                }
                .frame(height: 160)
                .background(p.infoTint)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .allowsHitTesting(false)
                .accessibilityLabel("\(app.t("mapV")): \(app.placeLine(event))")
            }
            // Without coordinates there is no pin, but Apple Maps can still look up the address.
            if let url = Directions.url(event, city: app.cityName(event.city)) {
                Button { openURL(url) } label: { Label(app.t("route"), systemImage: "location.north.fill") }
                    .buttonStyle(LZButtonStyle(kind: .secondary))
                    .accessibilityIdentifier("detail.route")
            } else if venueCoordinate == nil {
                Text(app.placeLine(event)).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
            }
        }
    }

    private var aboutBlock: some View {
        block(app.t("dAbout")) {
            if app.lang != "lv" { Pill(text: "\(app.t("origLang")) · LV", kind: .line) }
            Text(event.desc).font(LZFont.body(16)).foregroundStyle(p.ink).lineLimit(expanded ? nil : 3)
            if event.desc.count > 120 { Button(app.t(expanded ? "readLess" : "readMore")) { withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() } }
                .buttonStyle(LZButtonStyle(kind: .link, fullWidth: false)) }
        }
    }

    private var ticketsBlock: some View {
        block(app.t("dTickets")) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(app.priceText(event)).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink)
                    Spacer()
                    Image(systemName: "ticket").foregroundStyle(p.ink)
                }
                Text(app.t("ticketNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                Button { openExternal(app.planSession(event).ticketURL ?? event.ticketURL) } label: {
                    Label(app.t(event.price.type == .free ? "official" : "checkTickets"), systemImage: "arrow.up.right.square")
                }
                .buttonStyle(LZButtonStyle(kind: .secondary))
            }
            .padding(16)
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
        }
    }

    private var sourceBlock: some View {
        block(app.t("dSource")) {
            Button { openExternal(event.sourceURL) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "globe").foregroundStyle(p.ink)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sourceLine).font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                        Text(app.verifiedDay(event).map { app.t("verified", ["d": app.shortDate($0)]) } ?? app.t("notVerified"))
                            .font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.right.square").foregroundStyle(p.ink2)
                }
                .padding(12)
                .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Bottom bar — none → Interesē · interested → heart + Plānoju iet · going → status + Mainīt

    private func bottomBar(_ s: EventSession) -> some View {
        HStack(spacing: 10) {
            if event.status == .cancelled {
                Text(app.t("cancelBanner")).font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                Spacer()
                if plan != nil {
                    Button(app.t("remove")) { app.removePlan(event) }.buttonStyle(LZButtonStyle(kind: .secondary, fullWidth: false))
                }
            } else if let plan {
                if plan.status == .interested {
                    Button { showMenu = true } label: {
                        Image(systemName: "heart.fill").font(.system(size: 18, weight: .bold)).foregroundStyle(p.onBrand).frame(width: 54, height: 54)
                            .background(p.brand, in: RoundedRectangle(cornerRadius: LZ.rButton, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(app.t("savedI")). \(app.t("change"))")
                    Button { goTapped() } label: { Label(app.t("going"), systemImage: "checkmark") }.buttonStyle(LZButtonStyle(kind: .going))
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(app.t("youGo"), systemImage: "checkmark").font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                        Text("\(app.dateLine(s))\(app.timeLine(s).map { " · \($0)" } ?? "")").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                    }
                    Spacer()
                    Button(app.t("change")) { showMenu = true }.buttonStyle(LZButtonStyle(kind: .secondary, fullWidth: false))
                }
            } else {
                Button { app.setInterested(event) } label: { Label(app.t("interested"), systemImage: "heart.fill") }.buttonStyle(LZButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(p.card.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(p.line).frame(height: 1.5) }
    }

    private func goTapped() {
        if !app.setGoing(event) { sheet = .sessions }
    }

    @ViewBuilder private var menu: some View {
        if plan?.status == .interested && event.status != .cancelled {
            Button(app.t("going")) { goTapped() }
        }
        if plan?.status == .going && app.openSessions(event).count > 1 {
            Button(app.t("changeSession")) { sheet = .sessions }
        }
        if plan?.status == .going {
            Button(app.t("backToI")) { app.backToInterested(event) }
        }
        Button(app.t("addCal")) { sheet = .calendar }
        Button(app.t("share")) { sheet = .share }
        Button(app.t("remove"), role: .destructive) { app.removePlan(event) }
        Button(app.t("cancel"), role: .cancel) {}
    }

    @ViewBuilder private func sheetView(_ which: DetailSheet) -> some View {
        switch which {
        case .sessions: SessionSheet(event: event).presentationDetents([.medium, .large])
        case .report: ReportSheet().presentationDetents([.medium, .large])
        case .share: ShareTicketSheet(event: event).presentationDetents([.large])
        case .calendar: CalendarExportSheet(event: event).presentationDetents([.medium, .large])
        case .external: ExternalLinkSheet().presentationDetents([.medium])
        }
    }
}

// MARK: - Sheets

struct SheetScaffold<Content: View, Footer: View>: View {
    @Environment(\.palette) private var p
    let title: String
    @ViewBuilder var content: () -> Content
    @ViewBuilder var footer: () -> Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink)
            // Long session lists and large text scroll; the buttons below stay in reach.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 8) { footer() }
        }
        .padding(LZ.margin)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(p.canvas)
        .presentationDragIndicator(.visible)
    }
}

struct SessionSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss
    let event: Event

    var body: some View {
        SheetScaffold(title: app.t("pickSession")) {
            Text(app.t("pickSessionP")).font(LZFont.body(16)).foregroundStyle(p.ink2)
            VStack(spacing: 0) {
                ForEach(app.openSessions(event)) { x in
                    Button {
                        dismiss()
                        app.setGoing(event, session: x.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "clock").foregroundStyle(p.ink2)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.longDate(x.date)).font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                                Text(app.timeLine(x) ?? app.t("timeUnknown")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                            }
                            Spacer()
                            Image(systemName: app.plans[event.id]?.sessionId == x.id ? "checkmark" : "chevron.right").foregroundStyle(p.ink)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 64)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
        } footer: {
            EmptyView()
        }
    }
}

struct ReportSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss
    @State private var pick: String? = nil

    var body: some View {
        SheetScaffold(title: app.t("repH")) {
            VStack(spacing: 0) {
                ForEach(["rep1", "rep2", "rep3", "rep4", "rep5"], id: \.self) { r in
                    Button { pick = r } label: {
                        HStack {
                            Text(app.t(r)).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
                            Spacer()
                            if pick == r { Image(systemName: "checkmark").foregroundStyle(p.ink) }
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 52)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
        } footer: {
            Button(app.t("repSend")) {
                dismiss()
                app.showToast(app.t("repThanks"))
            }
            .buttonStyle(LZButtonStyle())
            .disabled(pick == nil)
        }
    }
}

struct ExternalLinkSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Production: present SFSafariViewController with the official URL; closing it returns here.
        SheetScaffold(title: app.t("extH")) {
            Label("example.com/demo-event", systemImage: "lock").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            Text(app.t("extP")).font(LZFont.body(16)).foregroundStyle(p.ink)
        } footer: {
            Button(app.t("extBack")) { dismiss() }.buttonStyle(LZButtonStyle())
        }
    }
}

struct CalendarExportSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss
    let event: Event
    @State private var editing = false

    var body: some View {
        let s = app.planSession(event)
        let known = app.timeLine(s) != nil
        SheetScaffold(title: app.t("calPrevH")) {
            VStack(alignment: .leading, spacing: 8) {
                Text(event.title).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
                MetaLine(symbol: "calendar", text: app.longDate(s.date))
                MetaLine(symbol: "clock", text: app.timeLine(s) ?? app.t("timeUnknown"))
                MetaLine(symbol: "mappin.and.ellipse", text: app.placeLine(event))
            }
            .padding(16)
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
            if !known { BannerView(kind: .warn, symbol: "exclamationmark.triangle", text: app.t("calNoTime")) }
        } footer: {
            Button(app.t(known ? "addCal" : "calAsReminder")) {
                editing = true
            }
            .buttonStyle(LZButtonStyle())
            .accessibilityIdentifier("calendar.add")
            // The system's own editor: the user checks the entry and saves it, no calendar access needed.
            .sheet(isPresented: $editing) {
                CalendarEditor(entry: CalendarEntry(event: event, session: s, place: app.placeLine(event), unknownTime: app.t("timeUnknown"))) { saved in
                    editing = false
                    guard saved else { return }
                    dismiss()
                    app.showToast(app.t("calAdded"), symbol: "calendar")
                }
                .ignoresSafeArea()
            }
            if !known { Button(app.t("calWait")) { dismiss() }.buttonStyle(LZButtonStyle(kind: .secondary)) }
        }
    }
}

/// What goes into the calendar. An unknown start time never becomes an all-day event: it is a
/// 15-minute reminder at 09:00 that says so in its title.
struct CalendarEntry {
    let title: String
    let start: Date
    let end: Date
    let location: String
    let url: URL?

    init(event: Event, session s: EventSession, place: String, unknownTime: String) {
        let day = max(s.date, s.until == nil ? s.date : DateKit.today)
        func at(_ clock: String, _ day: Date) -> Date {
            let m = DateKit.minutes(clock)
            return DateKit.calendar.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) ?? day
        }
        if s.precision == .exact, let from = s.start {
            title = event.title
            start = at(from, day)
            if let to = s.end {
                var finish = at(to, day)
                if finish <= start { finish = DateKit.calendar.date(byAdding: .day, value: 1, to: finish) ?? finish }
                end = finish
            } else {
                end = start.addingTimeInterval(2 * 3600)
            }
        } else {
            title = "\(event.title) (\(unknownTime.lowercased()))"
            start = at("09:00", day)
            end = start.addingTimeInterval(15 * 60)
        }
        location = event.addr.isEmpty ? place : (event.addr.contains(event.venue) ? event.addr : "\(event.venue), \(event.addr)")
        url = event.sourceURL ?? event.ticketURL
    }
}

struct CalendarEditor: UIViewControllerRepresentable {
    let entry: CalendarEntry
    let onEnd: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onEnd) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let e = EKEvent(eventStore: store)
        e.title = entry.title
        e.startDate = entry.start
        e.endDate = entry.end
        e.timeZone = DateKit.calendar.timeZone
        e.isAllDay = false
        e.location = entry.location
        e.url = entry.url
        let vc = EKEventEditViewController()
        vc.eventStore = store
        vc.event = e
        vc.editViewDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onEnd: (Bool) -> Void
        init(_ onEnd: @escaping (Bool) -> Void) { self.onEnd = onEnd }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onEnd(action == .saved)
        }
    }
}

/// Apple Maps directions: the exact coordinates when the source has them, otherwise its address.
enum Directions {
    static func url(_ e: Event, city: String) -> URL? {
        var target: String
        if let lat = e.lat, let lon = e.lon {
            target = "\(lat),\(lon)"
        } else {
            // A street number is enough for Maps; a bare street or park needs the venue's name too.
            let hasNumber = e.addr.rangeOfCharacter(from: .decimalDigits) != nil
            var parts = hasNumber || e.addr.contains(e.venue) ? [e.addr] : [e.venue, e.addr]
            // An address that names the country already names its own town ("…, Līgatne, Latvija").
            if !city.isEmpty && !parts.joined().localizedCaseInsensitiveContains(city) && !e.addr.contains("Latvija") { parts.append(city) }
            target = parts.filter { !$0.isEmpty }.joined(separator: ", ")
            guard !target.isEmpty, target != city else { return nil }
            if !target.contains("Latvija") { target += ", Latvija" }
        }
        var c = URLComponents(string: "https://maps.apple.com/")
        // URLComponents leaves "+" alone and Maps reads it as a space; "&" and "#" are escaped for us.
        c?.queryItems = [URLQueryItem(name: "daddr", value: target)]
        let query = c?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        c?.percentEncodedQuery = query
        return c?.url
    }
}

/// The 9:16 ticket image. Takes plain values because ImageRenderer does not inherit the environment.
struct StoryTicket: View {
    let event: Event
    let dateText: String
    let placeText: String
    let stampText: String
    let going: Bool

    var body: some View {
        let fg = Color(hex: event.fg)
        VStack(spacing: 0) {
            PosterView(event: event)
            Line().stroke(fg.opacity(0.5), style: StrokeStyle(lineWidth: 2.5, dash: [7, 6])).frame(height: 2.5)
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title).font(LZFont.display(22, 700, .title3)).lineLimit(4)
                Text(dateText).font(LZFont.body(17, 600))
                Text(placeText).font(LZFont.body(17, 400)).opacity(0.85)
                HStack {
                    Text("laižam!").font(LZFont.display(24, 900, .title2)).tracking(-1)
                    Spacer()
                    Label(stampText, systemImage: going ? "checkmark" : "heart.fill")
                        .font(LZFont.display(15, 900, .headline))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(fg, lineWidth: 3) }
                        .rotationEffect(.degrees(-7))
                }
                .padding(.top, 8)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(fg)
        .background(Color(hex: event.bg))
    }
}

struct ShareTicketSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let event: Event
    @State private var rendered: UIImage? = nil

    private var ticket: StoryTicket {
        let s = app.planSession(event)
        let going = app.plans[event.id]?.status == .going
        return StoryTicket(event: event,
                           dateText: "\(app.dateLine(s))\(app.timeLine(s).map { " · \($0)" } ?? "")",
                           placeText: app.placeLine(event),
                           stampText: app.t(going ? "stampGo" : "stampI"),
                           going: going)
    }

    var body: some View {
        SheetScaffold(title: app.t("share")) {
            ticket
                .frame(width: 212, height: 376)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: Color(hex: "#1A1333").opacity(0.15), radius: 14, y: 8)
                .frame(maxWidth: .infinity)
            Text(app.t("shareP")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2).multilineTextAlignment(.center).frame(maxWidth: .infinity)
        } footer: {
            if let img = rendered {
                ShareLink(item: Image(uiImage: img), preview: SharePreview(event.title, image: Image(uiImage: img))) {
                    Label(app.t("shareStory"), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(LZButtonStyle())
            }
            Button(app.t("copyLink")) {
                // There is no LAIŽAM! web page yet: share the event's own page.
                UIPasteboard.general.string = (event.sourceURL ?? event.ticketURL)?.absoluteString ?? "https://laizam.example/e/\(event.id)"
                app.showToast(app.t("linkCopied"))
            }
            .buttonStyle(LZButtonStyle(kind: .secondary))
        }
        .task {
            // The renderer draws once and does not wait for downloads: have the poster in memory first.
            if let url = event.imageURL { _ = await PosterCache.shared.load(url) }
            // 360×640 pt at 3× = 1080×1920 px.
            let renderer = ImageRenderer(content: ticket.frame(width: 360, height: 640))
            renderer.scale = 3
            rendered = renderer.uiImage
        }
    }
}

struct WebLink: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

/// In-app browser for official, ticket and source pages.
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}

private struct DetailScrollKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}
