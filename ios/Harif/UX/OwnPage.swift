import SwiftUI
import UniformTypeIdentifiers
import WebKit

/// A study page about his own research. Like the book, it is never part of
/// the app: he brings it once as a file, and it stays on his phone.
@MainActor
final class OwnPage: ObservableObject {
    static let shared = OwnPage()
    static let ending = "safrapage"

    enum Trouble: LocalizedError {
        case strange, unreadable
        var errorDescription: String? {
            switch self {
            case .strange: "זה לא עמוד המחקר. שם הקובץ מסתיים ב־safrapage"
            case .unreadable: "הקובץ לא נפתח. נסה לשמור אותו קודם באפליקציית הקבצים ולבחור אותו משם."
            }
        }
    }

    @Published private(set) var stands: Bool
    let home = URL.applicationSupportDirectory.appending(path: "own-page")
    var file: URL { home.appending(path: "index.html") }

    private init() {
        stands = FileManager.default.fileExists(atPath: URL.applicationSupportDirectory.appending(path: "own-page/index.html").path(percentEncoded: false))
        if Self.staged { bringSample() }
    }

    /// Photograph hook: a harmless page takes the same way in as his own, and
    /// reports from inside whether a film, storage and script work there.
    static var staged: Bool { Stagehand.screen == "ux" && UserDefaults.standard.bool(forKey: "own") }

    private func bringSample() {
        // Two seconds of plain yellow, in the encoding his own film has.
        let film = "AAAAIGZ0eXBpc29tAAACAGlzb21pc28yYXZjMW1wNDEAAAOzbW9vdgAAAGxtdmhkAAAAAAAAAAAAAAAAAAAD6AAAB9AAAQAAAQAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAt10cmFrAAAAXHRraGQAAAADAAAAAAAAAAAAAAABAAAAAAAAB9AAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAKAAAABaAAAAAAAkZWR0cwAAABxlbHN0AAAAAAAAAAEAAAfQAAAQAAABAAAAAAJVbWRpYQAAACBtZGhkAAAAAAAAAAAAAAAAAAAoAAAAUABVxAAAAAAALWhkbHIAAAAAAAAAAHZpZGUAAAAAAAAAAAAAAABWaWRlb0hhbmRsZXIAAAACAG1pbmYAAAAUdm1oZAAAAAEAAAAAAAAAAAAAACRkaW5mAAAAHGRyZWYAAAAAAAAAAQAAAAx1cmwgAAAAAQAAAcBzdGJsAAAAwHN0c2QAAAAAAAAAAQAAALBhdmMxAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAKAAWgBIAAAASAAAAAAAAAABFUxhdmM2MC4zMS4xMDIgbGlieDI2NAAAAAAAAAAAAAAAGP//AAAANmF2Y0MBZAAK/+EAGWdkAAqs2UKN+TARAAADAAEAAAMACg8SJZYBAAZo6+Dksiz9+PgAAAAAEHBhc3AAAAABAAAAAQAAABRidHJ0AAAAAAAADYgAAA2IAAAAGHN0dHMAAAAAAAAAAQAAAAoAAAgAAAAAFHN0c3MAAAAAAAAAAQAAAAEAAABgY3R0cwAAAAAAAAAKAAAAAQAAEAAAAAABAAAoAAAAAAEAABAAAAAAAQAAAAAAAAABAAAIAAAAAAEAACgAAAAAAQAAEAAAAAABAAAAAAAAAAEAAAgAAAAAAQAAEAAAAAAcc3RzYwAAAAAAAAABAAAAAQAAAAoAAAABAAAAPHN0c3oAAAAAAAAAAAAAAAoAAALkAAAADgAAAAwAAAAMAAAADAAAABMAAAAOAAAADAAAAAwAAAATAAAAFHN0Y28AAAAAAAAAAQAAA+MAAABidWR0YQAAAFptZXRhAAAAAAAAACFoZGxyAAAAAAAAAABtZGlyYXBwbAAAAAAAAAAAAAAAAC1pbHN0AAAAJal0b28AAAAdZGF0YQAAAAEAAAAATGF2ZjYwLjE2LjEwMQAAAAhmcmVlAAADam1kYXQAAAKtBgX//6ncRem95tlIt5Ys2CDZI+7veDI2NCAtIGNvcmUgMTY0IHIzMTA4IDMxZTE5ZjkgLSBILjI2NC9NUEVHLTQgQVZDIGNvZGVjIC0gQ29weWxlZnQgMjAwMy0yMDIzIC0gaHR0cDovL3d3dy52aWRlb2xhbi5vcmcveDI2NC5odG1sIC0gb3B0aW9uczogY2FiYWM9MSByZWY9MyBkZWJsb2NrPTE6MDowIGFuYWx5c2U9MHgzOjB4MTEzIG1lPWhleCBzdWJtZT03IHBzeT0xIHBzeV9yZD0xLjAwOjAuMDAgbWl4ZWRfcmVmPTEgbWVfcmFuZ2U9MTYgY2hyb21hX21lPTEgdHJlbGxpcz0xIDh4OGRjdD0xIGNxbT0wIGRlYWR6b25lPTIxLDExIGZhc3RfcHNraXA9MSBjaHJvbWFfcXBfb2Zmc2V0PS0yIHRocmVhZHM9MyBsb29rYWhlYWRfdGhyZWFkcz0xIHNsaWNlZF90aHJlYWRzPTAgbnI9MCBkZWNpbWF0ZT0xIGludGVybGFjZWQ9MCBibHVyYXlfY29tcGF0PTAgY29uc3RyYWluZWRfaW50cmE9MCBiZnJhbWVzPTMgYl9weXJhbWlkPTIgYl9hZGFwdD0xIGJfYmlhcz0wIGRpcmVjdD0xIHdlaWdodGI9MSBvcGVuX2dvcD0wIHdlaWdodHA9MiBrZXlpbnQ9MjUwIGtleWludF9taW49NSBzY2VuZWN1dD00MCBpbnRyYV9yZWZyZXNoPTAgcmNfbG9va2FoZWFkPTQwIHJjPWNyZiBtYnRyZWU9MSBjcmY9NDAuMCBxY29tcD0wLjYwIHFwbWluPTAgcXBtYXg9NjkgcXBzdGVwPTQgaXBfcmF0aW89MS40MCBhcT0xOjEuMDAAgAAAAC9liIQAE//+bQvMsUKqS9eSk9s5K6JSiYRnIg+81Tu+LqeZF6bEPyOQC1gA9Qk1aQAAAApBmiRsQS8AAJuAAAAACEGeQniCHw2JAAAACAGeYXRD/w6oAAAACAGeY2pD/w6pAAAAD0GaaEmoQWiZTAgh/wAEvQAAAApBnoZFESwQ/w2JAAAACAGepXRD/w6pAAAACAGep2pD/w6oAAAAD0GaqUmoQWyZTAh//wAI2A=="
        let html = """
        <!DOCTYPE html><html lang="he" dir="rtl"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
        <style>body{margin:0;padding:24px;background:#13203a;color:#f8f4ea;font:22px/1.6 Arial}video{width:100%}</style>
        <h1>עמוד הדגמה</h1><video controls playsinline muted></video><p id="o"></p><script>
        const o=document.getElementById('o'),v=document.querySelector('video'),say=t=>o.innerHTML+=t+'<br>';
        try{localStorage.setItem('a','1');say('זיכרון: '+localStorage.getItem('a'))}catch(e){say('זיכרון נכשל '+e)}
        const b=atob('\(film)'),u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);
        v.onloadeddata=()=>say('סרטון: '+v.duration.toFixed(1)+' שניות');v.onerror=()=>{say('סרטון נכשל '+v.error.code);if(v.src[0]=='b')v.src='data:video/mp4;base64,\(film)'};
        v.src=URL.createObjectURL(new Blob([u],{type:'video/mp4'}));say('העתקה מאובטחת: '+isSecureContext);</script></html>
        """
        let file = URL.temporaryDirectory.appending(path: "sample.\(Self.ending)")
        try? Data(html.utf8).write(to: file)
        try? bring(file)
    }

    /// A file that was handed over by another app. Gives back what to say.
    func arrive(_ url: URL) -> String {
        do {
            try bring(url)
            return "עמוד המחקר שלך נמצא עכשיו באפליקציה, ונשאר רק בטלפון שלך. הוא מחכה בקורס UX, בפרק 11."
        } catch { return error.localizedDescription }
    }

    func bring(_ url: URL) throws {
        let open = url.startAccessingSecurityScopedResource()
        defer { if open { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw Trouble.unreadable }
        guard String(decoding: data.prefix(400), as: UTF8.self).lowercased().contains("<!doctype html") else { throw Trouble.strange }
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
        stands = true
    }
}

/// The way in to that page, or the place to bring it from.
struct OwnPageCard: View {
    @ObservedObject private var page = OwnPage.shared
    @State private var choosing = false
    @State private var reading = false
    @State private var trouble: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("המחקר שלי", systemImage: "doc.text.magnifyingglass").font(.headline)
            Text(page.stands ? "הסרטון, התוצאות שלך, השקפים והשאלות הקשות. נשמר רק בטלפון." : "כאן נכנס העמוד על המחקר שלך. טוענים אותו פעם אחת, והוא נשאר רק בטלפון.")
                .font(.callout).foregroundStyle(Gallery.quiet).fixedSize(horizontal: false, vertical: true)
            Button { if page.stands { reading = true } else { choosing = true } } label: {
                Label(page.stands ? "לפתוח" : "לבחור את הקובץ", systemImage: page.stands ? "play.rectangle.fill" : "square.and.arrow.down")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .prominent(Gallery.color(of: .ux), text: .white)
            if page.stands {
                Button("לטעון גרסה חדשה") { choosing = true }.font(.footnote.weight(.semibold)).foregroundStyle(Gallery.quiet).frame(minHeight: 44)
            }
            if let trouble { Text(trouble).font(.footnote.weight(.semibold)).foregroundStyle(Gallery.red).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Gallery.raised, in: .rect(cornerRadius: 28))
        .fileImporter(isPresented: $choosing, allowedContentTypes: [UTType("app.harif.page") ?? .data, .html, .data]) { result in
            do {
                try page.bring(try result.get())
                Sound.play(.build)
                Juice.success()
                trouble = nil
            } catch { trouble = error.localizedDescription }
        }
        .onAppear { if OwnPage.staged, Stagehand.demo { reading = true } }
        .fullScreenCover(isPresented: $reading) {
            VStack(spacing: 0) {
                HStack {
                    Text("המחקר שלי").font(.headline)
                    Spacer()
                    Button { reading = false } label: { Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44) }
                        .accessibilityLabel("סגירה")
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                OwnPageView(file: page.file, home: page.home).ignoresSafeArea(edges: .bottom)
            }
            .background(Color(hex: 0x0D172B))
        }
    }
}

private struct OwnPageView: UIViewRepresentable {
    var file: URL
    var home: URL

    func makeCoordinator() -> Guard { Guard() }

    func makeUIView(context: Context) -> WKWebView {
        let setup = WKWebViewConfiguration()
        setup.allowsInlineMediaPlayback = true
        setup.preferences.isElementFullscreenEnabled = true
        let web = WKWebView(frame: .zero, configuration: setup)
        web.isOpaque = false
        web.backgroundColor = UIColor(Color(hex: 0x13203A))
        web.navigationDelegate = context.coordinator
        web.loadFileURL(file, allowingReadAccessTo: home)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    static func dismantleUIView(_ web: WKWebView, coordinator: Guard) { web.pauseAllMediaPlayback(completionHandler: nil) }

    /// Links to the sources open in the browser, and the page itself stays.
    final class Guard: NSObject, WKNavigationDelegate {
        func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = action.request.url, action.navigationType == .linkActivated, url.scheme?.hasPrefix("http") == true else { return .allow }
            await UIApplication.shared.open(url)
            return .cancel
        }
    }
}
