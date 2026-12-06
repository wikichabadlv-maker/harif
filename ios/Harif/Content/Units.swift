import Foundation

/// A unit of study as shipped in the app: a title, a span of years and its atoms.
/// A survey unit is the skeleton of a period. A deep dive tells one story at
/// length, scene by scene, and only then hands its atoms to memory.
struct StudyUnit: Codable, Identifiable {
    var unit: Int
    var title: String
    var years: String
    var atoms: [Atom]
    /// The scenes of a deep dive, read in order. Empty for a survey unit.
    var story: [Scene]?
    /// The picture that stands for the unit.
    var art: String?
    /// The file name without its extension; unique across worlds.
    var key: String?

    var id: String { key ?? "\(unit)-\(title)" }
    var isDeep: Bool { !(story ?? []).isEmpty }
    /// A unit belongs to the world of its first atom.
    var world: Atom.World { atoms.first?.world ?? .history }

    struct Scene: Codable, Identifiable, Equatable {
        var title: String
        var text: String
        var image: String?
        var id: String { title }
    }

    /// Every unit bundled with the app, in order. Files are named
    /// `<world>-<two-digit unit>.json`, e.g. history-04.json, and deep dives
    /// `history-deep-<name>.json`.
    static func bundled(_ bundle: Bundle = .main) -> [StudyUnit] {
        let urls = bundle.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { url in
            guard let data = try? Data(contentsOf: url),
                  var unit = try? JSONDecoder().decode(StudyUnit.self, from: data) else { return nil }
            unit.key = url.deletingPathExtension().lastPathComponent
            unit.story = unit.story?.map { Scene(title: $0.title.clear, text: $0.text.clear, image: $0.image) }
            return unit
        }
    }
}

extension Int {
    /// A year as it is read: years before the common era are stored negative.
    var yearLabel: String { self < 0 ? "\(-self) לפנה״ס" : String(self) }
}
