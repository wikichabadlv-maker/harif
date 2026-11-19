import SwiftUI

struct SettingsView: View {
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 20 * 60
    @State private var refused = false

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now
        } set: { value in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: value)
            reminderMinutes = (parts.hour ?? 20) * 60 + (parts.minute ?? 0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("תזכורת יומית", isOn: $reminderOn)
                    if reminderOn {
                        DatePicker("שעה", selection: time, displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(refused
                         ? "ההתראות חסומות. אפשר לאשר אותן בהגדרות האייפון."
                         : "תזכורת אחת ביום ולא יותר. אין רצפים ואין עונשים על יום שהוחמץ.")
                }

                Section("בדיקות") {
                    NavigationLink("בדיקת דיבור, מודל וקול") { TrialView() }
                    LabeledContent("מתזמן החזרות") {
                        Text(Scheduler.matchesReference() ? "תקין" : "סטייה מהמקור")
                            .foregroundStyle(Scheduler.matchesReference() ? .green : .red)
                    }
                    LabeledContent("גרסה") {
                        Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background {
                Aurora(tones: Palette.night, speed: 0.6, energy: 0.7)
                    .ignoresSafeArea()
            }
            .navigationTitle("הגדרות")
        }
        .task(id: "\(reminderOn)-\(reminderMinutes)") {
            let done = await Reminder.set(enabled: reminderOn, hour: reminderMinutes / 60, minute: reminderMinutes % 60)
            refused = reminderOn && !done
        }
    }
}
