import AZACore
import Charts
import SwiftUI

/// Un projet : où il en est, ce qu'il pèse, ses morceaux et ses séances.
struct ProjectEditor: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var prefs: Prefs
    @EnvironmentObject var nav: Nav
    @Environment(\.azaStyle) private var style
    @Binding var project: Project
    var openSession: (Int) -> Void

    var body: some View {
        let sum = store.data.summary(project: project.id)
        Form {
            Section {
                TextField("Titre", text: $project.title)
                Picker("Statut", selection: $project.status) {
                    ForEach(Project.Status.allCases, id: \.self) { Text($0.label).tag($0.rawValue) }
                }
                ColorPicker("Couleur", selection: Binding(get: { Color(hex: project.color) },
                                                          set: { project.color = $0.hex }),
                            supportsOpacity: false)
            }

            Section {
                if !sum.sessions.isEmpty { figures(sum) }
                HStack {
                    Button {
                        let id = store.newSession()
                        store.binding(session: id)?.wrappedValue.projectId = project.id
                        openSession(id)
                    } label: { Label("Nouvelle séance", systemImage: "plus") }
                        .help("Crée une séance déjà rangée dans ce projet")
                    if let last = sum.resumable {
                        Button { if store.resume(last) { nav.pane = .live } } label: {
                            Label("Reprendre la dernière", systemImage: "record.circle")
                        }
                        .help("Démarre une séance avec le matériel de « \(last.displayTitle) », liée à elle")
                    }
                }
            } header: { Text("BILAN").azaHeading() }

            DiscView(project: $project, openSession: openSession).id(project.id)

            // Un seul mois ne montre aucune évolution.
            if sum.monthly.count > 1 && sum.minutes > 0 {
                Section {
                    chart(sum)
                } header: { Text("TEMPS JOUÉ PAR MOIS").azaHeading() }
            }

            if !sum.pieces.isEmpty {
                Section {
                    ForEach(sum.pieces, id: \.last!.id) { piece($0) }
                } header: { Text("MORCEAUX SUIVIS · \(sum.pieces.count)").azaHeading() }
            }

            Section { MultiLine("Description", text: $project.description, minHeight: 60) }

            Section {
                if sum.sessions.isEmpty { Text("Aucune séance dans ce projet.").foregroundStyle(.secondary) }
                ForEach(sum.sessions) { s in
                    HStack {
                        Button { openSession(s.id) } label: {
                            SessionRow(session: s).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if let i = project.tracks.firstIndex(where: { $0.sessionId == s.id }) {
                            Text("n° \(i + 1)").azaFont(.caption, mono: true).foregroundStyle(.tint).fixedSize()
                                .help("Morceau \(i + 1) du disque")
                        } else if s.sessionType == "music" {
                            Button("+ Disque") { project.addToDisc(s) }
                                .buttonStyle(.borderless).azaFont(.caption).fixedSize()
                                .help("Mettre cette séance au bout du disque")
                        }
                    }
                }
            } header: { Text("SÉANCES · \(sum.sessions.count)").azaHeading() }
        }
        .formStyle(.grouped)
    }

    private func figures(_ s: ProjectSummary) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10, alignment: .topLeading)], alignment: .leading, spacing: 10) {
            figure("\(s.sessions.count)", s.sessions.count > 1 ? "séances" : "séance")
            if s.minutes > 0 { figure(Self.duration(s.minutes), "de jeu") }
            if let r = s.rating { figure(String(format: "%.1f ★", locale: Locale(identifier: "fr_FR"), r), "note moyenne") }
            if s.release > 0 { figure("\(s.release) ◆", "potentiel release") }
            if s.rework > 0 { figure("\(s.rework) ↻", "à retravailler") }
            if s.failed > 0 { figure("\(s.failed) ✕", s.failed > 1 ? "ratées" : "ratée") }
            if let a = s.first, let b = s.last {
                figure(b, a == b ? "seule date" : "depuis le \(a)")
            }
        }
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).azaFont(.title3, mono: true).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).azaFont(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
    }

    private func chart(_ s: ProjectSummary) -> some View {
        // Les annotations de Charts n'héritent pas des EnvironmentObject.
        let font = prefs.font(.caption2), accent = style.accent
        return Chart(s.monthly, id: \.month) { m in
            BarMark(x: .value("mois", m.month), y: .value("minutes", m.minutes))
                .foregroundStyle(accent)
                .annotation(position: .top) { if m.minutes > 0 { Text(Self.duration(m.minutes)).font(font) } }
        }
        .chartYAxis(.hidden)
        .frame(height: 130)
    }

    private func piece(_ chain: [Session]) -> some View {
        let last = chain.last!
        let min = chain.compactMap(\.durationMin).reduce(0, +)
        return VStack(alignment: .leading, spacing: 2) {
            Button(last.displayTitle) { openSession(last.id) }
                .buttonStyle(.link).azaFont(.body, mono: true).lineLimit(1)
                .help("Ouvrir la dernière séance de ce morceau")
            Text(["\(chain.count) séances", min > 0 ? Self.duration(min) : "", "\(chain[0].date) → \(last.date)",
                  String(repeating: "★", count: last.rating ?? 0), last.failed ? "✕ ratée" : "", last.toRework ? "↻ à retravailler" : "",
                  last.releasePotential ? "◆ potentiel release" : ""].filter { !$0.isEmpty }.joined(separator: " · "))
                .azaFont(.caption, mono: true).foregroundStyle(.secondary).lineLimit(2)
        }
    }

    static func duration(_ min: Int) -> String {
        min < 60 ? "\(min) min" : min % 60 == 0 ? "\(min / 60) h" : String(format: "%d h %02d", min / 60, min % 60)
    }
}
