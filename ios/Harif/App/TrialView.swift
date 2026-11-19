import SwiftUI

/// Stage 0: one screen that tries the three things the speaking games depend
/// on, with a report that can be copied back.
struct TrialView: View {
    @StateObject private var listener = Listener()
    @StateObject private var coach = Coach()
    @StateObject private var voice = Voice()
    @State private var copied = false

    private let task = "Tell me about a book you would like to write, and why. Speak for about one minute."

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    intro
                    speakCard
                    if !listener.text.isEmpty { heardCard }
                    modelCard
                    if !coach.feedback.isEmpty { answerCard("תיקון", coach.feedback, coach.feedbackSeconds) }
                    if !coach.reply.isEmpty { answerCard("תגובה בדמות", coach.reply, coach.replySeconds) }
                    reportButton
                }
                .padding(20)
            }
            .background(backdrop)
            .navigationTitle("בדיקת היתכנות")
        }
        .tint(.indigo)
        .onAppear { coach.check() }
    }

    private var backdrop: some View {
        LinearGradient(colors: [Color.indigo.opacity(0.18), Color.teal.opacity(0.10), .clear],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("שלוש בדיקות קצרות: האם האייפון מבין את האנגלית שלך, האם המודל שעל המכשיר מתקן היטב, ואיך נשמע הקול.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text(task)
                .font(.title3.weight(.semibold))
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                voice.say(task)
            } label: {
                Label("להשמיע את המשימה", systemImage: "speaker.wave.2.fill")
            }
            .buttonStyle(.glass)
            Text("קול: \(voice.name)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private var speakCard: some View {
        VStack(spacing: 14) {
            Picker("מנוע", selection: $listener.engine) {
                ForEach(Listener.Engine.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(listener.isListening)

            Button {
                listener.toggle()
            } label: {
                Label(listener.isListening ? "לעצור" : "לדבר",
                      systemImage: listener.isListening ? "stop.fill" : "mic.fill")
                    .font(.title3.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.glassProminent)
            .tint(listener.isListening ? .red : .indigo)
            .symbolEffect(.pulse, isActive: listener.isListening)

            if !listener.status.isEmpty {
                Text(listener.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }

    private var heardCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("מה זוהה").font(.headline)
                Spacer()
                if listener.wordsPerMinute > 0 {
                    Text("\(listener.wordsPerMinute) מילים בדקה")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.indigo.opacity(0.15), in: Capsule())
                }
            }
            Text(listener.text)
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
                .animation(.smooth, value: listener.text)
        }
        .card()
    }

    private var modelCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("המודל שעל המכשיר").font(.headline)
                Spacer()
                Text(coach.availability)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(coach.isReady ? .green : .orange)
            }
            HStack(spacing: 10) {
                Button("לתקן את מה שאמרתי") {
                    Task { await coach.correct(listener.text) }
                }
                Button("תגובה בדמות") {
                    Task { await coach.roleplay(listener.text) }
                }
            }
            .buttonStyle(.glass)
            .disabled(!coach.isReady || coach.isThinking || listener.text.isEmpty || listener.isListening)

            if coach.isThinking {
                ProgressView("חושב…")
            }
            Text("\"תגובה בדמות\": פקיד מלון בלונדון של 1936 שנחקר על אורח שנעלם. שאל אותו שאלה באנגלית ואז לחץ.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private func answerCard(_ title: String, _ body: String, _ seconds: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text(String(format: "%.1f שניות", seconds))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button {
                    voice.say(body)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                }
                .buttonStyle(.glass)
            }
            Text(body)
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
        .card()
        .transition(.scale(scale: 0.96).combined(with: .opacity))
    }

    private var reportButton: some View {
        Button {
            UIPasteboard.general.string = report
            copied = true
        } label: {
            Label(copied ? "הועתק" : "להעתיק דוח לשליחה", systemImage: copied ? "checkmark" : "doc.on.doc")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glass)
    }

    private var report: String {
        """
        Engine: \(listener.engine == .analyzer ? "SpeechAnalyzer" : "SFSpeechRecognizer")
        Seconds: \(Int(listener.seconds)) · WPM: \(listener.wordsPerMinute)
        Heard: \(listener.text)
        Model: \(coach.availability)
        Correction (\(String(format: "%.1f", coach.feedbackSeconds))s): \(coach.feedback)
        Role play (\(String(format: "%.1f", coach.replySeconds))s): \(coach.reply)
        Voice: \(voice.name)
        """
    }
}

private extension View {
    func card() -> some View {
        self
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
