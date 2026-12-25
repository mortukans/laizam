import SwiftUI

struct ProfileTab: View {
    @EnvironmentObject private var app: AppState
    @Namespace private var ns

    var body: some View {
        NavigationStack(path: $app.pathProfile) {
            ProfileScreen()
                .toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .navigationDestination(for: Route.self) { RouteView(route: $0, ns: ns) }
        }
    }
}

struct ProfileScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    var body: some View {
        let going = app.plans.values.filter { $0.status == .going }.count
        let interested = app.plans.count - going
        VStack(spacing: 0) {
            Text(app.t("tabProfile")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).frame(minHeight: 56)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Image(systemName: "person.fill").font(.system(size: 24)).foregroundStyle(p.canvas).frame(width: 60, height: 60).background(p.ink, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.t("hi")).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink)
                            Text(app.t("guest")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                        }
                    }
                    HStack(spacing: 10) {
                        counter(interested, app.t("statI"), p.ink)
                        counter(going, app.t("statG"), p.go)
                    }
                    stickers
                    group {
                        row("heart", app.t("pInt"), .settings(.interests), app.interests.isEmpty ? nil : "\(app.interests.count)")
                        row("mappin.and.ellipse", app.t("pCities"), .settings(.cities), app.cities.isEmpty ? nil : "\(app.cities.count)")
                        row("bell", app.t("pNotif"), .settings(.notifications))
                        row("plus", app.t("pAdd"), .submit, "V1.1")
                        row("list.bullet", app.t("mySubs"), .submissions, last: true)
                    }
                    group {
                        row("globe", app.t("pLang"), .settings(.language), app.lang.uppercased())
                        row("accessibility", app.t("pA11y"), .settings(.accessibility))
                        row("lock", app.t("pPriv"), .settings(.privacy))
                        row("questionmark.circle", app.t("pHelp"), .settings(.help), last: true)
                    }
                    group {
                        row("bell.badge", app.t("surfH"), .surfaces, "V1.1", last: true)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(app.t("signIn")).font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                        Text("\(app.t("signInP")) \(app.t("accSoon"))").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                        // Production: SignInWithAppleButton. Disabled until sync exists; guest mode must stay fully usable.
                        Button(app.t("accApple")) {}.buttonStyle(LZButtonStyle(kind: .secondary)).disabled(true)
                    }
                    .padding(16)
                    .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
                }
                .padding(.horizontal, LZ.margin)
                .padding(.bottom, 24)
            }
        }
        .background(p.canvas)
    }

    private func counter(_ n: Int, _ label: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(n)").font(LZFont.display(34, 900, .largeTitle)).foregroundStyle(color).contentTransition(.numericText()).animation(.spring(response: 0.4, dampingFraction: 0.7), value: n)
            Text(label).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }

    private var stickers: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(app.t("stickersH")).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
                Spacer()
                Pill(text: "\(app.stickers.count)/\(Sticker.all.count)", kind: app.stickers.isEmpty ? .line : .interested)
            }
            HStack {
                ForEach(Sticker.all) { s in
                    StickerBadge(sticker: s, locked: !app.stickers.contains(s.id))
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("\(app.t("stk_\(s.id)"))\(app.stickers.contains(s.id) ? "" : " (\(app.t("stkLocked")))")")
                }
            }
            Text(app.t("stickerNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
        }
        .padding(16)
        .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }

    private func group<V: View>(@ViewBuilder _ rows: () -> V) -> some View {
        VStack(spacing: 0) { rows() }
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }

    private func row(_ symbol: String, _ title: String, _ route: Route, _ value: String? = nil, last: Bool = false) -> some View {
        Button { app.open(route) } label: {
            HStack(spacing: 12) {
                Image(systemName: symbol).foregroundStyle(p.ink2).frame(width: 24)
                Text(title).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
                Spacer(minLength: 0)
                if let value { Text(value).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2) }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.ink2)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { if !last { Rectangle().fill(p.line).frame(height: 1.5) } }
        }
        .buttonStyle(.plain)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let page: SettingsPage
    @State private var confirmDelete = false
    @State private var askNotifications: String? = nil
    @State private var openFaq: Int? = nil
    @State private var feedback = ""

    private var title: String {
        switch page {
        case .interests: return app.t("pInt")
        case .cities: return app.t("pCities")
        case .language: return app.t("pLang")
        case .notifications: return app.t("pNotif")
        case .accessibility: return app.t("pA11y")
        case .privacy: return app.t("pPriv")
        case .help: return app.t("pHelp")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                switch page {
                case .interests:
                    BannerView(kind: .info, symbol: "info.circle", text: app.t("intNote"))
                    InterestGrid()
                case .cities:
                    CityPicker(selection: $app.cities)
                        // "Manas vietas" is what the deck shows; before, changing it here did nothing.
                        .onChange(of: app.cities) { _, cities in app.filters.cities = cities }
                case .language:
                    LanguagePicker()
                    if app.lang == "ru" {
                        Text("RU: черновик перевода, требуется вычитка носителем языка.").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                    }
                case .notifications: notifications
                case .accessibility: accessibility
                case .privacy: privacy
                case .help: help
                }
            }
            .padding(LZ.margin)
        }
        .background(p.canvas)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .alert(app.t("nAskH"), isPresented: Binding(get: { askNotifications != nil }, set: { if !$0 { askNotifications = nil } })) {
            // Production: after this rationale call UNUserNotificationCenter.requestAuthorization.
            Button(app.t("nAllow")) {
                app.notificationsAllowed = true
                if let key = askNotifications { app.notifications[key] = true }
            }
            Button(app.t("nLater"), role: .cancel) {}
        } message: {
            Text(app.t("nAskP"))
        }
        .confirmationDialog(app.t("confirmDel"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(app.t("delYes"), role: .destructive) {
                app.deleteAllData()
                app.showToast(app.t("done"))
            }
            Button(app.t("cancel"), role: .cancel) {}
        }
    }

    private func card<V: View>(@ViewBuilder _ inner: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 12) { inner() }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }

    private var notifications: some View {
        card {
            ForEach(["n1", "n2", "n3", "n4"], id: \.self) { key in
                Toggle(app.t(key), isOn: Binding(
                    get: { app.notifications[key] ?? false },
                    set: { on in
                        if on && !app.notificationsAllowed { askNotifications = key } else { app.notifications[key] = on }
                    }))
                .font(LZFont.body(16, 600))
                .foregroundStyle(p.ink)
            }
        }
    }

    private var accessibility: some View {
        VStack(alignment: .leading, spacing: 12) {
            card {
                if Features.sounds { Toggle(app.t("a11ySound"), isOn: $app.soundsOn).font(LZFont.body(16, 600)).foregroundStyle(p.ink) }
                Text(app.t("tonight")).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
                Picker(app.t("tonight"), selection: $app.duskMode) {
                    Text(app.t("optAuto")).tag("auto")
                    Text(app.t("optOn")).tag("on")
                    Text(app.t("optOff")).tag("off")
                }
                .pickerStyle(.segmented)
            }
            Text(app.t("a11yNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
        }
    }

    private var privacy: some View {
        VStack(alignment: .leading, spacing: 16) {
            BannerView(kind: .info, symbol: "lock", text: app.t("prLocal"))
            card {
                Text(app.t("prReset")).font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                Text(app.t("prResetP")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                Button(app.t("prReset")) {
                    app.resetPersonalisation()
                    app.showToast(app.t("done"))
                }
                .buttonStyle(LZButtonStyle(kind: .secondary))
            }
            Button { confirmDelete = true } label: { Label(app.t("prDelete"), systemImage: "trash") }
                .buttonStyle(LZButtonStyle(kind: .danger))
        }
    }

    private var help: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(spacing: 0) {
                ForEach(1...4, id: \.self) { i in
                    Button { withAnimation(.easeInOut(duration: 0.2)) { openFaq = openFaq == i ? nil : i } } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(app.t("faq\(i)q")).font(LZFont.body(16, 600)).foregroundStyle(p.ink).multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Image(systemName: openFaq == i ? "chevron.down" : "chevron.right").foregroundStyle(p.ink2)
                            }
                            if openFaq == i { Text(app.t("faq\(i)a")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2).multilineTextAlignment(.leading) }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
            SectionLabel(text: app.t("report"))
            TextField(app.t("fbPh"), text: $feedback, axis: .vertical)
                .lineLimit(4...8)
                .font(LZFont.body(16))
                .padding(14)
                .background(p.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(p.ink2, lineWidth: 1.5) }
            Button(app.t("repSend")) {
                feedback = ""
                app.showToast(app.t("repThanks"))
            }
            .buttonStyle(LZButtonStyle())
        }
    }
}

struct SubmissionsView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    private func kind(_ key: String) -> PillKind {
        switch key {
        case "stPub": return .going
        case "stRej": return .err
        case "stDraft": return .line
        default: return .warn
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(app.submissions) { s in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            Text(s.title).font(LZFont.display(15, 600, .headline)).foregroundStyle(p.ink)
                            Spacer(minLength: 8)
                            Pill(text: app.t(s.statusKey), kind: kind(s.statusKey))
                        }
                        if let r = s.reasonKey { Text(app.t(r)).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2) }
                        if s.statusKey == "stFix" || s.statusKey == "stDraft" {
                            Button { app.open(.submit) } label: { Label(app.t("edit"), systemImage: "pencil") }.buttonStyle(LZButtonStyle(kind: .secondary))
                        }
                    }
                    .padding(16)
                    .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
                }
                Button { app.open(.submit) } label: { Label(app.t("pAdd"), systemImage: "plus") }.buttonStyle(LZButtonStyle())
            }
            .padding(LZ.margin)
        }
        .background(p.canvas)
        .navigationTitle(app.t("mySubs"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Static design reference for the Live Activity, Dynamic Island and widgets (PREMIUM_LAYER.md §8).
/// The real ones need an ActivityKit + WidgetKit extension target, which a .swiftpm app cannot contain.
struct SurfacesView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    var body: some View {
        ScrollView {
            if let e = Demo.samples.first(where: { $0.id == "e01" }) {
                let s = app.nextSession(e)
                VStack(alignment: .leading, spacing: 12) {
                    SectionLabel(text: app.t("laLabel"))
                    VStack(spacing: 16) {
                        Text(app.longDate(DateKit.today)).font(LZFont.body(15, 400, .subheadline)).opacity(0.85)
                        Text("17:45").font(LZFont.display(56, 700, .largeTitle))
                        liveActivity(e, s).padding(14).background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .foregroundStyle(.white)
                    .padding(14)
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity)
                    .background(Color(hex: "#120E26"), in: RoundedRectangle(cornerRadius: 28, style: .continuous))

                    SectionLabel(text: "Dynamic Island")
                    HStack {
                        TickShape().stroke(Color(hex: "#FF6A33"), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)).frame(width: 22, height: 13)
                        Spacer()
                        Text("2:15").font(LZFont.display(13, 900, .footnote)).foregroundStyle(Color(hex: "#FF9466"))
                    }
                    .padding(.horizontal, 12)
                    .frame(width: 210, height: 38)
                    .background(.black, in: Capsule())
                    .frame(maxWidth: .infinity)

                    SectionLabel(text: app.t("wLabel"))
                    VStack(alignment: .leading) {
                        Text(app.t("nextUp").uppercased()).font(LZFont.body(11, 700, .caption2))
                        Spacer()
                        Text(e.title).font(LZFont.display(15, 700, .headline))
                        Text("\(app.t("tonight")) · \(app.timeLine(s) ?? "")").font(LZFont.body(12, 600, .caption1))
                    }
                    .foregroundStyle(Color(hex: e.fg))
                    .padding(14)
                    .frame(width: 150, height: 150, alignment: .leading)
                    .background(Color(hex: e.bg), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Text(app.t("demoNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                }
                .padding(LZ.margin)
            }
        }
        .background(p.canvas)
        .navigationTitle(app.t("surfH"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func liveActivity(_ e: Event, _ s: EventSession) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Thumb(event: e, size: 52, radius: 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.title).font(LZFont.display(15, 700, .headline)).lineLimit(1)
                    Text("\(e.venue) · \(app.timeLine(s) ?? "")").font(LZFont.body(13, 400, .footnote)).opacity(0.85).lineLimit(1)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) {
                    Text("2:15").font(LZFont.display(17, 900, .headline)).foregroundStyle(Color(hex: "#FF9466"))
                    Text(app.t("inTime")).font(LZFont.body(11, 400, .caption2)).opacity(0.85)
                }
            }
            ProgressView(value: 0.62).tint(Color(hex: "#FF6A33"))
        }
    }
}
