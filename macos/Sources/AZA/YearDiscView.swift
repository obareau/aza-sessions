import AZACore
import SwiftUI

/// L'année sur un disque : un tour, une encoche par jour joué. Plus l'encoche
/// est longue, plus on a joué ; plus elle est claire, mieux c'était noté.
struct YearDiscView: View {
    let days: [YearDay]
    let open: (Int) -> Void
    @Environment(\.azaStyle) private var style
    @Local private var hover: Int?

    var body: some View {
        let months = AZAData.yearMonths(), top = Double(max(60, days.map(\.minutes).max() ?? 0))
        let minutes = days.reduce(0) { $0 + $1.minutes }
        VStack(spacing: 8) {
            GeometryReader { g in
                let R = min(g.size.width, g.size.height) / 2, c = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
                ZStack {
                    Canvas { ctx, _ in
                        func circle(_ r: Double) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)) }
                        func at(_ turn: Double, _ r: Double) -> CGPoint {
                            let a = turn * 2 * .pi - .pi / 2
                            return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
                        }
                        ctx.fill(circle(R), with: .color(Vinyl.wax))
                        ctx.stroke(circle(R - 1), with: .color(.white.opacity(0.16)), lineWidth: 1)
                        var fine = Path(), r = R * 0.36
                        while r < R * 0.86 { fine.addPath(circle(r)); r += 4 }
                        ctx.stroke(fine, with: .color(.white.opacity(0.06)), lineWidth: 0.6)
                        for m in months {
                            var p = Path(); p.move(to: at(m.turn, R * 0.36)); p.addLine(to: at(m.turn, R * 0.86))
                            ctx.stroke(p, with: .color(.white.opacity(0.13)), lineWidth: 1)
                            ctx.draw(Text(m.name).font(.custom("Menlo", size: 9)).foregroundColor(Vinyl.ink.opacity(0.6)), at: at(m.turn + 0.5 / 12, R * 0.925))
                        }
                        for (i, d) in days.enumerated() {
                            let mid = d.turn + 0.5 / 365, len = d.minutes == 0 ? 0.10 : 0.12 + 0.38 * Double(d.minutes) / top
                            var p = Path(); p.move(to: at(mid, R * 0.36)); p.addLine(to: at(mid, R * (0.36 + len)))
                            let color = hover == i ? style.accent : Vinyl.ink.opacity(d.rating == 0 ? 0.4 : 0.25 + 0.15 * Double(d.rating))
                            ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: max(2.5, R * 0.017) + (hover == i ? 1.5 : 0), lineCap: .round))
                        }
                        // Aujourd'hui, en haut.
                        var now = Path(); now.move(to: at(0, R * 0.36)); now.addLine(to: at(0, R * 0.98))
                        ctx.stroke(now, with: .color(style.accent), lineWidth: 2)
                    }
                    Circle().fill(style.accent).frame(width: R * 0.62, height: R * 0.62)
                    VStack(spacing: 1) {
                        Text(String(format: "%.0f", Double(minutes) / 60)).font(.custom("Menlo", size: R * 0.21).weight(.bold))
                        Text("HEURES").font(.custom("Menlo", size: R * 0.062))
                    }
                    .foregroundStyle(Vinyl.wax)
                }
                .contentShape(Circle())
                .onContinuousHover { p in
                    var i: Int?
                    if case .active(let q) = p { i = near(q, c, R) }
                    if hover != i { hover = i }
                }
                .gesture(SpatialTapGesture().onEnded { v in
                    if let i = near(v.location, c, R), let s = days[i].main { open(s.id) }
                })
            }
            .aspectRatio(1, contentMode: .fit)
            Text(caption).azaFont(.caption, mono: true).foregroundStyle(.secondary).lineLimit(1)
        }
        .accessibilityElement().accessibilityLabel("L'année : \(days.count) jours joués, \(minutes / 60) heures")
    }

    private var caption: String {
        guard let i = hover, days.indices.contains(i), let s = days[i].main else {
            return "\(days.count) jour\(days.count > 1 ? "s" : "") joué\(days.count > 1 ? "s" : "") en un an"
        }
        return "\(days[i].day) · \(s.displayTitle)" + (days[i].minutes > 0 ? " · \(days[i].minutes) min" : "")
    }

    /// Le jour joué le plus proche du pointeur, à trois jours près.
    private func near(_ p: CGPoint, _ c: CGPoint, _ R: Double) -> Int? {
        let r = hypot(p.x - c.x, p.y - c.y)
        guard r > R * 0.33, r < R else { return nil }
        var t = (atan2(p.y - c.y, p.x - c.x) + .pi / 2) / (2 * .pi)
        if t < 0 { t += 1 }
        let best = days.indices.min { abs(days[$0].turn - t) < abs(days[$1].turn - t) }
        return best.flatMap { abs(days[$0].turn + 0.5 / 365 - t) < 3.0 / 365 ? $0 : nil }
    }
}
