import AZACore
import SwiftUI

/// Le motif tramé d'un titre, à la taille qu'on veut.
struct MotifView: View, Equatable {
    let seed: String
    var ink: Color = Vinyl.wax
    var paper: Color
    var cell: CGFloat = 3

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper))
            let m = Motif(seed), cols = max(1, Int((size.width / cell).rounded(.up))), rows = max(1, Int((size.height / cell).rounded(.up)))
            var p = Path()
            for y in 0..<rows {
                for x in 0..<cols where m.dot(x, y, of: cols, rows) {
                    p.addRect(CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: cell, height: cell))
                }
            }
            ctx.fill(p, with: .color(ink), style: FillStyle(antialiased: false))
        }
        .accessibilityHidden(true)
    }
}

/// La pochette d'une séance : motif de son titre, couleur de son projet.
struct SessionCover: View {
    @EnvironmentObject var store: Store
    let session: Session
    var cell: CGFloat = 2

    static func paper(_ s: Session, _ data: AZAData) -> Color {
        data.project(s.projectId).map { Color(hex: $0.color).mixed(with: .white, 0.12) } ?? Color(hex: "#A39C91")
    }

    var body: some View {
        MotifView(seed: session.displayTitle, paper: Self.paper(session, store.data), cell: cell).equatable()
    }
}

/// En tête d'une fiche de séance : sa pochette, son titre, l'essentiel.
struct SessionBanner: View {
    @EnvironmentObject var store: Store
    @Environment(\.azaStyle) private var style
    let session: Session

    var body: some View {
        let s = session
        ZStack(alignment: .bottomLeading) {
            SessionCover(session: s, cell: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text(s.displayTitle.uppercased()).azaFont(.title, mono: true).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.5)
                HStack(spacing: 8) {
                    Text(([s.displayTitle == s.date ? "" : s.date, s.mode] + (s.durationMin.map { ["\($0) min"] } ?? [])).filter { !$0.isEmpty }.joined(separator: " · "))
                    if let r = s.rating, r > 0 { Text(String(repeating: "★", count: r)).foregroundStyle(style.accent) }
                    if s.failed { Text("RATÉE").foregroundStyle(style.accent) }
                }
                .azaFont(.caption, mono: true).foregroundStyle(Vinyl.ink.opacity(0.75))
            }
            .foregroundStyle(Vinyl.ink)
            .padding(.horizontal, 12).padding(.vertical, 8).background(Vinyl.wax)
        }
        .frame(height: 118).clipShape(RoundedRectangle(cornerRadius: 5))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Cartes tirées

/// Une carte du tirage, qui se retourne quand elle change.
struct DrawCard: View {
    enum Look { case accent, paper, night }
    let label: String
    let title: String
    let detail: String
    let look: Look
    let order: Int
    var again: (() -> Void)?
    @Environment(\.azaStyle) private var style

    var body: some View {
        let ground = look == .night ? Vinyl.wax : Vinyl.ink, text = look == .night ? Vinyl.ink : Vinyl.wax
        ZStack {
            VStack(alignment: .leading, spacing: 0) {
                MotifView(seed: title, ink: look == .night ? Vinyl.ink : Vinyl.wax,
                          paper: look == .accent ? style.accent : ground, cell: 4).equatable()
                    .frame(height: 138)
                Rectangle().fill(text).frame(height: 2)
                VStack(alignment: .leading, spacing: 6) {
                    Text(label).azaFont(.caption2, mono: true).foregroundStyle(look == .night ? style.accent : text.opacity(0.6))
                    Text(title).font(.custom("Menlo", size: look == .night ? 15 : 19).weight(.bold))
                        .lineLimit(5).minimumScaleFactor(0.6).fixedSize(horizontal: false, vertical: false)
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom) {
                        Text(detail).azaFont(.caption).foregroundStyle(text.opacity(0.65)).lineLimit(3)
                        Spacer(minLength: 4)
                        if let again {
                            Button(action: again) { Image(systemName: "arrow.triangle.2.circlepath").frame(width: 24, height: 24).contentShape(Rectangle()) }
                                .buttonStyle(.plain).accessibilityLabel("Tirer une autre carte : \(label.lowercased())")
                                .help("Tirer une autre carte à la place")
                        }
                    }
                }
                .padding(12)
            }
            .foregroundStyle(text)
            .background(ground)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(look == .night ? Vinyl.ink.opacity(0.35) : .black.opacity(0.25)))
            .shadow(color: .black.opacity(0.35), radius: 7, y: 4)
            .id(title)
            .transition(.asymmetric(insertion: AnyTransition.modifier(active: Flip(angle: -90), identity: Flip(angle: 0))
                .animation(.easeOut(duration: 0.4).delay(Double(order) * 0.09)), removal: .identity))
        }
        .frame(maxWidth: .infinity).frame(height: 306)
    }

    private struct Flip: ViewModifier {
        let angle: Double
        func body(content: Content) -> some View {
            content.rotation3DEffect(.degrees(angle), axis: (0, 1, 0), perspective: 0.4).opacity(angle == 0 ? 1 : 0.2)
        }
    }
}
