import SwiftUI

struct PlansTab: View {
    @EnvironmentObject private var app: AppState
    @Namespace private var ns

    var body: some View {
        NavigationStack(path: $app.pathPlans) {
            PlansScreen(ns: ns)
                .toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .navigationDestination(for: Route.self) { RouteView(route: $0, ns: ns) }
        }
    }
}

enum PlansViewMode: String, CaseIterable { case calendar, list, wallet }

struct PlansScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    var ns: Namespace.ID
    @AppStorage("plansMode") private var mode: PlansViewMode = .calendar
    @State private var filter: PlanStatus? = nil
    @State private var selected: Date = DateKit.today
    @State private var monthOffset = 0
    @State private var fanned = false
    @State private var menuEvent: Event? = nil
    @State private var sessionEvent: Event? = nil

    var body: some View {
        let all = app.plannedEvents(filter)
        VStack(spacing: 0) {
            Text(app.t("plH")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).frame(minHeight: 56)
            if app.plans.isEmpty {
                EmptyStateView(title: app.t("emptyH"), text: app.t("emptyP")) {
                    LottieBox(name: "empty_calendar", loop: true, width: 240, height: 189)
                } actions: {
                    Button(app.t("readyCta")) { app.tab = .discover }.buttonStyle(LZButtonStyle())
                }
            } else {
                controls
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(all.filter { $0.status == .cancelled }) { e in cancelledBanner(e) }
                        switch mode {
                        case .calendar: calendar(all)
                        case .list: list(all)
                        case .wallet: wallet(all)
                        }
                    }
                    .padding(.horizontal, LZ.margin)
                    .padding(.bottom, 24)
                }
            }
        }
        .background(p.canvas)
        .confirmationDialog(menuEvent?.title ?? "", isPresented: Binding(get: { menuEvent != nil }, set: { if !$0 { menuEvent = nil } }), titleVisibility: .visible) {
            if let e = menuEvent { menu(e) }
        }
        .sheet(item: $sessionEvent) { e in
            SessionSheet(event: e).environmentObject(app).environment(\.palette, p).presentationDetents([.medium, .large])
        }
        // The app was open over midnight: the calendar moves on to the new day.
        .onChange(of: app.dayKey) { _, _ in
            selected = DateKit.today
            monthOffset = 0
        }
    }

    private var controls: some View {
        VStack(spacing: 8) {
            Picker("", selection: $mode) {
                Text(app.t("vCal")).tag(PlansViewMode.calendar)
                Text(app.t("listV")).tag(PlansViewMode.list)
                Text(app.t("vWallet")).tag(PlansViewMode.wallet)
            }
            .pickerStyle(.segmented)
            // Scrolls sideways when large text makes the chips wider than the screen.
            ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 8) {
                Chip(label: app.t("fAll"), isOn: filter == nil) { filter = nil }
                Chip(label: app.t("interested"), symbol: "heart", isOn: filter == .interested) { filter = .interested }
                Chip(label: app.t("going"), symbol: "checkmark", isOn: filter == .going) { filter = .going }
            } }
        }
        .padding(.horizontal, LZ.margin)
        .padding(.bottom, 8)
    }

    private func cancelledBanner(_ e: Event) -> some View {
        Button { app.open(.event(e.id)) } label: {
            BannerView(kind: .err, symbol: "exclamationmark.triangle", title: app.t("cancelledSaved"), text: e.title)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func menu(_ e: Event) -> some View {
        let plan = app.plans[e.id]
        if plan?.status == .interested && e.status != .cancelled {
            Button(app.t("going")) { if !app.setGoing(e) { sessionEvent = e } }
        }
        if plan?.status == .going && app.openSessions(e).count > 1 {
            Button(app.t("changeSession")) { sessionEvent = e }
        }
        if plan?.status == .going {
            Button(app.t("backToI")) { app.backToInterested(e) }
        }
        Button(app.t("seeDetails")) { app.open(.event(e.id)) }
        Button(app.t("remove"), role: .destructive) { app.removePlan(e) }
        Button(app.t("cancel"), role: .cancel) {}
    }

    // MARK: Agenda — timed events first, unknown-time events in their own group

    @ViewBuilder
    private func agenda(_ events: [Event]) -> some View {
        let timed = events.filter { app.timeLine(app.planSession($0)) != nil }.sorted { (app.planSession($0).start ?? "") < (app.planSession($1).start ?? "") }
        let unknown = events.filter { app.timeLine(app.planSession($0)) == nil }
        ForEach(timed) { e in EventRow(event: e, ns: ns, planMode: true) { menuEvent = e } }
        if !unknown.isEmpty {
            Label(app.t("timeTba").uppercased(), systemImage: "clock").font(LZFont.body(12, 700, .caption1)).foregroundStyle(p.ink2).padding(.top, 4)
            ForEach(unknown) { e in EventRow(event: e, ns: ns, planMode: true) { menuEvent = e } }
        }
    }

    // MARK: Calendar

    private func calendar(_ all: [Event]) -> some View {
        let cal = DateKit.calendar
        let today = DateKit.today
        let comps = cal.dateComponents([.year, .month], from: today)
        let firstOfThisMonth = cal.date(from: comps) ?? today
        let month = cal.date(byAdding: .month, value: monthOffset, to: firstOfThisMonth) ?? today
        let gridStart = cal.date(byAdding: .day, value: -DateKit.weekdayIndex(month), to: month) ?? month
        let days: [Date] = (0..<42).compactMap { cal.date(byAdding: .day, value: $0, to: gridStart) }
        var byDay: [String: [Event]] = [:]
        for e in all { byDay[DateKit.key(app.planDate(e)), default: []].append(e) }
        let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
        let dayEvents = byDay[DateKit.key(selected)] ?? []

        return VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 8) {
                HStack {
                    IconButton(symbol: "chevron.left", label: app.t("back")) { withAnimation(.easeInOut(duration: 0.2)) { monthOffset -= 1 } }
                    Spacer()
                    Text(app.monthTitle(month)).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
                    Spacer()
                    IconButton(symbol: "chevron.right", label: app.t("next")) { withAnimation(.easeInOut(duration: 0.2)) { monthOffset += 1 } }
                }
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(app.weekdayHeaders, id: \.self) { h in
                        Text(h.uppercased()).font(LZFont.body(11, 700, .caption2)).foregroundStyle(p.ink2).frame(maxWidth: .infinity)
                    }
                    ForEach(days, id: \.self) { d in
                        dayCell(d, inMonth: cal.component(.month, from: d) == cal.component(.month, from: month), events: byDay[DateKit.key(d)] ?? [])
                    }
                }
                HStack(spacing: 16) {
                    legend(app.t("interested"), going: false)
                    legend(app.t("going"), going: true)
                }
            }
            .padding(12)
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))

            Text(app.relativeDay(selected)).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
            if dayEvents.isEmpty {
                Text(app.t("noDay")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            } else {
                agenda(dayEvents)
            }
        }
    }

    private func legend(_ text: String, going: Bool) -> some View {
        HStack(spacing: 4) {
            dot(going: going, onSelected: false)
            Text(text).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
        }
    }

    /// Ring = Interesē, filled dot = Plānoju iet. Shape differs, not only colour.
    @ViewBuilder
    private func dot(going: Bool, onSelected: Bool) -> some View {
        if going {
            Circle().fill(onSelected ? p.canvas : p.go).frame(width: 8, height: 8)
        } else {
            Circle().strokeBorder(p.brand, lineWidth: 2.5).frame(width: 8, height: 8)
        }
    }

    private func dayCell(_ d: Date, inMonth: Bool, events: [Event]) -> some View {
        let isToday = DateKit.key(d) == DateKit.key(DateKit.today)
        let isSelected = DateKit.key(d) == DateKit.key(selected)
        let going = events.filter { app.plans[$0.id]?.status == .going }.count
        let interested = events.count - going
        return Button {
            Haptics.tick()
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { selected = d }
        } label: {
            VStack(spacing: 3) {
                Text("\(DateKit.calendar.component(.day, from: d))").font(LZFont.body(15, 600, .subheadline)).foregroundStyle(isSelected ? p.canvas : p.ink)
                HStack(spacing: 3) {
                    if going > 0 { dot(going: true, onSelected: isSelected) }
                    if interested > 0 { dot(going: false, onSelected: isSelected) }
                }
                .frame(height: 8)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(isSelected ? p.ink : .clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay { if isToday && !isSelected { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(p.ink, lineWidth: 2) } }
            .opacity(inMonth ? 1 : 0.45)
            .scaleEffect(isSelected ? 1.04 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(app.longDate(d))\(events.isEmpty ? "" : ", \(app.t("interested")): \(interested), \(app.t("going")): \(going)")")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: List

    @ViewBuilder
    private func list(_ all: [Event]) -> some View {
        let wd = DateKit.weekdayIndex(DateKit.today)
        let today = all.filter { DateKit.diff(app.planDate($0)) <= 0 }
        let tomorrow = all.filter { DateKit.diff(app.planDate($0)) == 1 }
        let week = all.filter { let n = DateKit.diff(app.planDate($0)); return n > 1 && n <= 6 - wd }
        let later = all.filter { let n = DateKit.diff(app.planDate($0)); return n > 1 && n > 6 - wd }
        group("today", today)
        group("tomorrow", tomorrow)
        group("thisWeek", week)
        group("later", later)
    }

    @ViewBuilder
    private func group(_ key: String, _ events: [Event]) -> some View {
        if !events.isEmpty {
            Text(app.t(key)).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink).padding(.top, 8)
            agenda(events)
        }
    }

    // MARK: Wallet (§2): stacked tickets, soonest in front; tap to fan out

    private func wallet(_ all: [Event]) -> some View {
        let ordered = Array(all.reversed())
        return VStack(spacing: 12) {
            VStack(spacing: fanned ? 10 : -88) {
                ForEach(ordered) { e in
                    WalletTicket(event: e)
                        .zoomSource(e.id, ns)
                        .onTapGesture {
                            if fanned {
                                app.open(.event(e.id))
                            } else {
                                Haptics.impact(.light)
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) { fanned = true }
                            }
                        }
                }
            }
            Button(app.t(fanned ? "walletClose" : "walletOpen")) {
                Haptics.impact(.light)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) { fanned.toggle() }
            }
            .buttonStyle(LZButtonStyle(kind: .secondary))
        }
    }
}

struct WalletTicket: View {
    @EnvironmentObject private var app: AppState
    let event: Event

    var body: some View {
        let s = app.planSession(event)
        let fg = Color(hex: event.fg)
        let going = app.plans[event.id]?.status == .going
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(event.title).font(LZFont.display(15, 700, .headline)).lineLimit(1)
                Spacer(minLength: 0)
                stamp(going: going)
            }
            .padding(.horizontal, 16)
            .frame(height: 60)
            Line().stroke(fg, style: StrokeStyle(lineWidth: 2, dash: [6, 5])).frame(height: 2)
            HStack(spacing: 12) {
                Thumb(event: event, size: 56, radius: 12)
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(app.dateLine(s)) · \(app.timeLine(s) ?? app.t("timeTba"))").font(LZFont.body(14, 700, .subheadline)).lineLimit(2)
                    Text(app.placeLine(event)).font(LZFont.body(14, 400, .footnote)).opacity(0.85).lineLimit(1)
                }
                Spacer(minLength: 0)
                Text(app.priceText(event)).font(LZFont.display(13, 900, .footnote))
            }
            .padding(.horizontal, 16)
            .frame(height: 86)
        }
        .foregroundStyle(fg)
        .background(Color(hex: event.bg), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color(hex: "#1A1333").opacity(0.2), radius: 9, y: -4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(event.title), \(app.dateLine(s)), \(app.t(going ? "going" : "interested"))")
    }

    @ViewBuilder
    private func stamp(going: Bool) -> some View {
        Group {
            if event.status == .cancelled {
                Label(app.t("cancelled").uppercased(), systemImage: "xmark")
            } else if going {
                Label(app.t("stampGo"), systemImage: "checkmark")
            } else {
                Image(systemName: "heart.fill")
            }
        }
        .font(LZFont.display(11, 900, .caption1))
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color(hex: event.fg), lineWidth: 2.5) }
        .rotationEffect(.degrees(-7))
    }
}
