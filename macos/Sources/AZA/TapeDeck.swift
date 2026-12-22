import AZACore
import SwiftUI

/// Le magnétophone de la séance en cours : les bobines tournent tant que ça
/// joue, la bande passe de gauche à droite, et le chrono se lit de loin.
struct TapeDeck: View {
    let live: LiveSession?
    let start: () -> Void
    let stop: () -> Void
    @Environment(\.azaStyle) private var style
    @Environment(\.accessibilityReduceMotion) private var still

    /// Une bobine pleine dure 90 minutes, puis on en remet une.
    private static let reel = 5400.0

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { g in deck(g.size) }.frame(height: 232)
            Rectangle().fill(Vinyl.ink.opacity(0.14)).frame(height: 1)
            HStack(spacing: 12) {
                labels
                Spacer(minLength: 8)
                Button {
                    // Même endroit pour les deux : un double-clic ne doit pas terminer ce qu'il vient de démarrer.
                    if live == nil { start() } else if elapsed(Date()) > 2 { stop() }
                } label: {
                    HStack(spacing: 8) {
                        if live == nil { Circle().fill(Vinyl.wax).frame(width: 11, height: 11) } else { Rectangle().fill(Vinyl.wax).frame(width: 11, height: 11) }
                        Text(live == nil ? "DÉMARRER" : "TERMINER").font(.custom("Menlo", size: 13).weight(.bold))
                    }
                    .foregroundStyle(Vinyl.wax).padding(.horizontal, 16).frame(height: 36)
                    .background(live == nil ? style.accent : Vinyl.ink).clipShape(RoundedRectangle(cornerRadius: 4))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(live == nil ? "Démarrer la séance" : "Terminer et créer la séance")
                .help(live == nil ? "Démarre la séance : le chrono tourne, même si tu quittes AZA" : "Arrête le chrono et crée la fiche de la séance")
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .background(Color(hex: "#131210"))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Vinyl.ink.opacity(0.2)))
        .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 4)
    }

    private func elapsed(_ now: Date) -> Double { max(0, live?.startDate.map { now.timeIntervalSince($0) } ?? 0) }

    /// Le matériel en étiquettes, façon Dymo.
    private var labels: some View {
        let gear = live.map { $0.machines + $0.effects + $0.daws + $0.synthsIOS + $0.plugins } ?? []
        return HStack(spacing: 6) {
            ForEach(gear.prefix(4), id: \.self) { n in
                Text(n.uppercased()).font(.custom("Menlo", size: 10).weight(.bold)).foregroundStyle(Vinyl.wax).lineLimit(1)
                    .padding(.horizontal, 7).padding(.vertical, 3).background(Vinyl.ink)
            }
            if gear.count > 4 { Text("+\(gear.count - 4)").font(.custom("Menlo", size: 10)).foregroundStyle(Vinyl.ink.opacity(0.6)) }
            if gear.isEmpty {
                Text(live == nil ? "BANDE VIERGE" : "AUCUN MATÉRIEL COCHÉ").font(.custom("Menlo", size: 10)).foregroundStyle(Vinyl.ink.opacity(0.45))
            }
        }
    }

    private func deck(_ size: CGSize) -> some View {
        let W = size.width, H = size.height
        let R = min(H * 0.40, W * 0.155), gap = min(W * 0.35, 330), y = H * 0.46
        let left = CGPoint(x: W / 2 - gap, y: y), right = CGPoint(x: W / 2 + gap, y: y)
        return ZStack {
            TimelineView(.periodic(from: .now, by: 1)) { t in
                let f = elapsed(t.date).truncatingRemainder(dividingBy: Self.reel) / Self.reel
                let a = pack(1 - f) * R, b = pack(f) * R
                ZStack {
                    tape(W, H, left, right, a, b)
                    reel(R, a, 74).position(left)
                    reel(R, b, 98).position(right)
                    chrono(t.date).position(x: W / 2, y: H * 0.36)
                }
            }
            beat.position(x: W / 2, y: H * 0.64)
        }
    }

    /// Rayon de la bande enroulée, à surface de bande constante.
    private func pack(_ f: Double) -> Double { (0.36 * 0.36 + f * (0.92 * 0.92 - 0.36 * 0.36)).squareRoot() }

    private func tape(_ W: CGFloat, _ H: CGFloat, _ l: CGPoint, _ r: CGPoint, _ a: Double, _ b: Double) -> some View {
        Canvas { ctx, _ in
            let y = H * 0.905, g1 = CGPoint(x: W / 2 - 92, y: y), g2 = CGPoint(x: W / 2 + 92, y: y)
            var p = Path()
            p.move(to: CGPoint(x: l.x - a * 0.35, y: l.y + a * 0.937)); p.addLine(to: g1); p.addLine(to: g2)
            p.addLine(to: CGPoint(x: r.x + b * 0.35, y: r.y + b * 0.937))
            ctx.stroke(p, with: .color(Color(hex: "#6E4A35")), lineWidth: 2.5)
            for g in [g1, g2] {
                ctx.fill(Path(ellipseIn: CGRect(x: g.x - 9, y: g.y - 15, width: 18, height: 18)), with: .color(Color(white: 0.62)))
                ctx.fill(Path(ellipseIn: CGRect(x: g.x - 3, y: g.y - 9, width: 6, height: 6)), with: .color(Vinyl.wax))
            }
            // Têtes : effacement, enregistrement, lecture.
            for (i, x) in [-34.0, 0, 34].enumerated() {
                let q = CGRect(x: W / 2 + x - 12, y: y - 21, width: 24, height: 22)
                ctx.fill(Path(roundedRect: q, cornerRadius: 3), with: .color(i == 1 && live != nil ? style.accent : Color(white: 0.36)))
            }
        }
        .accessibilityHidden(true)
    }

    private func reel(_ R: Double, _ r: Double, _ speed: Double) -> some View {
        ZStack {
            Circle().fill(Color(hex: "#3A281E")).frame(width: 2 * r, height: 2 * r)
            Circle().strokeBorder(Color(hex: "#6E4A35"), lineWidth: 1).frame(width: 2 * r, height: 2 * r)
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: live == nil || still)) { t in
                Flange(accent: style.accent).equatable().frame(width: 2 * R, height: 2 * R)
                    .rotationEffect(.degrees(live == nil || still ? 0 : -(elapsed(t.date) * speed).truncatingRemainder(dividingBy: 360)))
            }
        }
        .accessibilityHidden(true)
    }

    private func chrono(_ now: Date) -> some View {
        let s = Int(elapsed(now)), on = live != nil && (s % 2 == 0 || still)
        return VStack(spacing: 5) {
            HStack(spacing: 7) {
                Circle().fill(on ? style.accent : style.accent.opacity(0.2)).frame(width: 10, height: 10)
                    .shadow(color: on ? style.accent : .clear, radius: 6)
                Text(live == nil ? "À L'ARRÊT" : "EN COURS DEPUIS \(String(live!.startedAt.suffix(8).prefix(5)))")
                    .font(.custom("Menlo", size: 11)).foregroundStyle(Vinyl.ink.opacity(0.65))
            }
            Text(String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60))
                .font(.custom("Menlo", size: 42).weight(.bold)).foregroundStyle(live == nil ? Vinyl.ink.opacity(0.35) : Vinyl.ink)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }

    /// Quatre voyants qui battent au tempo saisi.
    @ViewBuilder private var beat: some View {
        if let live, let bpm = live.bpm {
            let start = live.startDate ?? Date(), step = 60 / bpm
            HStack(spacing: 9) {
                TimelineView(.periodic(from: start, by: step)) { t in
                    let n = Int((t.date.timeIntervalSince(start) / step + 0.01).rounded(.down)) % 4
                    HStack(spacing: 6) {
                        ForEach(0..<4) { i in
                            Rectangle().fill(i == n ? (i == 0 ? style.accent : Vinyl.ink) : Vinyl.ink.opacity(0.15)).frame(width: 20, height: 7)
                        }
                    }
                }
                .id(bpm)
                Text(bpm == bpm.rounded() ? "\(Int(bpm))" : String(format: "%.1f", bpm)).font(.custom("Menlo", size: 11)).foregroundStyle(Vinyl.ink.opacity(0.65))
            }
            .accessibilityElement().accessibilityLabel("Tempo \(Int(bpm))")
        }
    }

    /// La joue métallique d'une bobine, ajourée.
    private struct Flange: View, Equatable {
        let accent: Color
        var body: some View {
            Canvas { ctx, size in
                let R = size.width / 2, c = CGPoint(x: R, y: R)
                func ring(_ r: Double) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)) }
                var plate = ring(R - 1)
                for k in 0..<3 {
                    let a = Double(k) * 2 * .pi / 3
                    var hole = Path()
                    hole.addArc(center: c, radius: R * 0.86, startAngle: .radians(a + 0.22), endAngle: .radians(a + 1.87), clockwise: false)
                    hole.addArc(center: c, radius: R * 0.40, startAngle: .radians(a + 1.70), endAngle: .radians(a + 0.39), clockwise: true)
                    hole.closeSubpath()
                    plate.addPath(hole)
                }
                ctx.fill(plate, with: .linearGradient(Gradient(colors: [Color(white: 0.80), Color(white: 0.48), Color(white: 0.70)]),
                                                      startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)), style: FillStyle(eoFill: true))
                ctx.stroke(ring(R - 1), with: .color(.white.opacity(0.5)), lineWidth: 1)
                ctx.fill(ring(R * 0.24), with: .color(accent))
                ctx.fill(ring(R * 0.10), with: .color(Vinyl.wax))
                for k in 0..<3 {
                    let a = Double(k) * 2 * .pi / 3 + 0.5
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x + cos(a) * R * 0.17 - 2.5, y: c.y + sin(a) * R * 0.17 - 2.5, width: 5, height: 5)), with: .color(Vinyl.wax))
                }
            }
        }
    }
}
