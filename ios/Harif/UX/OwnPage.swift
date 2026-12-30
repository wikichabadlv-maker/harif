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
