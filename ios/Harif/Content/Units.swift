import Foundation

/// A unit of study as shipped in the app: a title, a span of years and its atoms.
struct StudyUnit: Codable, Identifiable {
    var unit: Int
    var title: String
    var years: String
    var atoms: [Atom]
    var id: Int { unit }

    /// Every unit bundled with the app, in order. Files are named
    /// `<world>-<two-digit unit>.json`, e.g. history-04.json.
    static func bundled(_ bundle: Bundle = .main) -> [StudyUnit] {
        let urls = bundle.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { url in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(StudyUnit.self, from: data)
        }
    }
}
