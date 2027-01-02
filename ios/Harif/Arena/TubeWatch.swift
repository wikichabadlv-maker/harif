import SwiftUI
import WebKit

/// A real debate, in YouTube's own player inside the app.
struct TubeVideo: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var note: String

    /// Found by search on 2027-01-01; only their names were checked, not yet what is said in them.
    static let found: [TubeVideo] = [
        TubeVideo(id: "06-iq-0yJNM", title: "What Creates Consciousness?", note: "השיח ששלחת, World Science Festival"),
        TubeVideo(id: "NqJAZaxKCzg", title: "Is AI Conscious? Two Theories, One Live Debate", note: "AI ותודעה"),
        TubeVideo(id: "ZYA8lqbXkqk", title: "Blaise Agüera y Arcas: Can AI Become Conscious?", note: "AI ותודעה"),
        TubeVideo(id: "Crc1gH64yyc", title: "Nick Matau vs Ben Burgis", note: "ישראל ועזה"),
        TubeVideo(id: "PPXlq_tB2ss", title: "Ana Kasparian vs Nick Matau", note: "ישראל"),
        TubeVideo(id: "HBQf_vG4vjg", title: "Nick Matau Takes On 10 Debaters", note: "ישראל ועזה"),
    ]

    /// The eleven letters that name a film, out of any address of it.
    static func key(in address: String) -> String? {
        let text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        for pattern in ["youtu\\.be/([A-Za-z0-9_-]{11})", "[?&]v=([A-Za-z0-9_-]{11})", "/(?:shorts|live|embed)/([A-Za-z0-9_-]{11})"] {
            guard let found = text.range(of: pattern, options: .regularExpression) else { continue }
            return String(text[found].suffix(11))
        }
        return nil
    }
}

/// Speaks with the player on the page: play, stop, where are we, how fast.
@MainActor
final class Tube: NSObject, ObservableObject, WKScriptMessageHandler {
    @Published var time = 0.0
    @Published var length = 0.0
    @Published var playing = false
    @Published var ready = false
    @Published var problem: String?

    let page: WKWebView
    private var stop: Double?

    override init() {
        let setup = WKWebViewConfiguration()
        setup.allowsInlineMediaPlayback = true
        setup.mediaTypesRequiringUserActionForPlayback = []
        page = WKWebView(frame: .zero, configuration: setup)
        super.init()
        page.isOpaque = false
        page.backgroundColor = .black
        page.scrollView.isScrollEnabled = false
        setup.userContentController.add(Relay(self), name: "tube")
    }

    /// The page would otherwise hold on to this object for ever.
    private final class Relay: NSObject, WKScriptMessageHandler {
        weak var target: Tube?
        init(_ target: Tube) { self.target = target }
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            target?.userContentController(controller, didReceive: message)
        }
    }

    func open(_ id: String, at start: Double = 0, captions: Bool = false, play: Bool = false) {
        guard id.range(of: "^[A-Za-z0-9_-]{11}$", options: .regularExpression) != nil else { return }
        ready = false
        problem = nil
        stop = nil
        let html = """
        <!DOCTYPE html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>html,body{margin:0;height:100%;background:#000}#p{width:100%;height:100%}</style></head><body><div id="p"></div>
        <script src="https://www.youtube.com/iframe_api"></script><script>
        var p;function tell(o){webkit.messageHandlers.tube.postMessage(o)}
        function onYouTubeIframeAPIReady(){p=new YT.Player('p',{videoId:'\(id)',playerVars:{playsinline:1,rel:0,start:\(Int(start)),
        cc_load_policy:\(captions ? 1 : 0),cc_lang_pref:'en',hl:'en',origin:'https://app.harif.ios'},
        events:{onReady:function(){tell({k:'ready',d:p.getDuration()});\(play ? "p.playVideo();" : "")},
        onStateChange:function(e){tell({k:'state',s:e.data})},onError:function(e){tell({k:'error',e:e.data})}}});
        setInterval(function(){if(p&&p.getCurrentTime)tell({k:'time',t:p.getCurrentTime(),d:p.getDuration()})},200)}
        </script></body></html>
        """
        page.loadHTMLString(html, baseURL: URL(string: "https://app.harif.ios"))
    }

    func play() { run("p.playVideo()") }
    func pause() { run("p.pauseVideo()") }
    func play(from: Double, to: Double, rate: Double) {
        stop = to
        run("p.setPlaybackRate(\(rate));p.seekTo(\(max(0, from)),true);p.playVideo()")
    }
    func free() { stop = nil; run("p.setPlaybackRate(1)") }

    private func run(_ script: String) { page.evaluateJavaScript("if(window.p&&p.playVideo){\(script)}") }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let box = message.body as? [String: Any], let kind = box["k"] as? String else { return }
        switch kind {
        case "ready": ready = true; length = box["d"] as? Double ?? 0
        case "time":
            time = box["t"] as? Double ?? time
            length = box["d"] as? Double ?? length
            if let stop, time >= stop { self.stop = nil; pause() }
        case "state": playing = (box["s"] as? Int) == 1
        case "error":
            let code = box["e"] as? Int ?? 0
            problem = [101, 150].contains(code) ? "בעל הסרטון לא מרשה לנגן אותו מחוץ ליוטיוב." : (code == 100 ? "הסרטון לא נמצא." : "יוטיוב לא הצליח לנגן את הסרטון כאן (\(code)).")
        default: break
        }
    }
}

private struct TubePage: UIViewRepresentable {
    var tube: Tube
    func makeUIView(context: Context) -> WKWebView { tube.page }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

/// Three minutes of a real debate at a time. A touch marks the moment he got
/// lost; afterwards each such moment comes back, slower and then with captions.
struct TubeWatch: View {
    var video: TubeVideo

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @StateObject private var tube = Tube()
    @AppStorage private var place: Double
    @State private var lost: [Double] = []
    @State private var start: Double?
    @State private var rescuing = false
    @State private var index = 0
    @State private var captions = false
    @State private var found = 0

    private let length = 180.0

    init(video: TubeVideo) {
        self.video = video
        _place = AppStorage(wrappedValue: 0, "tube.place.\(video.id)")
    }

    private var gone: Double { max(0, tube.time - (start ?? tube.time)) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 26, height: 26) }.buttonStyle(.glass)
                    .accessibilityLabel("סגירה")
                Text(video.title).font(.headline).lineLimit(2)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            TubePage(tube: tube).aspectRatio(16 / 9, contentMode: .fit).frame(maxWidth: .infinity).background(.black)
            if let problem = tube.problem {
                VStack(spacing: 14) {
                    Text(problem).multilineTextAlignment(.center)
                    Button("לפתוח ביוטיוב") { if let url = URL(string: "https://www.youtube.com/watch?v=\(video.id)") { openURL(url) } }.buttonStyle(.glass)
                }
                .padding(30)
                Spacer()
            } else if rescuing { rescue } else { watching }
        }
        .background(Gallery.paper.ignoresSafeArea())
        .foregroundStyle(Gallery.ink)
        .onAppear { tube.open(video.id, at: place) }
        .onDisappear { tube.pause() }
        .onChange(of: tube.playing) { if tube.playing, start == nil { start = tube.time } }
        .onChange(of: tube.time) {
            guard !rescuing, start != nil, tube.playing else { return }
            place = tube.time
            if gone >= length { finish() }
        }
    }

    private var watching: some View {
        VStack(spacing: 16) {
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(Gallery.quiet.opacity(0.25)).frame(height: 10)
                    Capsule().fill(Gallery.green).frame(width: box.size.width * min(1, gone / length), height: 10)
                    ForEach(lost, id: \.self) { moment in
                        Circle().fill(Gallery.red).frame(width: 16, height: 16)
                            .offset(x: box.size.width * min(1, max(0, moment - (start ?? 0)) / length) - 8)
                    }
                }
            }
            .frame(height: 16).environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, 20).padding(.top, 20)
            Text(start == nil ? "הפעל את הסרטון. צופים בשלוש דקות, ומקישים בכל פעם שאתה מאבד אותם." : "\(lost.count) רגעים סומנו")
                .font(.body).multilineTextAlignment(.center).padding(.horizontal, 24)
            Spacer(minLength: 0)
            Button {
                Juice.tap(.heavy)
                withAnimation(Gallery.snap) { lost.append(tube.time) }
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "hand.raised.fill").font(.system(size: 44, weight: .bold))
                    Text("כאן איבדתי").font(.title3.weight(.heavy))
                }
                .foregroundStyle(.white).frame(width: 190, height: 190).background(start == nil ? Gallery.quiet : Gallery.red, in: .circle)
            }
            .buttonStyle(Press()).disabled(start == nil)
            Spacer(minLength: 0)
            CourseButton(title: lost.isEmpty ? "לסיים את הקטע" : "לחזור למקומות שאבדו", enabled: start != nil) { finish() }
        }
    }

    private var rescue: some View {
        VStack(spacing: 16) {
            if lost.indices.contains(index) {
                Text("רגע \(index + 1) מתוך \(lost.count)").font(Gallery.serif(26)).padding(.top, 18)
                Text(captions ? "עכשיו עם הכתוביות של יוטיוב. מצא את המילה שהפילה אותך." : "עשר השניות שלפני הסימון. קודם באוזן, לאט, ורק אז עם כתוביות.")
                    .multilineTextAlignment(.center).padding(.horizontal, 24)
                HStack(spacing: 10) {
                    button("שוב", "arrow.counterclockwise") { again(1) }
                    button("לאט", "tortoise.fill") { again(0.75) }
                    button("כתוביות", "captions.bubble.fill") {
                        captions.toggle()
                        tube.open(video.id, at: max(0, lost[index] - 10), captions: captions, play: true)
                    }
                }
                .padding(.horizontal, 16)
                Spacer()
                CourseButton(title: "תפסתי") { found += 1; forward() }
                Button("עדיין לא, הלאה") { forward() }.font(.footnote).foregroundStyle(Gallery.quiet).padding(.bottom, 14)
            } else {
                Spacer()
                Text(lost.isEmpty ? "שלוש דקות, ולא איבדת אותם אף פעם" : "הצלת \(found) מתוך \(lost.count) רגעים").font(Gallery.display(44)).multilineTextAlignment(.center).padding(20)
                Spacer()
                CourseButton(title: "שלוש הדקות הבאות") {
                    lost = []; index = 0; found = 0; start = nil; captions = false
                    withAnimation(Gallery.land) { rescuing = false }
                    tube.open(video.id, at: place)
                }
            }
        }
    }

    private func button(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) { Image(systemName: symbol).font(.title2); Text(title).font(.subheadline.weight(.bold)) }
                .frame(maxWidth: .infinity).padding(.vertical, 16).background(Gallery.raised, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(Press())
    }

    private func finish() {
        tube.pause()
        place = tube.time
        withAnimation(Gallery.land) { rescuing = true }
        if !lost.isEmpty { again(1) }
    }

    private func again(_ rate: Double) {
        guard lost.indices.contains(index) else { return }
        tube.play(from: lost[index] - 10, to: lost[index] + 1.5, rate: rate)
    }

    private func forward() {
        withAnimation(Gallery.land) { index += 1 }
        if captions { captions = false; if lost.indices.contains(index) { tube.open(video.id, at: max(0, lost[index] - 10), play: true) } } else { again(1) }
    }
}
