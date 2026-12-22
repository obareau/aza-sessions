import AZACore
import SwiftUI

/// Mesures du vinyle, en parts de son rayon.
enum Vinyl {
    static let edge = 0.965, label = 0.34, inner = 0.40
    static let pivot = CGPoint(x: 1.08, y: -0.80), arm = 1.28
    static let ink = Color(hex: "#E8E4DC"), wax = Color(hex: "#0B0A09")

    static func radius(_ x: Double) -> Double { edge - (edge - inner) * x }
    static func place(_ r: Double) -> Double { (edge - r) / (edge - inner) }

    /// Rotation du bras pour que l'aiguille soit à `r` du centre.
    static func angle(_ r: Double) -> Angle {
        let d = hypot(pivot.x, pivot.y)
        let a = (r * r - arm * arm + d * d) / (2 * d), h = max(0, r * r - a * a).squareRoot()
        let u = CGPoint(x: pivot.x / d, y: pivot.y / d)
        let s = CGPoint(x: a * u.x - h * u.y, y: a * u.y + h * u.x)
        return .radians(atan2(-(s.x - pivot.x), s.y - pivot.y))
    }

    static func strength(_ s: DiscTrack.State) -> Double {
        switch s {
        case .rough: 0.36
        case .mix: 0.62
        case .ready: 1
        }
    }
}

/// Le disque sur sa platine. On pose l'aiguille où on veut, à la souris.
struct VinylView: View {
    let title: String
    let tracks: [DiscTrack]
    let rings: [Range<Double>]
    let waves: [Int: [Float]]
    let playing: Int?
    let spinning: Bool
    /// Position de l'aiguille (0…1), nil : bras au repos.
    let needle: Double?
    @Binding var hover: Int?
    var drop: (Double?) -> Void
    var tapLabel: () -> Void
    @Local private var drag: Double?
    @Environment(\.azaStyle) private var style

    var body: some View {
        GeometryReader { g in
            let R = max(40, min(g.size.width / 2.36, g.size.height / 2.12))
            let c = CGPoint(x: g.size.width / 2 - 0.14 * R, y: g.size.height / 2)
            ZStack {
                Circle().fill(.black.opacity(0.35)).frame(width: 2 * R, height: 2 * R).blur(radius: R * 0.06)
                    .position(x: c.x, y: c.y + R * 0.04)
                Spinner(spinning: spinning) {
                    ZStack {
                        Grooves(tracks: tracks, rings: rings, waves: waves, playing: playing, hover: hover, accent: style.accent).equatable()
                        DiscLabel(title: title, count: tracks.count, accent: style.accent).equatable()
                            .frame(width: 2 * R * Vinyl.label, height: 2 * R * Vinyl.label)
                    }
                    .frame(width: 2 * R, height: 2 * R)
                }
                .position(c)
                sheen.frame(width: 2 * R, height: 2 * R).position(c).allowsHitTesting(false)
                arm(R).position(x: c.x + Vinyl.pivot.x * R, y: c.y + Vinyl.pivot.y * R).allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .onContinuousHover { p in
                var i: Int?
                if case .active(let q) = p { i = DiscGroove.hit(place(q, c, R), rings)?.index }
                if hover != i { hover = i }
            }
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { v in
                    let x = place(v.location, c, R)
                    drag = place(v.startLocation, c, R) > 1 ? nil : min(1, max(-0.25, x))
                }
                .onEnded { v in
                    drag = nil
                    let start = hypot(v.startLocation.x - c.x, v.startLocation.y - c.y) / R
                    if start < Vinyl.label { tapLabel(); return }
                    let x = place(v.location, c, R)
                    if start <= 1.2 { drop((0..<1).contains(x) ? x : nil) }
                })
        }
        .accessibilityElement()
        .accessibilityLabel("Vinyle : \(title), \(tracks.count) morceaux")
    }

    private func place(_ p: CGPoint, _ c: CGPoint, _ R: CGFloat) -> Double {
        Vinyl.place(hypot(p.x - c.x, p.y - c.y) / R)
    }

    /// Le reflet ne tourne pas : c'est la lumière de la pièce.
    private var sheen: some View {
        let l = Color.white
        return Circle().fill(AngularGradient(stops: [
            .init(color: l.opacity(0), location: 0), .init(color: l.opacity(0), location: 0.05),
            .init(color: l.opacity(0.15), location: 0.115), .init(color: l.opacity(0), location: 0.19),
            .init(color: l.opacity(0), location: 0.55), .init(color: l.opacity(0.12), location: 0.615),
            .init(color: l.opacity(0), location: 0.69), .init(color: l.opacity(0), location: 1),
        ], center: .center))
        .mask {
            GeometryReader { g in
                Circle().strokeBorder(.white, lineWidth: g.size.width / 2 * (1 - Vinyl.label))
            }
        }
    }

    private func arm(_ R: CGFloat) -> some View {
        let L = R * Vinyl.arm, w = R * 0.022
        let metal = LinearGradient(colors: [Color(white: 0.55), Color(white: 0.92), Color(white: 0.5)], startPoint: .leading, endPoint: .trailing)
        let r = (drag ?? needle).map(Vinyl.radius) ?? 1.15
        return ZStack {
            Circle().fill(Color(white: 0.16)).overlay(Circle().strokeBorder(Color(white: 0.34), lineWidth: 1.5))
                .frame(width: R * 0.24, height: R * 0.24)
            ZStack {
                RoundedRectangle(cornerRadius: 3).fill(Color(white: 0.24)).frame(width: R * 0.085, height: R * 0.13).offset(y: -R * 0.15)
                Capsule().fill(metal).frame(width: w, height: L + R * 0.14).offset(y: (L - R * 0.14) / 2)
                RoundedRectangle(cornerRadius: 2).fill(style.accent).frame(width: R * 0.062, height: R * 0.13).offset(y: L - R * 0.055)
            }
            .rotationEffect(Vinyl.angle(r))
            .shadow(color: .black.opacity(0.5), radius: R * 0.015, x: R * 0.012, y: R * 0.02)
            .animation(.easeInOut(duration: drag == nil ? 0.45 : 0.06), value: r)
            Circle().fill(metal).frame(width: R * 0.09, height: R * 0.09)
        }
        .frame(width: 1, height: 1)
    }
}

/// Fait tourner son contenu à 33 tours ⅓, sans le redessiner. À l'arrêt, le
/// disque finit son tour et se remet droit.
private struct Spinner<Content: View>: View {
    let spinning: Bool
    let content: Content
    @Local private var since: Date?
    @Local private var rest = 0.0
    @Environment(\.accessibilityReduceMotion) private var still

    init(spinning: Bool, @ViewBuilder content: () -> Content) { self.spinning = spinning; self.content = content() }

    var body: some View {
        TimelineView(.animation(paused: since == nil)) { t in
            content.rotationEffect(.degrees(rest + (since.map { max(0, t.date.timeIntervalSince($0)) * 200 } ?? 0)))
        }
        .onAppear { if spinning && !still { since = Date() } }
        .onChange(of: spinning) { on in
            if on { if !still { since = Date() } } else if let s = since {
                let now = rest + Date().timeIntervalSince(s) * 200
                rest = now.truncatingRemainder(dividingBy: 360)
                since = nil
                withAnimation(.easeOut(duration: 1.1)) { rest = 360 }
            }
        }
    }
}

/// Les sillons : une spirale par morceau, qui tremble comme son vrai son.
/// Plus un morceau est avancé, plus il est clair ; celui qui joue est orange.
private struct Grooves: View, Equatable {
    let tracks: [DiscTrack]
    let rings: [Range<Double>]
    let waves: [Int: [Float]]
    let playing: Int?
    let hover: Int?
    let accent: Color

    var body: some View {
        Canvas { ctx, size in
            let R = min(size.width, size.height) / 2, c = CGPoint(x: size.width / 2, y: size.height / 2)
            func circle(_ r: Double) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)) }
            ctx.fill(circle(R), with: .color(Vinyl.wax))
            ctx.stroke(circle(R - 1), with: .color(.white.opacity(0.16)), lineWidth: 1)
            var fine = Path()
            var r = R * (Vinyl.label + 0.015)
            while r < R * 0.985 { fine.addPath(circle(r)); r += 2.6 }
            ctx.stroke(fine, with: .color(.white.opacity(0.045)), lineWidth: 0.6)

            for (i, t) in tracks.enumerated() where rings.indices.contains(i) {
                let out = R * Vinyl.radius(rings[i].lowerBound) - 3, inn = R * Vinyl.radius(rings[i].upperBound) + 3
                let on = playing == i
                let color = on ? accent : Vinyl.ink.opacity(min(1, Vinyl.strength(t.state) + (hover == i ? 0.3 : 0)))
                guard out > inn else { continue }
                guard let w = waves[t.id], !w.isEmpty else {
                    // Pas de son : une plage lisse, en pointillé.
                    ctx.stroke(circle((out + inn) / 2), with: .color(color.opacity(0.8)), style: StrokeStyle(lineWidth: 1, dash: [2, 6]))
                    continue
                }
                let turns = max(1, ((out - inn) / max(2.7, R * 0.0135)).rounded()), pitch = (out - inn) / turns
                let steps = Int(turns * 480)
                var p = Path()
                for k in 0...steps {
                    let f = Double(k) / Double(steps)
                    let v = pow(Double(w[min(w.count - 1, Int(f * Double(w.count)))]), 0.8)
                    let q = out - (out - inn) * f + (k % 2 == 0 ? 1 : -1) * v * pitch * 0.62
                    // Départ décalé d'un morceau à l'autre : sinon les raccords s'alignent.
                    let a = Double(k) / 480 * 2 * .pi + Double(i) * 2.4
                    let at = CGPoint(x: c.x + q * cos(a), y: c.y + q * sin(a))
                    if k == 0 { p.move(to: at) } else { p.addLine(to: at) }
                }
                if on { ctx.stroke(p, with: .color(accent.opacity(0.22)), lineWidth: 3.5) }
                ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: 0.75, lineJoin: .round))
            }
        }
    }
}

/// L'étiquette : un motif tramé tiré du titre, donc propre à chaque disque.
private struct DiscLabel: View, Equatable {
    let title: String
    let count: Int
    let accent: Color
    private static let bayer: [[Double]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

    var body: some View {
        GeometryReader { g in
            let d = g.size.width
            ZStack {
                Canvas { ctx, size in
                    let seed = title.unicodeScalars.reduce(5381.0) { ($0 * 33 + Double($1.value)).truncatingRemainder(dividingBy: 99991) }
                    let n = 52, cell = size.width / Double(n)
                    let fx = 3 + seed.truncatingRemainder(dividingBy: 5), fy = 2 + (seed / 7).truncatingRemainder(dividingBy: 6)
                    var p = Path()
                    for y in 0..<n {
                        for x in 0..<n {
                            let u = (Double(x) + 0.5) / Double(n) * 2 - 1, v = (Double(y) + 0.5) / Double(n) * 2 - 1
                            guard hypot(u, v) < 0.97, abs(v) > 0.36 else { continue }
                            let wave = 0.5 + 0.5 * sin(fx * u + seed) * cos(fy * v + seed / 3)
                            let ink = wave * min(1, (abs(v) - 0.30) * 1.8)
                            if ink > (Self.bayer[y % 4][x % 4] + 0.5) / 16 {
                                p.addRect(CGRect(x: Double(x) * cell, y: Double(y) * cell, width: cell + 0.3, height: cell + 0.3))
                            }
                        }
                    }
                    ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(accent))
                    ctx.fill(p, with: .color(Vinyl.wax))
                }
                Text(title.uppercased()).font(.custom("Menlo", size: d * 0.095).weight(.bold)).foregroundStyle(Vinyl.wax)
                    .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.4).frame(width: d * 0.84).offset(y: -d * 0.095)
                Text("\(count) TITRE\(count > 1 ? "S" : "") · 33⅓").font(.custom("Menlo", size: d * 0.058)).foregroundStyle(Vinyl.wax)
                    .offset(y: d * 0.105)
                Circle().fill(Color(white: 0.75)).frame(width: d * 0.055, height: d * 0.055)
            }
        }
    }
}

/// Le son d'un morceau en barres ; la part jouée est en couleur.
struct WaveBars: View, Equatable {
    let wave: [Float]
    /// 0…1, nil si le morceau ne joue pas.
    let progress: Double?
    let ink: Color
    let accent: Color

    var body: some View {
        Canvas { ctx, size in
            let n = max(1, Int(size.width / 3))
            for i in 0..<n {
                let f = Double(i) / Double(n)
                let lo = Int(f * Double(wave.count)), hi = max(lo + 1, Int(Double(i + 1) / Double(n) * Double(wave.count)))
                let v = wave.isEmpty ? 0 : Double(wave[lo..<min(hi, wave.count)].max() ?? 0)
                let h = max(1.5, size.height * pow(v, 0.8))
                let done = progress.map { f < $0 } ?? false
                ctx.fill(Path(CGRect(x: Double(i) * 3, y: (size.height - h) / 2, width: 2, height: h)),
                         with: .color(done ? accent : ink.opacity(progress == nil ? 0.45 : 0.7)))
            }
        }
    }
}
