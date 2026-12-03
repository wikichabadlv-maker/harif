import SwiftUI

/// The courier's road around the real world: twelve cities, each with the
/// landmark that rises on the horizon as he nears it.
struct RunnerStop: Identifiable, Equatable {
    let id: String
    let name: String
    let country: String
    let code: String
    let continent: String
    let lat: Double
    let lon: Double
    let landmark: String
    /// Which roadside scenery and sky the place wears.
    let look: Int
    /// What lies between the stop before and this one.
    let crossing: String
    /// A state that once ruled here and is gone from the map.
    let past: String
    let facts: [String]

    var art: String { "run-land-" + id }
}

enum RunnerRoute {
    enum MapKind { case world, israel, usa }

    struct Journey: Identifiable {
        let id: String
        let title: String
        let blurb: String
        let map: MapKind
        let stops: [RunnerStop]
    }

    static let journeys: [Journey] = [
        Journey(id: "world", title: "סביב העולם", blurb: "16 ערים, מירושלים ועד סידני", map: .world, stops: world),
        Journey(id: "israel", title: "ארץ ישראל", blurb: "מאילת ועד קריית שמונה", map: .israel, stops: israel),
        Journey(id: "usa", title: "ארצות הברית", blurb: "13 ערים ב־12 מדינות", map: .usa, stops: america),
        Journey(id: "capitals", title: "הבירות", blurb: "39 ערי בירה בשרשרת אחת", map: .world, stops: capitals),
    ]

    /// The road being run now.
    static var current = journeys[0]
    static var stops: [RunnerStop] { current.stops }

    static let world: [RunnerStop] = [
        RunnerStop(id: "jerusalem", name: "ירושלים", country: "ישראל", code: "ISR", continent: "אסיה", lat: 31.78, lon: 35.22,
                   landmark: "חומות העיר העתיקה ומגדל דוד", look: 0, crossing: "חצית את האוקיינוס ההודי וחזרת הביתה", past: "ottoman",
                   facts: ["בירת ישראל, בהרי יהודה, כ־800 מטר מעל פני הים.",
                           "ים המלח, המקום הנמוך ביותר ביבשה, נמצא רק כ־25 ק״מ ממנה בקו אוויר."]),
        RunnerStop(id: "cairo", name: "קהיר", country: "מצרים", code: "EGY", continent: "אפריקה", lat: 30.04, lon: 31.24,
                   landmark: "הפירמידות של גיזה", look: 0, crossing: "חצית את מדבר סיני ואת תעלת סואץ", past: "egypt",
                   facts: ["בירת מצרים, על הנילוס, רגע לפני שהוא מתפצל לדלתא.",
                           "כמעט כל תושבי מצרים גרים ברצועה צרה לאורך הנילוס. כל השאר מדבר."]),
        RunnerStop(id: "istanbul", name: "איסטנבול", country: "טורקיה", code: "TUR", continent: "אירופה ואסיה", lat: 41.01, lon: 28.98,
                   landmark: "מגדל גלאטה", look: 1, crossing: "חצית את מזרח הים התיכון", past: "byzantine",
                   facts: ["העיר הגדולה בטורקיה, אבל הבירה היא אנקרה.",
                           "עיר על שתי יבשות: מצר הבוספורוס שבאמצעה מפריד בין אירופה לאסיה."]),
        RunnerStop(id: "rome", name: "רומא", country: "איטליה", code: "ITA", continent: "אירופה", lat: 41.9, lon: 12.5,
                   landmark: "הקולוסיאום", look: 1, crossing: "חצית את הים האגאי, את יוון ואת הים האדריאטי", past: "rome",
                   facts: ["בירת איטליה, על נהר הטיבר. איטליה היא חצי אי בצורת מגף.",
                           "הקולוסיאום הכיל כחמישים אלף צופים, כמו אצטדיון של ימינו."]),
        RunnerStop(id: "vienna", name: "וינה", country: "אוסטריה", code: "AUT", continent: "אירופה", lat: 48.21, lon: 16.37,
                   landmark: "ארמון שנברון", look: 1, crossing: "חצית את הרי האלפים", past: "austria",
                   facts: ["בירת אוסטריה, על נהר הדנובה.",
                           "הדנובה זורמת דרך עשר מדינות, יותר מכל נהר אחר בעולם."]),
        RunnerStop(id: "berlin", name: "ברלין", country: "גרמניה", code: "DEU", continent: "אירופה", lat: 52.52, lon: 13.4,
                   landmark: "שער ברנדנבורג", look: 2, crossing: "חצית את צ׳כיה, לאורך נהר האלבה", past: "ddr",
                   facts: ["בירת גרמניה, המדינה המאוכלסת ביותר באיחוד האירופי.",
                           "מ־1961 עד 1989 חצתה חומה את העיר לשניים."]),
        RunnerStop(id: "paris", name: "פריז", country: "צרפת", code: "FRA", continent: "אירופה", lat: 48.86, lon: 2.35,
                   landmark: "מגדל אייפל", look: 1, crossing: "חצית את נהר הריין", past: "carolingian",
                   facts: ["בירת צרפת, על נהר הסן.",
                           "מגדל אייפל נבנה ב־1889 לתערוכה עולמית, והיה אמור להתפרק אחרי עשרים שנה."]),
        RunnerStop(id: "london", name: "לונדון", country: "בריטניה", code: "GBR", continent: "אירופה", lat: 51.51, lon: -0.13,
                   landmark: "ביג בן", look: 2, crossing: "חצית את תעלת למאנש", past: "raj",
                   facts: ["בירת בריטניה, על נהר התמזה. בריטניה היא אי.",
                           "קו האורך אפס עובר בגריניץ׳ שבלונדון, וממנו מודדים את שעוני העולם."]),
        RunnerStop(id: "newyork", name: "ניו יורק", country: "ארצות הברית", code: "USA", continent: "אמריקה הצפונית", lat: 40.71, lon: -74.01,
                   landmark: "פסל החירות", look: 3, crossing: "חצית את האוקיינוס האטלנטי", past: "usa",
                   facts: ["העיר הגדולה בארצות הברית, אבל הבירה היא וושינגטון.",
                           "פסל החירות היה מתנה מצרפת, והגיע ב־1885 מפורק ל־350 חלקים."]),
        RunnerStop(id: "rio", name: "ריו דה ז׳ניירו", country: "ברזיל", code: "BRA", continent: "אמריקה הדרומית", lat: -22.91, lon: -43.17,
                   landmark: "הר הסוכר", look: 4, crossing: "חצית את קו המשווה אל חצי הכדור הדרומי", past: "brazil",
                   facts: ["בברזיל, המדינה הגדולה בדרום אמריקה. הבירה היא ברזיליה, לא ריו.",
                           "בברזיל מדברים פורטוגזית, ולא ספרדית כמו ברוב היבשת."]),
        RunnerStop(id: "capetown", name: "קייפטאון", country: "דרום אפריקה", code: "ZAF", continent: "אפריקה", lat: -33.92, lon: 18.42,
                   landmark: "הר השולחן", look: 4, crossing: "חצית את דרום האוקיינוס האטלנטי", past: "cape",
                   facts: ["כמעט בקצה הדרומי של אפריקה, לרגלי הר השולחן.",
                           "האוקיינוס האטלנטי וההודי נפגשים בכף אגולהס, כ־170 ק״מ דרום־מזרחה מכאן."]),
        RunnerStop(id: "dubai", name: "דובאי", country: "איחוד האמירויות", code: "ARE", continent: "אסיה", lat: 25.2, lon: 55.27,
                   landmark: "בורג׳ ח׳ליפה", look: 3, crossing: "עלית לאורך כל אפריקה וחצית את חצי האי ערב", past: "abbasid",
                   facts: ["באיחוד האמירויות, על חוף המפרץ הפרסי. הבירה היא אבו דאבי.",
                           "בורג׳ ח׳ליפה, 828 מטר, הוא הבניין הגבוה בעולם."]),
        RunnerStop(id: "moscow", name: "מוסקבה", country: "רוסיה", code: "RUS", continent: "אירופה", lat: 55.76, lon: 37.62,
                   landmark: "מגדל ספסקיה בחומת הקרמלין", look: 2, crossing: "חצית את איראן, את הים הכספי ואת הרי הקווקז", past: "ussr",
                   facts: ["בירת רוסיה, המדינה הגדולה בעולם בשטחה: אחד־עשר אזורי זמן.",
                           "רוסיה משתרעת על שתי יבשות. הרי אורל הם הגבול בין אירופה לאסיה."]),
        RunnerStop(id: "beijing", name: "בייג׳ינג", country: "סין", code: "CHN", continent: "אסיה", lat: 39.9, lon: 116.41,
                   landmark: "החומה הגדולה", look: 4, crossing: "חצית את סיביר ואת מונגוליה", past: "mongol",
                   facts: ["בירת סין, מדינה שגרים בה כ־1.4 מיליארד בני אדם.",
                           "החומה הגדולה נמשכת אלפי קילומטרים, אבל מהחלל אי אפשר לראות אותה בעין."]),
        RunnerStop(id: "tokyo", name: "טוקיו", country: "יפן", code: "JPN", continent: "אסיה", lat: 35.68, lon: 139.69,
                   landmark: "הר פוג׳י", look: 3, crossing: "חצית את חצי האי קוריאה ואת ים יפן", past: "japan",
                   facts: ["בירת יפן, מדינה של אלפי איים, והמטרופולין הגדול בעולם: כ־37 מיליון תושבים.",
                           "הר פוג׳י, 3,776 מטר, הוא הר געש."]),
        RunnerStop(id: "sydney", name: "סידני", country: "אוסטרליה", code: "AUS", continent: "אוקיאניה", lat: -33.87, lon: 151.21,
                   landmark: "בית האופרה", look: 4, crossing: "חצית את קו המשווה ואת מערב האוקיינוס השקט", past: "nsw",
                   facts: ["העיר הגדולה באוסטרליה, אבל הבירה היא קנברה.",
                           "אוסטרליה היא גם מדינה וגם יבשת, והקיץ שם חל בדצמבר."]),
    ]

    static func stop(_ index: Int) -> RunnerStop { stops[((index % stops.count) + stops.count) % stops.count] }

    /// Great-circle distance in kilometres.
    static func km(_ a: RunnerStop, _ b: RunnerStop) -> Double {
        let p1 = a.lat * .pi / 180, p2 = b.lat * .pi / 180
        let dp = p2 - p1, dl = (b.lon - a.lon) * .pi / 180
        let h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return 6371 * 2 * atan2(sqrt(h), sqrt(1 - h))
    }

    /// The compass direction to set out in, in words.
    static func heading(_ a: RunnerStop, _ b: RunnerStop) -> String {
        let p1 = a.lat * .pi / 180, p2 = b.lat * .pi / 180
        let dl = (b.lon - a.lon) * .pi / 180
        let y = sin(dl) * cos(p2)
        let x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl)
        let degrees = (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
        let names = ["צפונה", "צפון־מזרחה", "מזרחה", "דרום־מזרחה", "דרומה", "דרום־מערבה", "מערבה", "צפון־מערבה"]
        return names[Int((degrees + 22.5) / 45) % 8]
    }

    static func number(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value.rounded())) ?? String(Int(value))
    }
}

/// States and empires that are gone from the map, with the borders they
/// had in one given year (after the open "historical-basemaps" data set;
/// old borders are approximate by nature).
struct PastState: Identifiable {
    let id: String
    let name: String
    let year: String
    let text: String

    static let all: [PastState] = [
        PastState(id: "ottoman", name: "האימפריה העות׳מאנית", year: "שנת 1783", text: "שלטה בירושלים ארבע מאות שנה, מ־1517 עד 1917, ובשלוש יבשות בבת אחת."),
        PastState(id: "egypt", name: "מצרים של הפרעונים", year: "בערך 1500 לפני הספירה", text: "ממלכה אחת לאורך הנילוס, כאלף שנה אחרי שנבנו הפירמידות. בשיאה שלטה גם בכנען."),
        PastState(id: "byzantine", name: "האימפריה הביזנטית", year: "שנת 1000", text: "החצי המזרחי של רומא, ששרד עוד כאלף שנה אחרי נפילת המערב. בירתו קונסטנטינופול, היום איסטנבול."),
        PastState(id: "rome", name: "האימפריה הרומית", year: "שנת 100", text: "הים התיכון כולו היה אגם פנימי של מדינה אחת. הרומאים קראו לו 'הים שלנו'."),
        PastState(id: "austria", name: "אוסטריה־הונגריה", year: "שנת 1914", text: "אימפריה של תריסר עמים תחת קיסר אחד. אחרי מלחמת העולם הראשונה התפרקה לכמה מדינות."),
        PastState(id: "ddr", name: "גרמניה המזרחית", year: "שנת 1960", text: "גרמניה הייתה מחולקת לשתי מדינות מ־1949 עד 1990, וברלין עצמה נחצתה בחומה."),
        PastState(id: "carolingian", name: "האימפריה הקרולינגית", year: "שנת 800", text: "ממלכתו של קרל הגדול כיסתה את צרפת, גרמניה וצפון איטליה של היום. נכדיו חילקו אותה, ומהחלוקה צמחו צרפת וגרמניה."),
        PastState(id: "raj", name: "הראג׳ הבריטי", year: "שנת 1914", text: "הודו, פקיסטן, בנגלדש ובורמה של היום נשלטו כולן מלונדון. השלטון הבריטי בהודו הסתיים ב־1947."),
        PastState(id: "usa", name: "ארצות הברית הצעירה", year: "שנת 1783", text: "בסוף מלחמת העצמאות הגיעה המדינה רק עד נהר המיסיסיפי. כל המערב עוד לא היה שלה."),
        PastState(id: "brazil", name: "קיסרות ברזיל", year: "שנת 1880", text: "קיסרות עם קיסר משלה, מ־1822 עד 1889, בזמן ששכנותיה כבר היו רפובליקות."),
        PastState(id: "cape", name: "מושבת הכף", year: "שנת 1880", text: "מושבה הולנדית מ־1652, שעברה לידי בריטניה. ב־1910 נבלעה באיחוד דרום אפריקה."),
        PastState(id: "abbasid", name: "הח׳ליפות העבאסית", year: "שנת 800", text: "מצפון אפריקה ועד גבול הודו, ובירתה בגדאד, אז מהערים הגדולות בעולם."),
        PastState(id: "ussr", name: "ברית המועצות", year: "שנת 1960", text: "המדינה הגדולה בעולם, שישית מהיבשה. ב־1991 התפרקה לחמש־עשרה מדינות."),
        PastState(id: "mongol", name: "האימפריה המונגולית", year: "שנת 1279", text: "האימפריה היבשתית הרצופה הגדולה בהיסטוריה, מקוריאה ועד מזרח אירופה. באותה שנה כבר הייתה מחולקת לארבע ח׳אנויות, ובירת הגדולה שבהן הייתה בייג׳ינג."),
        PastState(id: "japan", name: "האימפריה היפנית", year: "שנת 1938", text: "יפן שלטה אז גם בקוריאה, בטייוואן ובמנצ׳וריה. ב־1945 חזרה לגבולות האיים שלה."),
        PastState(id: "nsw", name: "מושבת ניו סאות׳ ויילס", year: "שנת 1880", text: "עד 1901 לא הייתה מדינה בשם אוסטרליה, אלא שש מושבות בריטיות נפרדות. סידני הייתה בירת הוותיקה שבהן."),
        PastState(id: "persia", name: "האימפריה הפרסית", year: "שנת 500 לפני הספירה", text: "מהודו ועד כוש, כלשון מגילת אסתר. האימפריה הגדולה ביותר שהעולם ראה עד אז."),
        PastState(id: "poland", name: "פולין־ליטא", year: "שנת 1530", text: "מהמדינות הגדולות באירופה, ובה הקהילה היהודית הגדולה בעולם. בסוף המאה ה־18 חילקו אותה שכנותיה ביניהן, והיא נמחקה מהמפה ל־123 שנה."),
        PastState(id: "hre", name: "האימפריה הרומית הקדושה", year: "שנת 1530", text: "מאות נסיכויות וערים תחת קיסר אחד. וולטר אמר עליה שאיננה קדושה, איננה רומית ואיננה אימפריה."),
        PastState(id: "prussia", name: "פרוסיה", year: "שנת 1815", text: "הממלכה שאיחדה את גרמניה ב־1871. ב־1947 בוטלה רשמית, ושמה נמחק מהמפה."),
        PastState(id: "yugoslavia", name: "יוגוסלביה", year: "שנת 1960", text: "מדינה אחת בבלקן, שהתפרקה בשנות התשעים. היום יש במקומה שבע מדינות."),
        PastState(id: "il-united", name: "הממלכה המאוחדת", year: "ימי דוד ושלמה", text: "ממלכת דוד ושלמה, מדן ועד באר שבע ועד עציון גבר שעל ים סוף. הגבולות כאן מקורבים מאוד."),
        PastState(id: "il-north", name: "ממלכת ישראל", year: "אחרי פילוג הממלכה", text: "אחרי מות שלמה נחלקה הממלכה. עשרת השבטים הקימו ממלכה בצפון, שבירתה לבסוף שומרון, עד שאשור החריבה אותה והגלתה אותם."),
        PastState(id: "il-judah", name: "ממלכת יהודה", year: "אחרי פילוג הממלכה", text: "הממלכה הדרומית, ובירתה ירושלים. החזיקה מעמד עד חורבן הבית הראשון בידי בבל."),
        PastState(id: "il-hasmonean", name: "ממלכת החשמונאים", year: "ימי אלכסנדר ינאי", text: "בשיאה השתרעה הממלכה מהגולן ועד הנגב, ומחוף הים עד עבר הירדן. זו הייתה המדינה היהודית העצמאית האחרונה עד 1948."),
        PastState(id: "il-mandate", name: "המנדט הבריטי", year: "1922 עד 1948", text: "אחרי מלחמת העולם הראשונה שלטה בריטניה בארץ מטעם חבר הלאומים. גבולות המנדט ממערב לירדן הם, בקירוב, השטח שבין הים לירדן."),
        PastState(id: "il-1949", name: "קווי שביתת הנשק", year: "1949 עד 1967", text: "במרץ 1949 הגיעו חיילי צה״ל לאום רשרש, היא אילת, והניפו את דגל הדיו. בכך הסתיימה מלחמת העצמאות, והקווים שנקבעו בהסכמי שביתת הנשק החזיקו עד 1967."),
        PastState(id: "czechoslovakia", name: "צ׳כוסלובקיה", year: "שנת 1960", text: "ב־1993 נפרדה בהסכמה, בלי ירייה אחת, לצ׳כיה ולסלובקיה."),
    ]

    static let byId = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    struct Shape {
        let path: Path
        let west: Double, east: Double, south: Double, north: Double
    }

    private struct Raw: Decodable {
        let id: String
        let b: [Double]
        let r: [[Double]]
    }

    static let shapes: [String: Shape] = {
        guard let url = Bundle.main.url(forResource: "past", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([Raw].self, from: data) else { return [:] }
        var result: [String: Shape] = [:]
        for item in raw where item.b.count == 4 {
            result[item.id] = Shape(path: WorldMap.path(item.r), west: item.b[0], east: item.b[1], south: item.b[2], north: item.b[3])
        }
        return result
    }()
}

/// The outlines of the world's countries, read once from world.json.
final class WorldMap {
    struct Country {
        let code: String
        let name: String
        /// In degrees: x is longitude, y is latitude.
        let path: Path
    }

    static let shared = WorldMap()
    let countries: [Country]
    /// A close map of the Land of Israel and its neighbours, with its two lakes.
    static let israel: [Country] = load("israel")
    /// The states of the United States.
    static let states: [Country] = load("usa")

    private static func load(_ file: String) -> [Country] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([Raw].self, from: data) else { return [] }
        return raw.map { Country(code: $0.c, name: $0.n, path: path($0.r)) }
    }

    private struct Raw: Decodable {
        let c: String
        let n: String
        let r: [[Double]]
    }

    private init() {
        countries = WorldMap.load("world")
    }

    /// Rings of tenths of a degree, as the bundled files store them.
    static func path(_ rings: [[Double]]) -> Path {
        var path = Path()
        for ring in rings {
            var index = 0
            while index + 1 < ring.count {
                let point = CGPoint(x: ring[index] / 10, y: ring[index + 1] / 10)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                index += 2
            }
            path.closeSubpath()
        }
        return path
    }
}

/// A painted map: the whole world, or the stretch between two stops.
struct RouteMap: View {
    /// The stop the courier last reached.
    var at: Int
    /// How far along the leg to the next stop he is, 0 to 1.
    var progress = 0.0
    var visited: Set<String> = []
    var wholeWorld = false
    /// A vanished state to lay over today's borders; the map then frames it.
    var past: String?
    var pinned = true

    var body: some View {
        Canvas { context, size in
            let from = RunnerRoute.stop(at), to = RunnerRoute.stop(at + 1)
            let kind = RunnerRoute.current.map
            // A leg over the date line is drawn the short way round.
            let wrap = to.lon - from.lon > 180 ? -360.0 : (from.lon - to.lon > 180 ? 360.0 : 0)
            let toLon = to.lon + wrap
            // The window of the world to show, in degrees.
            var west = -170.0, east = 180.0, south = -58.0, north = 78.0
            let old = past.flatMap { PastState.shapes[$0] }
            if let old {
                let pad = max(kind == .israel ? 0.4 : 4, max(old.east - old.west, old.north - old.south) * 0.14)
                west = old.west - pad
                east = old.east + pad
                south = max(-80, old.south - pad)
                north = min(84, old.north + pad)
            } else if !wholeWorld {
                let least = kind == .israel ? 0.35 : (kind == .usa ? 4.0 : 9.0)
                let pad = max(least, max(abs(from.lon - toLon), abs(from.lat - to.lat)) * 0.3)
                west = min(from.lon, toLon) - pad
                east = max(from.lon, toLon) + pad
                south = min(from.lat, to.lat) - pad
                north = max(from.lat, to.lat) + pad
            } else if kind != .world {
                let lons = RunnerRoute.stops.map(\.lon), lats = RunnerRoute.stops.map(\.lat)
                let pad = kind == .israel ? 0.5 : 5.0
                west = (lons.min() ?? 0) - pad
                east = (lons.max() ?? 0) + pad
                south = (lats.min() ?? 0) - pad
                north = (lats.max() ?? 0) + pad
            }
            let flat = wholeWorld && old == nil && kind == .world
            let squeeze = flat ? 1 : cos((south + north) / 2 * .pi / 180)
            let wide = size.width / ((east - west) * squeeze), tall = size.height / (north - south)
            // A whole country is shown whole; a stretch of road fills its frame.
            let fit = wholeWorld && old == nil && kind != .world ? min(wide, tall) : max(wide, tall)
            let midLon = (west + east) / 2, midLat = (south + north) / 2
            func place(_ lon: Double, _ lat: Double) -> CGPoint {
                CGPoint(x: size.width / 2 + (lon - midLon) * squeeze * fit, y: size.height / 2 - (lat - midLat) * fit)
            }
            let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
                .scaledBy(x: squeeze * fit, y: -fit)
                .translatedBy(x: -midLon, y: -midLat)
            let ink = Color(hex: 0x17130E)
            let sea = Gradient(colors: [Color(hex: 0x2A62C9), Color(hex: 0x1C3F8F)])

            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(sea, startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            let close = kind == .israel ? WorldMap.israel : []
            let closeCodes = Set(close.map(\.code))
            let turns = wrap == 0 || wholeWorld || old != nil ? [0.0] : [0.0, -wrap]
            for turn in turns {
                let moved = turn == 0 ? transform : transform.translatedBy(x: turn, y: 0)
                for country in WorldMap.shared.countries where !closeCodes.contains(country.code) {
                    let path = country.path.applying(moved)
                    let goal = old == nil && kind == .world && country.code == to.code
                    let home = old == nil && kind == .world && country.code == from.code
                    context.fill(path, with: .color(goal ? Gallery.ochre : (home ? Color(hex: 0xE9DCC0) : Color(hex: 0xF3EEE4))))
                    context.stroke(path, with: .color(ink.opacity(flat ? 0.22 : 0.4)), lineWidth: flat ? 0.4 : 0.8)
                }
            }
            for country in close where country.code != "~water" {
                let path = country.path.applying(transform)
                let ours = country.code == "ISR" || country.code == "PSX"
                context.fill(path, with: .color(ours ? Color(hex: 0xF3EEE4) : Color(hex: 0xDDD3BD)))
                // The two outlines of the land do not quite meet; a stroke of its own colour closes the seam.
                context.stroke(path, with: .color(ours ? Color(hex: 0xF3EEE4) : ink.opacity(0.4)), lineWidth: ours ? 1.6 : 0.8)
            }
            for water in close where water.code == "~water" {
                context.fill(water.path.applying(transform), with: .color(Color(hex: 0x2A62C9)))
            }
            if kind == .usa {
                for state in WorldMap.states {
                    let path = state.path.applying(transform)
                    let goal = old == nil && state.code == to.code
                    let home = old == nil && state.code == from.code
                    context.fill(path, with: .color(goal ? Gallery.ochre : (home ? Color(hex: 0xE9DCC0) : Color(hex: 0xF3EEE4))))
                    context.stroke(path, with: .color(ink.opacity(0.35)), lineWidth: 0.6)
                }
            }

            if let old {
                // Yesterday's borders over today's, and one pin for the city.
                let shape = old.path.applying(transform)
                context.fill(shape, with: .color(Gallery.red.opacity(0.42)))
                context.stroke(shape, with: .color(Gallery.red), style: StrokeStyle(lineWidth: 2.2, lineJoin: .round))
                guard pinned else { return }
                let point = place(from.lon, from.lat)
                let dot = CGRect(x: point.x - 5.5, y: point.y - 5.5, width: 11, height: 11)
                context.fill(Path(ellipseIn: dot), with: .color(Color(hex: 0x17130E)))
                context.stroke(Path(ellipseIn: dot), with: .color(.white), lineWidth: 2)
                let resolved = context.resolve(Text(from.name).font(.system(size: 14, weight: .black)).foregroundColor(.white))
                let box = resolved.measure(in: size)
                let centre = CGPoint(x: min(size.width - box.width / 2 - 8, max(box.width / 2 + 8, point.x)), y: point.y - 20)
                let plate = CGRect(x: centre.x - box.width / 2 - 7, y: centre.y - box.height / 2 - 3, width: box.width + 14, height: box.height + 6)
                context.fill(Path(roundedRect: plate, cornerRadius: plate.height / 2), with: .color(Color(hex: 0x17130E).opacity(0.85)))
                context.draw(resolved, at: centre)
                return
            }

            // The road: walked legs solid, the rest dotted.
            let count = RunnerRoute.stops.count
            for index in 0..<count {
                let a = RunnerRoute.stop(index), b = RunnerRoute.stop(index + 1)
                // A leg over the date line would cross the whole sheet the wrong way; it stays unmarked.
                guard !wholeWorld || abs(a.lon - b.lon) < 180 else { continue }
                guard wholeWorld || index == ((at % count) + count) % count else { continue }
                var line = Path()
                line.move(to: place(a.lon, a.lat))
                line.addLine(to: place(wholeWorld ? b.lon : toLon, b.lat))
                let walked = visited.contains(a.id) && visited.contains(b.id) && index != ((at % count) + count) % count
                context.stroke(line, with: .color(walked ? Gallery.red : Color(hex: 0x17130E).opacity(0.75)),
                               style: StrokeStyle(lineWidth: wholeWorld ? 1.6 : 2.6, lineCap: .round, dash: walked ? [] : [2, 6]))
            }
            let a = place(from.lon, from.lat), b = place(toLon, to.lat)
            if progress > 0 {
                var done = Path()
                done.move(to: a)
                done.addLine(to: CGPoint(x: a.x + (b.x - a.x) * progress, y: a.y + (b.y - a.y) * progress))
                context.stroke(done, with: .color(Gallery.red), style: StrokeStyle(lineWidth: wholeWorld ? 2 : 3.4, lineCap: .round))
            }

            for stop in RunnerRoute.stops {
                let point = place(stop.id == to.id && !wholeWorld ? toLon : stop.lon, stop.lat)
                let key = stop.id == from.id || stop.id == to.id
                guard wholeWorld || key else { continue }
                let radius = wholeWorld ? (key ? 4.5 : 3.0) : 6.5
                let dot = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                let seen = visited.contains(stop.id)
                context.fill(Path(ellipseIn: dot), with: .color(stop.id == to.id ? Gallery.red : (seen ? Color(hex: 0x17130E) : .white)))
                context.stroke(Path(ellipseIn: dot), with: .color(.white), lineWidth: wholeWorld ? 1 : 2)
                if key || !wholeWorld {
                    let label = Text(stop.name).font(.system(size: wholeWorld ? 11 : 15, weight: .black)).foregroundColor(.white)
                    let resolved = context.resolve(label)
                    let box = resolved.measure(in: size)
                    let above = stop.lat >= (stop.id == from.id ? to.lat : from.lat)
                    var centre = CGPoint(x: point.x, y: point.y + (above ? -1 : 1) * (radius + box.height / 2 + 5))
                    centre.x = min(size.width - box.width / 2 - 8, max(box.width / 2 + 8, centre.x))
                    centre.y = min(size.height - box.height / 2 - 6, max(box.height / 2 + 6, centre.y))
                    let plate = CGRect(x: centre.x - box.width / 2 - 7, y: centre.y - box.height / 2 - 3, width: box.width + 14, height: box.height + 6)
                    context.fill(Path(roundedRect: plate, cornerRadius: plate.height / 2), with: .color(Color(hex: 0x17130E).opacity(0.85)))
                    context.draw(resolved, at: centre)
                }
            }
        }
    }
}

/// The courier's atlas: the whole road, and what he has learned on it.
struct RouteAtlas: View {
    var at: Int
    var visited: Set<String>
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("האטלס: " + RunnerRoute.current.title).font(Gallery.serif(30))
                        Text("\(visited.count) מתוך \(RunnerRoute.stops.count) ערים").font(.footnote.weight(.semibold)).opacity(0.7)
                    }
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").padding(8) }.buttonStyle(.glass)
                }
                RouteMap(at: at, visited: visited, wholeWorld: true)
                    .frame(height: RunnerRoute.current.map == .israel ? 360 : 210)
                    .clipShape(.rect(cornerRadius: 22))
                    .environment(\.layoutDirection, .leftToRight)
                ForEach(Array(RunnerRoute.stops.enumerated()), id: \.element.id) { index, stop in
                    let seen = visited.contains(stop.id)
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            if seen, Juice.has(stop.art) { Image(stop.art).resizable().scaledToFit() }
                            else { Image(systemName: seen ? "checkmark.seal.fill" : "questionmark").font(.title2.bold()).opacity(0.6) }
                        }
                        .frame(width: 64, height: 64)
                        .background(.white.opacity(0.1), in: .rect(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(index + 1). \(stop.name)").font(.headline)
                            Text("\(stop.country) · \(stop.continent)").font(.caption.weight(.heavy)).foregroundStyle(Gallery.ochre)
                            if seen {
                                if !stop.landmark.isEmpty { Text(stop.landmark).font(.footnote.weight(.semibold)).opacity(0.8) }
                                ForEach(stop.facts, id: \.self) { fact in
                                    Text(fact).font(.callout).lineSpacing(2).opacity(0.9)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            } else {
                                Text("עוד לא הגעת לכאן.").font(.callout).opacity(0.5)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.08), in: .rect(cornerRadius: 20))
                    if seen, let old = PastState.byId[stop.past] {
                        PastCard(state: old, at: index)
                    }
                }
                Text("עוד מדינות שנעלמו מהמפה").font(Gallery.serif(24)).padding(.top, 8)
                ForEach(PastState.all.filter { old in !RunnerRoute.journeys.contains { $0.stops.contains { $0.past == old.id } } }) { old in
                    PastCard(state: old, at: nil)
                }
                Text("הגבולות הישנים מקורבים, לפי מאגר המפות הפתוח historical-basemaps.")
                    .font(.caption2).opacity(0.5)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
    }
}

/// One vanished state: its borders laid over today's map, and what it was.
struct PastCard: View {
    var state: PastState
    /// The stop it belongs to, pinned on the map, if any.
    var at: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RouteMap(at: at ?? 0, past: state.id, pinned: at != nil)
                .frame(height: 170)
                .clipShape(.rect(cornerRadius: 16))
                .environment(\.layoutDirection, .leftToRight)
            HStack(alignment: .firstTextBaseline) {
                Label("אז", systemImage: "clock.arrow.circlepath").font(.caption.weight(.heavy)).foregroundStyle(Gallery.red)
                Text(state.name).font(.headline)
                Spacer()
                Text(state.year).font(.caption.weight(.heavy)).opacity(0.7)
            }
            Text(state.text).font(.callout).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Juice.ink)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Juice.paper, in: .rect(cornerRadius: 20))
    }
}
