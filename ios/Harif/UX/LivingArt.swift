import AVFoundation
import SwiftUI

/// The picture at the head of a station. When the station has a film of its
/// picture it plays once, in silence, and plays again at a touch. Without a
/// film the camera drifts slowly over the drawing.
struct LivingArt: View {
    var name: String?
    var height: CGFloat = 220

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var round = 0
    @State private var near = false

    private var film: URL? {
        guard !still, let name else { return nil }
        return Bundle.main.url(forResource: name, withExtension: "mp4")
    }

    var body: some View {
        if let picture = ArtBanner.picture(name) {
            Color.clear
                .frame(maxWidth: .infinity).frame(height: height)
                .overlay {
                    Image(uiImage: picture).resizable().scaledToFill()
                        .scaleEffect(near ? 1.09 : 1, anchor: .init(x: 0.6, y: 0.4))
                }
                .overlay { if let film { SilentFilm(url: film, round: round) } }
                .overlay(alignment: .bottomTrailing) {
                    if film != nil {
                        Image(systemName: "arrow.counterclockwise").font(.footnote.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 34, height: 34).background(.black.opacity(0.45), in: .circle).padding(12)
                            .accessibilityHidden(true)
                    }
                }
                .clipShape(.rect(cornerRadius: 28))
                .contentShape(.rect)
                .onTapGesture {
                    guard film != nil else { return }
                    Juice.tap()
                    round += 1
                }
                .onAppear {
                    guard !still, film == nil else { return }
                    withAnimation(.easeInOut(duration: 11).repeatForever(autoreverses: true)) { near = true }
                }
                .accessibilityHidden(true)
        }
    }
}

private struct SilentFilm: UIViewRepresentable {
    var url: URL
    var round: Int

    final class Screen: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        let player = AVPlayer()
        var round = 0
    }

    func makeUIView(context: Context) -> Screen {
        let screen = Screen()
        screen.player.replaceCurrentItem(with: AVPlayerItem(url: url))
        screen.player.isMuted = true
        screen.player.actionAtItemEnd = .pause
        screen.player.preventsDisplaySleepDuringVideoPlayback = false
        let layer = screen.layer as? AVPlayerLayer
        layer?.player = screen.player
        layer?.videoGravity = .resizeAspectFill
        screen.player.play()
        return screen
    }

    func updateUIView(_ screen: Screen, context: Context) {
        guard round != screen.round else { return }
        screen.round = round
        screen.player.seek(to: .zero)
        screen.player.play()
    }

    static func dismantleUIView(_ screen: Screen, coordinator: ()) { screen.player.pause() }
}
