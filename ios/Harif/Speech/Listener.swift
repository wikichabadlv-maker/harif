import AVFoundation
import Speech
import SwiftUI

/// Turns the microphone into English text, on the device.
///
/// Two engines are offered so they can be compared on a real voice: the new
/// `SpeechAnalyzer` and the older `SFSpeechRecognizer`.
@MainActor
final class Listener: ObservableObject {
    enum Engine: String, CaseIterable, Identifiable {
        case analyzer = "המנוע החדש"
        case classic = "המנוע הוותיק"
        var id: String { rawValue }
    }

    @Published var engine: Engine = .analyzer
    @Published var isListening = false
    @Published var settled = ""
    @Published var pending = ""
    @Published var status = ""
    @Published var seconds: Double = 0

    var text: String { (settled + " " + pending).trimmingCharacters(in: .whitespaces) }

    var wordsPerMinute: Int {
        let words = text.split(whereSeparator: { $0 == " " || $0 == "\n" }).count
        guard seconds > 3 else { return 0 }
        return Int((Double(words) / seconds * 60).rounded())
    }

    private let locale = Locale(identifier: "en-US")
    private let audio = AVAudioEngine()
    private var startedAt: Date?

    // New engine.
    private var analyzer: SpeechAnalyzer?
    private var feed: AsyncStream<AnalyzerInput>.Continuation?
    private var reading: Task<Void, Never>?

    // Old engine.
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func toggle() {
        if isListening {
            Task { await stop() }
        } else {
            Task { await start() }
        }
    }

    func start() async {
        settled = ""
        pending = ""
        seconds = 0
        status = "מבקש הרשאות…"

        guard await AVAudioApplication.requestRecordPermission() else {
            status = "אין הרשאה למיקרופון. אפשר לאשר בהגדרות."
            return
        }
        let speechAllowed = await withCheckedContinuation { done in
            SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0 == .authorized) }
        }
        guard speechAllowed else {
            status = "אין הרשאה לזיהוי דיבור. אפשר לאשר בהגדרות."
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: Sound.quiet ? [.defaultToSpeaker, .mixWithOthers] : [.defaultToSpeaker])
            try session.setActive(true)

            switch engine {
            case .analyzer: try await startAnalyzer()
            case .classic: try startClassic()
            }

            audio.prepare()
            try audio.start()
            startedAt = Date()
            isListening = true
            status = "מקשיב…"
        } catch {
            status = "שגיאה: \(error.localizedDescription)"
            teardown()
        }
    }

    func stop() async {
        guard isListening else { return }
        if let startedAt { seconds = Date().timeIntervalSince(startedAt) }
        audio.stop()
        audio.inputNode.removeTap(onBus: 0)
        isListening = false
        status = "מסיים…"

        switch engine {
        case .analyzer:
            feed?.finish()
            try? await analyzer?.finalizeAndFinishThroughEndOfInput()
            await reading?.value
        case .classic:
            request?.endAudio()
            try? await Task.sleep(for: .seconds(1))
            task?.finish()
        }
        if !pending.isEmpty {
            settled = text
            pending = ""
        }
        teardown()
        status = text.isEmpty ? "לא זוהה דיבור." : "הסתיים."
    }

    private func teardown() {
        analyzer = nil
        feed = nil
        reading = nil
        request = nil
        task = nil
        recognizer = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: New engine

    private func startAnalyzer() async throws {
        let supported = await SpeechTranscriber.supportedLocales
        guard let match = supported.first(where: { $0.identifier(.bcp47) == locale.identifier(.bcp47) }) else {
            throw Problem("המנוע החדש אינו תומך באנגלית במכשיר הזה.")
        }

        let transcriber = SpeechTranscriber(
            locale: match,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )

        if let download = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            status = "מוריד את מודל הדיבור (פעם אחת)…"
            try await download.downloadAndInstall()
        }

        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            throw Problem("לא נמצא פורמט שמע מתאים למנוע החדש.")
        }

        let analyzer = SpeechAnalyzer(modules: [transcriber])
        let (stream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
        self.analyzer = analyzer
        self.feed = continuation

        reading = Task { [weak self] in
            do {
                for try await result in transcriber.results {
                    let piece = String(result.text.characters)
                    await MainActor.run {
                        guard let self else { return }
                        if result.isFinal {
                            self.settled = (self.settled + " " + piece).trimmingCharacters(in: .whitespaces)
                            self.pending = ""
                        } else {
                            self.pending = piece
                        }
                    }
                }
            } catch {
                await MainActor.run { self?.status = "שגיאת זיהוי: \(error.localizedDescription)" }
            }
        }

        try await analyzer.start(inputSequence: stream)

        let input = audio.inputNode
        let micFormat = input.outputFormat(forBus: 0)
        let converter = Converter()
        input.installTap(onBus: 0, bufferSize: 4096, format: micFormat) { buffer, _ in
            guard let converted = try? converter.convert(buffer, to: format) else { return }
            continuation.yield(AnalyzerInput(buffer: converted))
        }
    }

    // MARK: Old engine

    private func startClassic() throws {
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            throw Problem("המנוע הוותיק אינו זמין כרגע.")
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.recognizer = recognizer
        self.request = request

        task = recognizer.recognitionTask(with: request) { [weak self] result, _ in
            guard let result else { return }
            let heard = result.bestTranscription.formattedString
            Task { @MainActor in
                self?.settled = heard
                self?.pending = ""
            }
        }

        let input = audio.inputNode
        input.installTap(onBus: 0, bufferSize: 4096, format: input.outputFormat(forBus: 0)) { buffer, _ in
            request.append(buffer)
        }
    }
}

struct Problem: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

/// Converts microphone buffers into the format the analyzer asks for.
final class Converter {
    private var converter: AVAudioConverter?

    func convert(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) throws -> AVAudioPCMBuffer {
        if buffer.format == format { return buffer }
        if converter == nil || converter?.outputFormat != format {
            converter = AVAudioConverter(from: buffer.format, to: format)
            converter?.primeMethod = .none
        }
        guard let converter else { throw Problem("המרת השמע נכשלה.") }

        let ratio = format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
            throw Problem("המרת השמע נכשלה.")
        }

        var failure: NSError?
        var handed = false
        let outcome = converter.convert(to: output, error: &failure) { _, state in
            if handed {
                state.pointee = .noDataNow
                return nil
            }
            handed = true
            state.pointee = .haveData
            return buffer
        }
        if outcome == .error { throw failure ?? Problem("המרת השמע נכשלה.") }
        return output
    }
}
