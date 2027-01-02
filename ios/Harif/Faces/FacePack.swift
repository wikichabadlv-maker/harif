import SwiftUI
import UIKit

/// The people, their photographs and what is worth knowing about each.
/// The photographs belong to others and show real people, many of them alive,
/// so they are never part of the app or of its public code: he brings them
/// once, as a private file, and they stay on his phone.
struct FacePack: Codable {
    var version: Int
    var title: String
    var halls: [Hall]
    var people: [Person]
    var photos: [Photo]

    /// A group of people who are learned together, because they stood together.
    struct Hall: Codable, Identifiable {
        var id: String
        var title: String
        /// The one question this hall answers.
        var ask: String
        var intro: String
        var people: [String]
        var scenes: [String]?
    }

    struct Person: Codable, Identifiable, Equatable {
        var id: String
        var name: String
        /// The family name, or what everyone called him.
        var short: String
        /// Other ways of writing the name that count as right.
        var also: [String]?
        var role: String
        var years: String?
        /// What the eye can hold on to, in the photographs themselves.
        var look: String?
        /// A picture that ties the name to the man.
        var hook: String?
        var story: String?
        var facts: [Fact]
        var source: String?

        static func == (a: Person, b: Person) -> Bool { a.id == b.id }
    }

    struct Fact: Codable, Identifiable {
        /// role, place, bond, life or deed: one key per fact of a person.
        var k: String
        /// The question, without the name in it.
        var q: String
        var t: String
        var lures: [String]?
        /// The same fact as a detective's clue.
        var clue: String?
        var id: String { k }
    }

    struct Photo: Codable, Identifiable {
        var id: String
        /// Where the picture lies in the file.
        var at: Int
        var size: Int
        /// Width divided by height.
        var ratio: Double
        var faces: [Face]
        var year: String?
        var place: String?
        var caption: String?
        var credit: String
        var source: String?

        var isScene: Bool { faces.count > 1 }
    }

    struct Face: Codable {
        /// Who it is, by the caption at the source. Nobody is named by guess.
        var p: String?
        /// Left, top, width and height, as shares of the picture.
        var b: [Double]

        var box: CGRect { b.count == 4 ? CGRect(x: b[0], y: b[1], width: b[2], height: b[3]) : .zero }
    }
}

/// Where the file stands once it was brought in.
@MainActor
final class FaceShelf: ObservableObject {
    static let shared = FaceShelf()
    static let ending = "safrafaces"
    private static let mark = Data("SAFRAFACES1\n".utf8)

    enum Trouble: LocalizedError {
        case strange, unreadable
        var errorDescription: String? {
            switch self {
            case .strange: "זה לא קובץ התמונות. שם הקובץ הנכון מסתיים ב־safrafaces"
            case .unreadable: "הקובץ לא נפתח. נסה לשמור אותו קודם באפליקציית הקבצים ולבחור אותו משם."
            }
        }
    }

    @Published private(set) var pack: FacePack?
    private var blobs = Data()
    private var start = 0
    private var byPerson: [String: FacePack.Person] = [:]
    private var ofPerson: [String: [FacePack.Photo]] = [:]
    private let kept = NSCache<NSString, UIImage>()
    private let file = URL.applicationSupportDirectory.appending(path: "faces.safrafaces")

    private init() {
        if Stagehand.screen == "faces" {
            if Stagehand.demo { try? open(FaceSample.make()) }
            return
        }
        if let data = try? Data(contentsOf: file, options: .mappedIfSafe) { try? open(data) }
    }

    /// Brings a file in. What was learned stays: memory is kept by person, not by file.
    func bring(_ url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw Trouble.unreadable }
        try open(data)
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
    }

    func arrive(_ url: URL) -> String {
        do {
            try bring(url)
            return "\(pack?.people.count ?? 0) אנשים ו־\(pack?.photos.count ?? 0) תמונות נמצאים עכשיו באפליקציה, ורק בטלפון שלך. הם מחכים במסך ״פנים״."
        } catch { return error.localizedDescription }
    }

    private func open(_ data: Data) throws {
        let head = Self.mark.count
        guard data.count > head + 4, data.prefix(head) == Self.mark else { throw Trouble.strange }
        let length = (0..<4).reduce(0) { $0 | Int(data[data.startIndex + head + $1]) << (8 * $1) }
        let text = head + 4
        guard length > 0, data.count >= text + length,
              let found = try? JSONDecoder().decode(FacePack.self, from: data.subdata(in: text..<(text + length))),
              !found.people.isEmpty else { throw Trouble.strange }
        blobs = data
        start = text + length
        kept.removeAllObjects()
        byPerson = Dictionary(found.people.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        ofPerson = [:]
        for photo in found.photos {
            for id in Set(photo.faces.compactMap(\.p)) { ofPerson[id, default: []].append(photo) }
        }
        pack = found
    }

    // MARK: Asking the shelf

    func person(_ id: String) -> FacePack.Person? { byPerson[id] }
    func photo(_ id: String) -> FacePack.Photo? { pack?.photos.first { $0.id == id } }

    /// Every photograph he appears in, those of him alone first.
    func photos(of id: String) -> [FacePack.Photo] { (ofPerson[id] ?? []).sorted { $0.faces.count < $1.faces.count } }

    func image(_ photo: FacePack.Photo) -> UIImage? {
        if let image = kept.object(forKey: photo.id as NSString) { return image }
        let from = start + photo.at
        guard photo.at >= 0, photo.size > 0, from + photo.size <= blobs.count,
              let image = UIImage(data: blobs.subdata(in: from..<(from + photo.size))) else { return nil }
        kept.setObject(image, forKey: photo.id as NSString)
        return image
    }

    /// One man's face cut out of a photograph, with the hat and the beard around it.
    func face(_ id: String, in photo: FacePack.Photo, tight: Bool = false) -> UIImage? {
        let key = "\(photo.id)|\(id)|\(tight)" as NSString
        if let tile = kept.object(forKey: key) { return tile }
        guard let whole = image(photo)?.cgImage, let spot = photo.faces.first(where: { $0.p == id })?.box, spot.width > 0 else { return nil }
        let size = CGSize(width: whole.width, height: whole.height)
        let wide = spot.width * size.width, high = spot.height * size.height
        // In a crowd the cut stays close, so that no neighbour answers for him.
        let side = max(wide, high) * (tight ? 1.15 : (photo.isScene ? 1.7 : 2.3))
        let middle = CGPoint(x: spot.midX * size.width, y: spot.midY * size.height + (tight ? 0 : high * 0.06))
        var cut = CGRect(x: middle.x - side / 2, y: middle.y - side / 2, width: side, height: side)
        cut.size.width = min(cut.width, size.width, size.height)
        cut.size.height = cut.width
        cut.origin.x = min(max(cut.minX, 0), size.width - cut.width)
        cut.origin.y = min(max(cut.minY, 0), size.height - cut.height)
        guard let part = whole.cropping(to: cut.integral) else { return nil }
        let tile = UIImage(cgImage: part)
        kept.setObject(tile, forKey: key)
        return tile
    }

    /// Who could be mistaken for him: first those of his own hall, then the rest.
    func lures(for id: String, count: Int = 3, among: [String]? = nil) -> [FacePack.Person] {
        guard let pack else { return [] }
        let near = Set(pack.halls.filter { $0.people.contains(id) }.flatMap(\.people))
        let pool = (among.map { ids in pack.people.filter { ids.contains($0.id) } } ?? pack.people)
            .filter { $0.id != id && !photos(of: $0.id).isEmpty && $0.name != person(id)?.name }
        let close = pool.filter { near.contains($0.id) }.shuffled()
        let far = pool.filter { !near.contains($0.id) }.shuffled()
        return Array((close + far).prefix(count))
    }
}

// MARK: Memory

extension FacePack.Person {
    var key: String { "face-\(id)" }
    func key(_ fact: FacePack.Fact) -> String { "face-\(id)-\(fact.k)" }

    /// Whether a typed name is his. The family name is enough, and one slip
    /// of the finger is forgiven in a name long enough to bear it.
    func answers(to typed: String) -> Bool {
        let said = Self.plain(typed)
        guard said.count >= 2 else { return false }
        let names = ([name, short] + (also ?? [])).map(Self.plain)
        if names.contains(said) { return true }
        let family = Self.plain(short)
        if said.hasSuffix(" " + family) { return true }
        return names.contains { $0.count >= 5 && Self.distance($0, said) <= 1 }
    }

    private static func plain(_ text: String) -> String {
        var clean = text
        for title in ["הרב ", "ר׳ ", "ר' ", "רבי ", "הרה״ח ", "ד״ר ", "מר "] where clean.hasPrefix(title) { clean.removeFirst(title.count) }
        return clean.filter { $0.isLetter || $0 == " " || $0 == "-" || $0 == "־" }
            .replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "־", with: " ")
            .split(separator: " ").joined(separator: " ")
    }

    private static func distance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        guard abs(a.count - b.count) <= 1 else { return 9 }
        var row = Array(0...b.count)
        for i in 0..<a.count {
            var last = row[0]
            row[0] = i + 1
            for j in 0..<b.count {
                let here = row[j + 1]
                row[j + 1] = min(row[j] + 1, here + 1, last + (a[i] == b[j] ? 0 : 1))
                last = here
            }
        }
        return row[b.count]
    }
}

@MainActor
extension Mind {
    func knows(_ person: FacePack.Person) -> Bool { state(person.key).mastery > .new }

    /// Faces whose time to return has come, the most overdue first.
    func dueFaces(_ pack: FacePack?, at now: Date = .now) -> [FacePack.Person] {
        (pack?.people ?? []).filter { knows($0) && !FaceShelf.shared.photos(of: $0.id).isEmpty && state($0.key).trace.due <= now }
            .sorted { state($0.key).trace.due < state($1.key).trace.due }
    }

    func freshFaces(in hall: FacePack.Hall, _ shelf: FaceShelf) -> [FacePack.Person] {
        hall.people.compactMap(shelf.person).filter { !knows($0) && !shelf.photos(of: $0.id).isEmpty }
    }
}
