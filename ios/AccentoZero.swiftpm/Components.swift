// Accento Zero – wiederverwendbare Bausteine
import SwiftUI

extension View {
    func card(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct HeroCard<Content: View>: View {
    var colors: [Color]
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: (colors.last ?? .black).opacity(0.25), radius: 14, y: 8)
    }
}

struct WhiteButton: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(.white, in: Capsule()).foregroundStyle(.black)
        }
        .buttonStyle(.plain)
    }
}

/// Drei Tagesziele als Ringe (wie Aktivität)
struct RingsView: View {
    var values: [Double]
    var colors: [Color] = [Color(red: 0.98, green: 0.07, blue: 0.31), Color(red: 0.49, green: 0.83, blue: 0.13), Color(red: 0, green: 0.78, blue: 0.85)]
    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                let size = CGFloat(110 - i * 28)
                Circle().stroke(colors[i].opacity(0.22), lineWidth: 11).frame(width: size, height: size)
                Circle().trim(from: 0, to: max(0.001, min(1, values[i])))
                    .stroke(colors[i], style: StrokeStyle(lineWidth: 11, lineCap: .round))
                    .rotationEffect(.degrees(-90)).frame(width: size, height: size)
            }
        }
        .frame(width: 122, height: 122)
        .accessibilityElement()
        .accessibilityLabel("Obiettivi di oggi")
    }
}

/// Messlatte mit Zielbereich, Schwelle und Messpunkt
struct MeterView: View {
    var item: Item
    var p: Double
    var threshold: Double
    var verdict: Verdict

    var body: some View {
        let (lo, hi) = item.m.range
        func pos(_ v: Double) -> CGFloat { CGFloat(max(0.03, min(0.97, (v - lo) / (hi - lo)))) }
        let col: Color = verdict == .top ? .green : verdict == .quasi ? .orange : .red
        return VStack(spacing: 6) {
            GeometryReader { g in
                let w = g.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.tertiarySystemFill)).frame(height: 12)
                    Capsule().fill(Color.green.opacity(0.25))
                        .frame(width: item.t ? w * pos(threshold) : w * (1 - pos(threshold)), height: 12)
                        .offset(x: item.t ? 0 : w * pos(threshold))
                    RoundedRectangle(cornerRadius: 2).fill(Color.primary).frame(width: 3, height: 36)
                        .offset(x: w * pos(threshold) - 1.5)
                    Circle().fill(col).frame(width: 24, height: 24)
                        .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 3))
                        .shadow(radius: 2)
                        .offset(x: w * pos(p) - 12)
                }
                .frame(height: 40)
            }
            .frame(height: 40)
            HStack { Text(item.m.lo); Spacer(); Text(item.m.hi) }.font(.footnote).foregroundStyle(.secondary)
        }
        .accessibilityElement()
        .accessibilityLabel("Valore \(item.m.show(p)), soglia \(item.m.show(threshold))")
    }
}

/// Zeilenumbrechendes Layout für Chips
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > maxW && x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
        return CGSize(width: maxW, height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX && x > bounds.minX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
    }
}

struct ChipsView: View {
    var ids: [String]
    var body: some View {
        FlowLayout {
            ForEach(ids, id: \.self) { id in
                Text(Catalog.byId[id]?.w ?? id)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.red.opacity(0.15), in: Capsule())
                    .foregroundStyle(.red)
            }
        }
    }
}

struct ModuleIcon: View {
    var m: Module
    var body: some View {
        Text(m.glyph).font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(m.color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct SegmentBar: View {
    var count: Int
    var index: Int
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { k in
                Capsule().fill(k <= index ? Color.accentColor : Color(.tertiarySystemFill)).frame(height: 5)
            }
        }
    }
}

struct MicButton: View {
    var recording: Bool
    var action: () -> Void
    @State private var pulse = false
    var body: some View {
        Button(action: action) {
            ZStack {
                if recording {
                    Circle().stroke(Color.red, lineWidth: 3).frame(width: 108, height: 108)
                        .scaleEffect(pulse ? 1.18 : 0.92).opacity(pulse ? 0 : 1)
                        .animation(.easeOut(duration: 1.1).repeatForever(autoreverses: false), value: pulse)
                }
                Circle().fill(recording ? Color.red : Color.accentColor).frame(width: 92, height: 92)
                    .shadow(color: (recording ? Color.red : Color.accentColor).opacity(0.35), radius: 12, y: 8)
                Image(systemName: recording ? "stop.fill" : "mic.fill").font(.system(size: 32, weight: .semibold)).foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recording ? "Ferma" : "Registra")
        .onChange(of: recording) { _, r in pulse = r }
        .onAppear { pulse = recording }
    }
}
