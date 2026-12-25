import SwiftUI

/// Welcome → language → places → interests → when and budget → swipe tutorial → guest account. Seven steps, three of them optional.
struct OnboardingView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @State private var step = 0
    @State private var showHow = false

    private var skippable: Bool { step == 3 || step == 4 }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                content
                    .padding(.horizontal, LZ.margin)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(step)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
            footer
        }
        .background(p.canvas)
        .sheet(isPresented: $showHow) {
            HowItWorksSheet().environmentObject(app).environment(\.palette, p).presentationDetents([.medium, .large])
        }
    }

    private func next() {
        Haptics.tick()
        if step >= 6 {
            app.filters.cities = app.cities
            withAnimation(.easeInOut(duration: 0.35)) { app.onboarded = true }
        } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { step += 1 }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            if step > 0 {
                IconButton(symbol: "chevron.left", label: app.t("back")) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { step -= 1 }
                }
                ProgressView(value: Double(step), total: 6).tint(p.brand)
            } else {
                Wordmark(size: 24)
                Spacer()
            }
            if skippable {
                Button(app.t("skipNow")) { next() }.buttonStyle(LZButtonStyle(kind: .text, fullWidth: false))
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
    }

    @ViewBuilder private var content: some View {
        switch step {
        case 0: welcome
        case 1: language
        case 2: places
        case 3: interests
        case 4: whenAndBudget
        case 5: ready
        default: account
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            switch step {
            case 0:
                Button(app.t("start")) { next() }.buttonStyle(LZButtonStyle()).accessibilityIdentifier("ob.primary")
                Button(app.t("obHow")) { showHow = true }.buttonStyle(LZButtonStyle(kind: .text))
            case 5:
                Button(app.t("readyCta")) { next() }.buttonStyle(LZButtonStyle()).accessibilityIdentifier("ob.primary")
            case 6:
                Button(app.t("accGuest")) { next() }.buttonStyle(LZButtonStyle()).accessibilityIdentifier("ob.primary")
                Button(app.t("accApple")) {}.buttonStyle(LZButtonStyle(kind: .secondary)).disabled(true)
                Text(app.t("accSoon")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            default:
                Button(step == 3 && !app.interests.isEmpty ? "\(app.t("next")) · \(app.interests.count)" : app.t("next")) { next() }.buttonStyle(LZButtonStyle()).accessibilityIdentifier("ob.primary")
            }
        }
        .padding(.horizontal, LZ.margin)
        .padding(.vertical, 8)
    }

    private func title(_ key: String, _ sub: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(app.t(key)).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
            if let sub { Text(app.t(sub)).font(LZFont.body(16)).foregroundStyle(p.ink2) }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 14) {
            PosterCollage().frame(height: 300).frame(maxWidth: .infinity)
            Text(app.t("obH1")).font(LZFont.display(34, 900, .largeTitle)).foregroundStyle(p.ink)
            Text(app.t("obP")).font(LZFont.body(16)).foregroundStyle(p.ink)
            Label(app.t("obTrust"), systemImage: "lock").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            if app.feedState == .demo { Text(app.t("demoNote")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2) }
        }
    }

    private var language: some View {
        VStack(alignment: .leading, spacing: 16) {
            title("langH")
            LanguagePicker()
        }
    }

    private var places: some View {
        VStack(alignment: .leading, spacing: 16) {
            title("cityH", "cityP")
            CityPicker(selection: $app.cities)
        }
    }

    private var interests: some View {
        VStack(alignment: .leading, spacing: 16) {
            title("intH", "intP")
            InterestGrid()
        }
    }

    private var whenAndBudget: some View {
        let whens: [(String, String)] = [("today", "today"), ("tomorrow", "tomorrow"), ("week", "wWeek"), ("weekends", "wWeekends"), ("evenings", "wEvenings"), ("any", "wAny")]
        let budgets: [(String, String)] = [("free", "bFree"), ("10", "b10"), ("20", "b20"), ("50", "b50"), ("any", "bAny")]
        return VStack(alignment: .leading, spacing: 16) {
            title("whenH", "whenP")
            SectionLabel(text: app.t("whenQ"))
            FlowLayout {
                ForEach(whens, id: \.0) { w in
                    Chip(label: app.t(w.1), isOn: app.whenPref == w.0) { app.whenPref = app.whenPref == w.0 ? nil : w.0 }
                }
            }
            SectionLabel(text: app.t("budgetQ"))
            FlowLayout {
                ForEach(budgets, id: \.0) { b in
                    Chip(label: app.t(b.1), isOn: app.budgetPref == b.0) { app.budgetPref = app.budgetPref == b.0 ? nil : b.0 }
                }
            }
        }
    }

    private var ready: some View {
        VStack(spacing: 16) {
            LottieBox(name: "swipe_hint", loop: true, width: 260, height: 173)
            Text(app.t("readyH")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink).multilineTextAlignment(.center)
            hint("heart.fill", "hintR", p.brand, p.onBrand)
            hint("xmark", "hintL", p.card, p.ink)
        }
        .frame(maxWidth: .infinity)
    }

    private func hint(_ symbol: String, _ key: String, _ bg: Color, _ fg: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundStyle(fg).frame(width: 40, height: 40)
                .background(bg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(p.line, lineWidth: 1.5) }
            Text(app.t(key)).font(LZFont.body(16, 700)).foregroundStyle(p.ink)
            Spacer()
        }
        .padding(16)
        .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }

    private var account: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill").font(.system(size: 30, weight: .bold)).foregroundStyle(p.canvas).frame(width: 72, height: 72)
                .background(p.ink, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            Text(app.t("accH")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink).multilineTextAlignment(.center)
            Text(app.t("accP")).font(LZFont.body(16)).foregroundStyle(p.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }
}

struct PosterCollage: View {
    @Environment(\.lzReduceMotion) private var reduceMotion
    @State private var float = false

    var body: some View {
        let ids = ["e03", "e01", "e07"]
        let xs: [CGFloat] = [-96, 0, 96]
        let ys: [CGFloat] = [22, -16, 30]
        let angles: [Double] = [-9, 3, 10]
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                if let e = Demo.samples.first(where: { $0.id == ids[i] }) {
                    PosterView(event: e, fit: false)
                        .frame(width: 138, height: 207)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: Color(hex: "#1A1333").opacity(0.18), radius: 14, y: 10)
                        .rotationEffect(.degrees(angles[i]))
                        .offset(x: xs[i], y: ys[i] + (float ? -10 : 0))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 2.5 + Double(i) * 0.5).repeatForever(autoreverses: true), value: float)
                }
            }
        }
        .accessibilityHidden(true)
        .onAppear { float = true }
    }
}

struct HowItWorksSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let rows: [(String, String)] = [("mappin.and.ellipse", "how1"), ("rectangle.stack", "how2"), ("calendar", "how3")]
        VStack(alignment: .leading, spacing: 16) {
            Text(app.t("obHow")).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink)
            ForEach(0..<3, id: \.self) { i in
                HStack(spacing: 12) {
                    Image(systemName: rows[i].0).font(.system(size: 18, weight: .bold)).foregroundStyle(p.onBrand).frame(width: 48, height: 48)
                        .background(p.brand, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(i + 1). \(app.t(rows[i].1 + "t"))").font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                        Text(app.t(rows[i].1 + "p")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
                .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
            }
            Spacer(minLength: 0)
            Button(app.t("done")) { dismiss() }.buttonStyle(LZButtonStyle())
        }
        .padding(LZ.margin)
        .background(p.canvas)
    }
}

// MARK: - Pickers shared with Profile

struct LanguagePicker: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    var body: some View {
        let langs: [(String, String)] = [("lv", "Latviešu"), ("en", "English"), ("ru", "Русский")]
        VStack(spacing: 0) {
            ForEach(langs, id: \.0) { l in
                Button {
                    Haptics.tick()
                    app.lang = l.0
                } label: {
                    HStack(spacing: 12) {
                        Pill(text: l.0.uppercased(), kind: app.lang == l.0 ? .ink : .line)
                        Text(l.1).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
                        Spacer()
                        if app.lang == l.0 { Image(systemName: "checkmark").font(.system(size: 16, weight: .bold)).foregroundStyle(p.ink) }
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 64)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(app.lang == l.0 ? .isSelected : [])
                if l.0 != "ru" { Rectangle().fill(p.line).frame(height: 1.5) }
            }
        }
        .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
    }
}

struct CityPicker: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Binding var selection: Set<String>
    @State private var query = ""

    private var shown: [City] {
        let q = query.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        if q.isEmpty { return Demo.cities }
        return Demo.cities.filter { $0.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).contains(q) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(app.t("citySearch"), text: $query)
                .font(LZFont.body(16))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .padding(.horizontal, 14)
                .frame(minHeight: 52)
                .background(p.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(p.ink2, lineWidth: 1.5) }
            FlowLayout {
                Chip(label: app.t("allLatvia"), symbol: "globe.europe.africa", isOn: selection.isEmpty) { selection = [] }
                ForEach(shown) { c in
                    Chip(label: c.name, isOn: selection.contains(c.id)) {
                        if selection.contains(c.id) { selection.remove(c.id) } else { selection.insert(c.id) }
                    }
                }
            }
            if Features.location {
                BannerView(kind: .info, symbol: "location", text: app.t("locWhyP"))
            }
        }
    }
}

struct InterestGrid: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Three columns, two from text size XL up (HANDOFF §7).
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize >= .xLarge ? 2 : 3) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(Demo.categories) { c in
                    tile(c)
                }
            }
            HStack {
                Chip(label: app.t("intAll"), isOn: app.interests.count == Demo.categories.count) {
                    app.interests = app.interests.count == Demo.categories.count ? [] : Set(Demo.categories.map { $0.id })
                }
                Spacer()
                Text(app.t("intCount", ["n": "\(app.interests.count)"])).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
            }
        }
    }

    private func tile(_ c: Category) -> some View {
        let on = app.interests.contains(c.id)
        return Button {
            Haptics.tick()
            if on { app.interests.remove(c.id) } else { app.interests.insert(c.id) }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: c.symbol).font(.system(size: 16, weight: .semibold)).foregroundStyle(on ? p.onBrand : p.ink).frame(width: 36, height: 36)
                    .background(on ? p.brand : p.tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(c.names[app.langIndex]).font(LZFont.body(14, 700, .subheadline)).foregroundStyle(on ? p.canvas : p.ink).multilineTextAlignment(.leading)
                    .lineLimit(c.names[app.langIndex].contains(" ") ? 2 : 1)
                    .minimumScaleFactor(0.7)
                    .allowsTightening(true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .background(on ? p.ink : p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
            .overlay { if !on { RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous).strokeBorder(p.line, lineWidth: 1.5) } }
            .scaleEffect(on ? 1 : 0.98)
            .animation(.spring(response: 0.28, dampingFraction: 0.5), value: on)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
