import SwiftUI

struct RootView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var splashDone = LaunchConfig.isUITest

    var body: some View {
        let p = app.palette(scheme)
        ZStack {
            p.canvas.ignoresSafeArea()
            if !splashDone {
                SplashView()
                    .transition(.opacity)
            } else if !app.onboarded {
                OnboardingView()
                    .transition(.move(edge: .trailing))
            } else {
                MainTabs()
                    .transition(.opacity)
            }
            Overlays()
        }
        .coordinateSpace(name: "root")
        .onPreferenceChange(FrameKey.self) { app.frames.merge($0) { _, new in new } }
        .environment(\.palette, p)
        .environment(\.lzReduceMotion, systemReduceMotion || LaunchConfig.reduceMotion)
        .environment(\.noImageLabel, app.t("noImage"))
        .tint(p.go)
        .animation(.easeInOut(duration: 0.6), value: app.duskActive)
        .task {
            try? await Task.sleep(nanoseconds: 1_250_000_000)
            withAnimation(.easeInOut(duration: 0.35)) { splashDone = true }
        }
    }
}

struct SplashView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    var body: some View {
        VStack(spacing: 8) {
            LottieBox(name: "logo_tick", width: 150, height: 150)
            Wordmark(size: 46)
            Text(app.t("tagline")).font(LZFont.body(16, 600)).foregroundStyle(p.ink).padding(.top, 10)
        }
    }
}

/// Custom tab bar so the tear-off stub can land on the Mani plāni icon.
struct MainTabs: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    private var pathIsEmpty: Bool {
        switch app.tab {
        case .discover: return app.pathDiscover.isEmpty
        case .explore: return app.pathExplore.isEmpty
        case .plans: return app.pathPlans.isEmpty
        case .profile: return app.pathProfile.isEmpty
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                DiscoverTab().opacity(app.tab == .discover ? 1 : 0).allowsHitTesting(app.tab == .discover).accessibilityHidden(app.tab != .discover)
                ExploreTab().opacity(app.tab == .explore ? 1 : 0).allowsHitTesting(app.tab == .explore).accessibilityHidden(app.tab != .explore)
                PlansTab().opacity(app.tab == .plans ? 1 : 0).allowsHitTesting(app.tab == .plans).accessibilityHidden(app.tab != .plans)
                ProfileTab().opacity(app.tab == .profile ? 1 : 0).allowsHitTesting(app.tab == .profile).accessibilityHidden(app.tab != .profile)
            }
            .animation(.easeOut(duration: 0.18), value: app.tab)
        }
    }
}

struct TabBar: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p

    private let items: [(AppTab, String, String)] = [
        (.discover, "rectangle.stack", "tabDiscover"),
        (.explore, "magnifyingglass", "tabExplore"),
        (.plans, "calendar", "tabPlans"),
        (.profile, "person", "tabProfile"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.0) { item in
                tabButton(item.0, item.1, item.2)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .background(p.card.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(p.line).frame(height: 1.5) }
    }

    private func tabButton(_ tab: AppTab, _ symbol: String, _ key: String) -> some View {
        let on = app.tab == tab
        let count = app.plans.count
        return Button {
            Haptics.tick()
            app.tab = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(on ? p.onBrand : p.ink2)
                    .frame(width: 56, height: 30)
                    .background(on ? p.brand : .clear, in: Capsule())
                    .scaleEffect(tab == .plans && app.tabBump % 2 == 1 ? 1.4 : 1)
                    .overlay(alignment: .topTrailing) {
                        if tab == .plans && count > 0 {
                            Text("\(count)")
                                .font(LZFont.body(11, 700, .caption2, max: 15))
                                .foregroundStyle(p.onGo)
                                .padding(.horizontal, 5)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(p.go, in: Capsule())
                                .offset(x: 2, y: -4)
                                .contentTransition(.numericText())
                        }
                    }
                    .reportFrame(tab == .plans ? "tab.plans" : "tab.\(tab.rawValue)")
                Text(app.t(key)).font(LZFont.body(11, on ? 700 : 600, .caption2, max: 15)).foregroundStyle(on ? p.ink : p.ink2).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("tab.\(tab.rawValue)")
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: on)
    }
}

/// Everything that floats above the app: toast, flying stub, EJU stamp, confetti, sticker unlock.
struct Overlays: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    @Environment(\.lzReduceMotion) private var reduceMotion
    @State private var shake: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let f = app.flying {
                    FlyingStubView(stub: f, target: app.frames["tab.plans"] ?? CGRect(x: geo.size.width * 0.62, y: geo.size.height - 60, width: 56, height: 30))
                        .id(f.id)
                }
                ConfettiView(trigger: app.confettiCount, origin: app.confettiOrigin)
                if app.slamCount > 0 {
                    SlamStamp()
                        .id(app.slamCount)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.4)
                }
                if let s = app.newSticker {
                    Color.black.opacity(0.3).ignoresSafeArea().transition(.opacity)
                    VStack(spacing: 12) {
                        Text(app.t("stickerNew").uppercased()).font(LZFont.body(12, 700, .caption1)).tracking(0.7).foregroundStyle(p.ink2)
                        StickerBadge(sticker: s, size: 88)
                        Text(app.t("stk_\(s.id)")).font(LZFont.display(16, 700, .headline))
                    }
                    .foregroundStyle(p.ink)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 22)
                    .background(p.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(p.ink, lineWidth: 3) }
                    .shadow(color: Color(hex: "#1A1333").opacity(0.25), radius: 18, y: 10)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.38)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
                    .accessibilityElement(children: .combine)
                }
            }
            .onChange(of: app.slamCount) { _, _ in
                app.confettiOrigin = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.4)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { app.confettiCount += 1 }
            }
        }
        .allowsHitTesting(false)
        .overlay(alignment: .top) {
            if let toast = app.toast {
                ToastView(data: toast)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

/// The torn-off stub: drops, tilts, then flies into the Mani plāni tab (0.64 s) and bumps it.
struct FlyingStubView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.palette) private var p
    let stub: FlyingStub
    let target: CGRect
    @State private var phase = 0

    var body: some View {
        TicketStub(event: stub.event)
            .frame(width: stub.from.width, height: stub.from.height)
            .background(p.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Color(hex: "#1A1333").opacity(0.2), radius: 12, y: 8)
            .scaleEffect(phase == 2 ? 0.12 : 1)
            .rotationEffect(.degrees(phase == 0 ? 0 : (phase == 1 ? -5 : 8)))
            .opacity(phase == 2 ? 0.85 : 1)
            .position(x: phase == 2 ? target.midX : stub.from.midX - (phase == 1 ? 6 : 0),
                      y: phase == 2 ? target.midY : stub.from.midY + (phase == 1 ? 14 : 0))
            .onAppear {
                withAnimation(.easeOut(duration: 0.15)) { phase = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    withAnimation(.timingCurve(0.5, 0, 0.3, 1, duration: 0.5)) { phase = 2 }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.66) {
                    app.flying = nil
                    Haptics.impact(.rigid, 0.6)
                    app.confettiOrigin = CGPoint(x: target.midX, y: target.midY)
                    app.confettiCount += 1
                    withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { app.tabBump += 1 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.17) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { app.tabBump += 1 }
                    }
                }
            }
    }
}
