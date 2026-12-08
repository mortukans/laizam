import SwiftUI
import PhotosUI

struct SubmitDraft {
    var name = ""
    var short = ""
    var cat = ""
    var date = DateKit.day(7)
    var hasDate = false
    var time = DateKit.day(7)
    var hasTime = false
    var timeTba = false
    var allDay = false
    var venue = ""
    var city = ""
    var addr = ""
    var priceType = ""          // free | paid | unknown
    var priceFrom = ""
    var url = ""
    var registration = false
    var image: UIImage? = nil
    var altText = ""
    var rights = false
    var org = ""
    var web = ""
    var email = ""
}

/// Intro → 6 steps → preview → confirmation. Validation is inline on "Turpināt"; image and rights are mandatory.
struct SubmitEventView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.dismiss) private var dismiss
    @State private var step = Int(LaunchConfig.value("submitStep") ?? "") ?? 0
    @State private var d = SubmitDraft()
    @State private var errors: [String: String] = [:]
    @State private var photo: PhotosPickerItem? = nil

    var body: some View {
        VStack(spacing: 0) {
            if step >= 1 && step <= 7 {
                VStack(alignment: .leading, spacing: 4) {
                    Text(step <= 6 ? app.t("stepOf", ["a": "\(step)", "b": "6"]) : app.t("sPreview")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                    ProgressView(value: Double(min(step, 6)), total: 6).tint(p.brand)
                }
                .padding(.horizontal, LZ.margin)
                .padding(.vertical, 8)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) { stepView }
                    .padding(LZ.margin)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            footer
        }
        .background(p.canvas)
        .navigationTitle(app.t("pAdd"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                    d.image = img
                    errors["img"] = nil
                }
            }
        }
    }

    // MARK: Validation

    private func validate() -> Bool {
        var e: [String: String] = [:]
        func req(_ key: String, _ value: String) { if value.trimmingCharacters(in: .whitespaces).isEmpty { e[key] = "errReq" } }
        switch step {
        case 1: req("name", d.name); req("short", d.short); req("cat", d.cat)
        case 2:
            if !d.hasDate { e["date"] = "errReq" }
            if !d.timeTba && !d.allDay && !d.hasTime { e["time"] = "errReq" }
        case 3: req("venue", d.venue); req("city", d.city)
        case 4:
            req("ptype", d.priceType)
            if d.priceType == "paid" { req("pfrom", d.priceFrom) }
            if !d.url.isEmpty && !(d.url.hasPrefix("http://") || d.url.hasPrefix("https://")) { e["url"] = "errUrl" }
        case 5:
            if d.image == nil { e["img"] = "sNoImg" } else if !d.rights { e["rights"] = "errRights" }
        case 6:
            req("org", d.org)
            if d.email.isEmpty { e["email"] = "errReq" } else if !d.email.contains("@") || !d.email.contains(".") { e["email"] = "errEmail" }
        default: break
        }
        errors = e
        if !e.isEmpty { Haptics.notify(.error) }
        return e.isEmpty
    }

    private func next() {
        if step >= 1 && step <= 6 && !validate() { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { step += 1 }
    }

    // MARK: Steps

    @ViewBuilder private var stepView: some View {
        switch step {
        case 0: intro
        case 1:
            field("name", app.t("sName"), $d.name)
            field("short", app.t("sShort"), $d.short, help: app.t("sShortHelp"), multiline: true)
            choice("cat", app.t("sCat"), Demo.categories.map { ($0.id, $0.names[app.langIndex]) }, $d.cat)
        case 2: dateStep
        case 3:
            field("venue", app.t("sVenue"), $d.venue)
            choice("city", app.t("sCity"), Demo.cities.map { ($0.id, $0.name) }, $d.city)
            field("addr", app.t("sAddr"), $d.addr)
        case 4:
            choice("ptype", app.t("fPrice"), [("free", app.t("free")), ("paid", app.t("pPaid")), ("unknown", app.t("pUnknown"))], $d.priceType)
            if d.priceType == "paid" { field("pfrom", app.t("sPriceFrom"), $d.priceFrom, keyboard: .decimalPad) }
            field("url", app.t("sUrl"), $d.url, keyboard: .URL)
            Toggle(app.t("sReg"), isOn: $d.registration).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
        case 5: imageStep
        case 6:
            field("org", app.t("sOrg"), $d.org)
            field("web", app.t("sWeb"), $d.web, keyboard: .URL)
            field("email", app.t("sEmail"), $d.email, help: app.t("sEmailNote"), keyboard: .emailAddress)
        case 7: preview
        default: done
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "plus").font(.system(size: 30, weight: .bold)).foregroundStyle(p.canvas).frame(width: 72, height: 72).background(p.ink, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            Text(app.t("subH")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
            Text(app.t("subP")).font(LZFont.body(16)).foregroundStyle(p.ink2)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(["need1", "need2", "need3"], id: \.self) { k in
                    Label(app.t(k), systemImage: "checkmark").font(LZFont.body(16, 700)).foregroundStyle(p.ink)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.card, in: RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous))
            Pill(text: app.t("pilot"), kind: .free)
        }
    }

    private var dateStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            labelled("date", app.t("sDate")) {
                DatePicker("", selection: Binding(get: { d.date }, set: { d.date = $0; d.hasDate = true; errors["date"] = nil }), in: DateKit.today..., displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.calendar, DateKit.calendar)
            }
            labelled("time", app.t("sTime")) {
                DatePicker("", selection: Binding(get: { d.time }, set: { d.time = $0; d.hasTime = true; errors["time"] = nil }), displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .disabled(d.timeTba || d.allDay)
            }
            Toggle(app.t("sTba"), isOn: Binding(get: { d.timeTba }, set: { d.timeTba = $0; if $0 { d.allDay = false }; errors["time"] = nil })).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
            Toggle(app.t("sAllDay"), isOn: Binding(get: { d.allDay }, set: { d.allDay = $0; if $0 { d.timeTba = false }; errors["time"] = nil })).font(LZFont.body(16, 600)).foregroundStyle(p.ink)
        }
    }

    private var imageStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(app.t("sImg")).font(LZFont.body(14, 700, .subheadline)).foregroundStyle(p.ink)
            if let img = d.image {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fit).frame(maxWidth: .infinity).frame(height: 260)
                    .background(p.line).clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                field("alt", app.t("sAlt"), $d.altText)
                Toggle(isOn: Binding(get: { d.rights }, set: { d.rights = $0; errors["rights"] = nil })) {
                    Text(app.t("sRights")).font(LZFont.body(15, 500, .subheadline)).foregroundStyle(p.ink)
                }
                errorText("rights")
                PhotosPicker(selection: $photo, matching: .images) { Text(app.t("sUpload")) }.buttonStyle(LZButtonStyle(kind: .text))
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "photo").font(.system(size: 36)).foregroundStyle(p.ink)
                    Text(app.t("sImgHelp")).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2).multilineTextAlignment(.center)
                    PhotosPicker(selection: $photo, matching: .images) { Label(app.t("sUpload"), systemImage: "photo") }.buttonStyle(LZButtonStyle())
                    Button(app.t("sDemoImg")) {
                        d.image = Res.image("poster_e15")
                        errors["img"] = nil
                    }
                    .buttonStyle(LZButtonStyle(kind: .secondary))
                }
                .padding(16)
                .overlay { RoundedRectangle(cornerRadius: LZ.rCard, style: .continuous).strokeBorder(errors["img"] == nil ? p.ink2 : p.err, style: StrokeStyle(lineWidth: 2, dash: [6, 5])) }
                if errors["img"] == nil {
                    Label(app.t("sNoImg"), systemImage: "info.circle").font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2)
                }
                errorText("img")
            }
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 0) {
                if let img = d.image {
                    Image(uiImage: img).resizable().aspectRatio(contentMode: .fit).frame(maxWidth: .infinity).frame(height: 260).background(Color(hex: "#1A1333"))
                }
                Perforation()
                VStack(alignment: .leading, spacing: 8) {
                    Text(d.name).font(LZFont.display(20, 700, .title3)).foregroundStyle(p.ink).lineLimit(2)
                    MetaLine(symbol: "calendar", text: app.longDate(d.date), trailing: d.timeTba ? app.t("timeUnknown") : (d.allDay ? app.t("allDay") : clock(d.time)), trailingMuted: d.timeTba)
                    MetaLine(symbol: "mappin.and.ellipse", text: "\(d.venue) · \(app.cityName(d.city))")
                    HStack(spacing: 8) {
                        Pill(text: d.priceType == "free" ? app.t("free") : (d.priceType == "paid" ? "\(app.t("from")) \(d.priceFrom) €" : app.t("priceUnknown")), kind: d.priceType == "free" ? .free : (d.priceType == "paid" ? .tint : .line))
                        if !d.cat.isEmpty { Pill(text: app.cat(d.cat), kind: .line) }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(p.card)
            .clipShape(RoundedRectangle(cornerRadius: LZ.rTicket, style: .continuous))
            .shadow(color: Color(hex: "#1A1333").opacity(0.12), radius: 15, y: 10)
            Text(d.short).font(LZFont.body(16)).foregroundStyle(p.ink2)
            FlowLayout {
                let names = [app.t("sName"), app.t("sDate"), app.t("sVenue"), app.t("fPrice"), app.t("sImg"), app.t("dOrg")]
                ForEach(1...6, id: \.self) { i in
                    Chip(label: names[i - 1], symbol: "pencil") { withAnimation { step = i } }
                }
            }
        }
    }

    private var done: some View {
        VStack(spacing: 16) {
            LottieBox(name: "submit_success", width: 260, height: 204)
            Text(app.t("doneH")).font(LZFont.display(26, 700, .title1)).foregroundStyle(p.ink)
            Text(app.t("doneP")).font(LZFont.body(16)).foregroundStyle(p.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private func clock(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 4) {
            switch step {
            case 0:
                Button(app.t("start")) { next() }.buttonStyle(LZButtonStyle())
            case 7:
                Button(app.t("submit")) {
                    app.submissions.insert(Submission(title: d.name, statusKey: "stReview"), at: 0)
                    Haptics.notify(.success)
                    app.confettiOrigin = CGPoint(x: 200, y: 260)
                    app.confettiCount += 1
                    withAnimation { step = 8 }
                }
                .buttonStyle(LZButtonStyle())
                .disabled(d.image == nil || !d.rights)
            case 8:
                Button(app.t("mySubs")) {
                    app.pathProfile = [.submissions]
                    app.pathExplore = []
                    app.tab = .profile
                }
                .buttonStyle(LZButtonStyle())
                Button(app.t("back")) { dismiss() }.buttonStyle(LZButtonStyle(kind: .text))
            default:
                Button(app.t("next")) { next() }.buttonStyle(LZButtonStyle())
                HStack {
                    Button(app.t("back")) { withAnimation { step -= 1; errors = [:] } }.buttonStyle(LZButtonStyle(kind: .text))
                    Button("\(app.t("save")) · \(app.t("stDraft").lowercased())") {
                        app.submissions.insert(Submission(title: d.name.isEmpty ? app.t("stDraft") : d.name, statusKey: "stDraft"), at: 0)
                        app.showToast(app.t("draftSaved"))
                        dismiss()
                    }
                    .buttonStyle(LZButtonStyle(kind: .text))
                }
            }
        }
        .padding(.horizontal, LZ.margin)
        .padding(.vertical, 8)
        .overlay(alignment: .top) { Rectangle().fill(p.line).frame(height: 1.5) }
    }

    // MARK: Form helpers

    @ViewBuilder
    private func errorText(_ key: String) -> some View {
        if let e = errors[key] {
            Label(app.t(e), systemImage: "exclamationmark.triangle").font(LZFont.body(13, 700, .footnote)).foregroundStyle(p.err)
        }
    }

    private func labelled<V: View>(_ key: String, _ label: String, @ViewBuilder _ inner: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(LZFont.body(14, 700, .subheadline)).foregroundStyle(p.ink)
            inner()
            errorText(key)
        }
    }

    private func field(_ key: String, _ label: String, _ text: Binding<String>, help: String? = nil, multiline: Bool = false, keyboard: UIKeyboardType = .default) -> some View {
        let bad = errors[key] != nil
        return labelled(key, label) {
            TextField("", text: text, axis: multiline ? .vertical : .horizontal)
                .lineLimit(multiline ? 3...6 : 1...1)
                .font(LZFont.body(16))
                .foregroundStyle(p.ink)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .default ? .sentences : .never)
                .autocorrectionDisabled(keyboard != .default)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(minHeight: 52)
                .background(p.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(bad ? p.err : p.ink2, lineWidth: bad ? 2.5 : 1.5) }
                .accessibilityLabel(label)
                .onChange(of: text.wrappedValue) { _, _ in errors[key] = nil }
            if let help, !bad { Text(help).font(LZFont.body(14, 400, .footnote)).foregroundStyle(p.ink2) }
        }
    }

    private func choice(_ key: String, _ label: String, _ options: [(String, String)], _ value: Binding<String>) -> some View {
        labelled(key, label) {
            FlowLayout {
                ForEach(options, id: \.0) { o in
                    Chip(label: o.1, isOn: value.wrappedValue == o.0) {
                        value.wrappedValue = o.0
                        errors[key] = nil
                    }
                }
            }
        }
    }
}
