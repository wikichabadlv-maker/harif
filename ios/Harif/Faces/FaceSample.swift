import UIKit

/// Drawn people who never lived, in the shape of the real file, for the
/// build machine's photographs. Real faces never pass through it.
enum FaceSample {
    private static let names = ["אהרן דוגמה", "ברוך ניסיון", "גד תרגיל", "דוד משל", "חיים טיוטה", "יונה מתאר", "נח סקיצה", "עזרא שרטוט"]

    static func make() -> Data {
        var photos: [FacePack.Photo] = []
        var blob = Data()
        func add(_ id: String, _ image: UIImage, _ faces: [FacePack.Face], _ year: String) {
            let data = image.jpegData(compressionQuality: 0.85) ?? Data()
            photos.append(FacePack.Photo(id: id, at: blob.count, size: data.count, ratio: image.size.width / image.size.height, faces: faces,
                                         year: year, place: "חדר הדגמה", caption: "ציור הדגמה. האנשים כאן לא קיימים.", credit: "ציור", source: nil))
            blob.append(data)
        }
        for index in names.indices {
            for age in 0..<2 {
                let image = draw(CGSize(width: 480, height: 600)) { context in
                    ground(context, CGSize(width: 480, height: 600), index + age)
                    man(context, at: CGPoint(x: 240, y: 270), scale: 1.7, index, age: age)
                }
                add("s\(index)\(age)", image, [FacePack.Face(p: "s\(index)", b: [0.28, 0.25, 0.44, 0.42])], age == 0 ? "תש״כ" : "תש״ן")
            }
        }
        let size = CGSize(width: 900, height: 560)
        var faces: [FacePack.Face] = []
        let row = draw(size) { context in
            ground(context, size, 3)
            for index in 0..<6 {
                let x = 90 + Double(index) * 144, y = index % 2 == 0 ? 190.0 : 300.0
                man(context, at: CGPoint(x: x, y: y), scale: 0.62, index, age: 1)
                faces.append(FacePack.Face(p: index == 5 ? nil : "s\(index)", b: [(x - 42) / 900, (y - 48) / 560, 84 / 900, 100 / 560]))
            }
        }
        add("scene", row, faces, "תשל״ב")
        let roles = ["ספרן", "משפיע", "מזכיר", "שליח", "צלם", "סופר", "חזן", "רופא"]
        let people = names.enumerated().map { index, name in
            FacePack.Person(id: "s\(index)", name: name, short: String(name.split(separator: " ").last ?? ""), also: nil, role: roles[index], years: "תר״פ–תש״פ",
                            look: "הצורה של הזקן, והגבות", hook: "השם והפנים נפגשים במילה אחת",
                            story: "זה טקסט הדגמה. כאן יבוא סיפור קצר על האדם, כזה שאפשר לספר הלאה.",
                            facts: [FacePack.Fact(k: "role", q: "מה היה תפקידו?", t: roles[index], lures: roles.filter { $0 != roles[index] }.prefix(3).map { $0 }, clue: "הוא עבד קרוב לספרים, ואנשים באו אליו לשאול."),
                                    FacePack.Fact(k: "place", q: "מאיפה הגיע?", t: "עיר הדגמה \(index + 1)", lures: nil, clue: "נולד בעיר קטנה ליד נהר.")],
                            source: "הדגמה")
        }
        let pack = FacePack(version: 1, title: "הדגמה", halls: [
            FacePack.Hall(id: "h1", title: "אולם ההדגמה", ask: "מי אלה, ומה הם עשו?", intro: "שמונה אנשים מצוירים, כדי לראות איך האולם נראה.", people: people.map(\.id), scenes: ["scene"]),
        ], people: people, photos: photos)
        let text = (try? JSONEncoder().encode(pack)) ?? Data()
        var file = Data("SAFRAFACES1\n".utf8)
        for shift in 0..<4 { file.append(UInt8((text.count >> (8 * shift)) & 0xFF)) }
        return file + text + blob
    }

    private static func draw(_ size: CGSize, _ work: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { work($0.cgContext) }
    }

    private static func ground(_ context: CGContext, _ size: CGSize, _ seed: Int) {
        UIColor(hue: 0.07, saturation: 0.25, brightness: 0.55 + Double(seed % 3) * 0.1, alpha: 1).setFill()
        context.fill(CGRect(origin: .zero, size: size))
    }

    private static func man(_ context: CGContext, at middle: CGPoint, scale: Double, _ seed: Int, age: Int) {
        func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: UIColor) {
            color.setFill()
            context.fillEllipse(in: CGRect(x: middle.x + (x - w / 2) * scale, y: middle.y + (y - h / 2) * scale, width: w * scale, height: h * scale))
        }
        func block(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: UIColor) {
            color.setFill()
            context.fill(CGRect(x: middle.x + (x - w / 2) * scale, y: middle.y + (y - h / 2) * scale, width: w * scale, height: h * scale))
        }
        let coat = UIColor(white: 0.1, alpha: 1)
        let hair = age == 1 ? UIColor(white: 0.86, alpha: 1) : [UIColor.brown, .black, UIColor(red: 0.6, green: 0.3, blue: 0.12, alpha: 1)][seed % 3]
        oval(0, 180, 210, 220, coat)
        oval(0, 52, 96 + Double(seed % 4) * 12, 110 + Double(seed % 3) * 34, hair)
        oval(0, 0, 100, 124, UIColor(red: 0.92, green: 0.76, blue: 0.64, alpha: 1))
        oval(0, 48, 84, 44, hair)
        oval(-21, -8, 11, 9, .black)
        oval(21, -8, 11, 9, .black)
        block(-21, -22, 28, 4 + Double(seed % 3) * 2, hair)
        block(21, -22, 28, 4 + Double(seed % 3) * 2, hair)
        oval(0, 12, 15 + Double(seed % 2) * 5, 26, UIColor(red: 0.84, green: 0.65, blue: 0.53, alpha: 1))
        if seed % 2 == 0 {
            UIColor.darkGray.setStroke()
            context.setLineWidth(3 * scale)
            for side in [-21.0, 21] { context.strokeEllipse(in: CGRect(x: middle.x + (side - 17) * scale, y: middle.y - 23 * scale, width: 34 * scale, height: 30 * scale)) }
        }
        block(0, -48, 150 - Double(seed % 3) * 14, 9, coat)
        block(0, -76, 92, 54, coat)
    }
}
