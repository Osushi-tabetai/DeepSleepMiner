import SwiftUI

struct ContentView: View {
    @StateObject private var state = AppState()

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.dsBackground.ignoresSafeArea()

            TabView(selection: $state.selectedTab) {
                DrillView()
                    .tag(AppState.Tab.drill)

                AssayView()
                    .tag(AppState.Tab.assay)

                ChronicleView()
                    .tag(AppState.Tab.chronicle)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            // Custom bottom tab bar
            CustomTabBar(selectedTab: $state.selectedTab)
        }
        .environmentObject(state)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Custom Tab Bar

struct CustomTabBar: View {
    @Binding var selectedTab: AppState.Tab

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.dsBorderDim)
                .frame(height: 0.5)

            HStack(spacing: 0) {
                ForEach(AppState.Tab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedTab = tab
                        }
                    } label: {
                        VStack(spacing: 5) {
                            tabIcon(tab)
                                .frame(width: 22, height: 22)
                            Text(tab.rawValue)
                                .font(.custom("Courier New", size: 9))
                                .kerning(1.5)
                                .textCase(.uppercase)
                        }
                        .foregroundColor(selectedTab == tab ? .dsGold : .dsTextMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 4)
            .background(Color.dsSurface)
        }
    }

    @ViewBuilder
    func tabIcon(_ tab: AppState.Tab) -> some View {
        switch tab {
        case .drill:
            GemLogoMark()
                .frame(width: 22, height: 22)
        case .assay:
            GemIcon(isActive: selectedTab == tab)
        case .chronicle:
            ChronicleIcon(isActive: selectedTab == tab)
        }
    }
}

// MARK: - Tab Icons (SVG-style SwiftUI shapes)

struct DrillIcon: View {
    let isActive: Bool
    var body: some View {
        Canvas { ctx, size in
            let c = isActive ? Color.dsGold : Color.dsTextMuted
            // Shaft
            var shaft = Path()
            shaft.move(to: CGPoint(x: size.width/2, y: 2))
            shaft.addLine(to: CGPoint(x: size.width/2, y: size.height * 0.65))
            ctx.stroke(shaft, with: .color(c), lineWidth: 2)
            // Head (triangle)
            var head = Path()
            head.move(to: CGPoint(x: size.width/2 - 5, y: size.height * 0.65))
            head.addLine(to: CGPoint(x: size.width/2 + 5, y: size.height * 0.65))
            head.addLine(to: CGPoint(x: size.width/2, y: size.height - 2))
            head.closeSubpath()
            ctx.fill(head, with: .color(c))
        }
    }
}

struct GemIcon: View {
    let isActive: Bool
    var body: some View {
        Canvas { ctx, size in
            let c = isActive ? Color.dsGold : Color.dsTextMuted
            let cx = size.width / 2
            let cy = size.height / 2
            var gem = Path()
            gem.move(to: CGPoint(x: cx, y: 2))
            gem.addLine(to: CGPoint(x: size.width - 3, y: cy - 2))
            gem.addLine(to: CGPoint(x: size.width - 3, y: cy + 2))
            gem.addLine(to: CGPoint(x: cx, y: size.height - 2))
            gem.addLine(to: CGPoint(x: 3, y: cy + 2))
            gem.addLine(to: CGPoint(x: 3, y: cy - 2))
            gem.closeSubpath()
            ctx.stroke(gem, with: .color(c), lineWidth: 1.2)
            // Inner line
            var inner = Path()
            inner.move(to: CGPoint(x: cx, y: 2))
            inner.addLine(to: CGPoint(x: cx, y: size.height - 2))
            ctx.stroke(inner, with: .color(c.opacity(0.3)), lineWidth: 0.5)
        }
    }
}

struct ChronicleIcon: View {
    let isActive: Bool
    var body: some View {
        Canvas { ctx, size in
            let c = isActive ? Color.dsGold : Color.dsTextMuted
            let layers: [(CGFloat, CGFloat)] = [(2, 5), (8, 4), (13, 6), (20, 4), (25, 5)]
            for (y, h) in layers {
                var r = Path()
                r.addRoundedRect(in: CGRect(x: 2, y: y, width: size.width - 4, height: h), cornerSize: CGSize(width: 1, height: 1))
                ctx.fill(r, with: .color(c.opacity(0.6)))
            }
        }
    }
}
