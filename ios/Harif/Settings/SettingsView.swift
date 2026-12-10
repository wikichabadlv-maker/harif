import SwiftUI

struct SettingsView: View {
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 20 * 60
    @State private var refused = false
    @AppStorage("quiet") private var quiet = false
    @AppStorage("sound.off") private var effectsOff = false
    @AppStorage("textSize") private var textSize = 0
    @EnvironmentObject private var mind: Mind
    @State private var exported: URL?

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

                Section {
                    Toggle("מצב שקט", isOn: $quiet)
                    if !quiet {
                        Toggle("צלילי משחק", isOn: Binding { !effectsOff } set: { effectsOff = !$0 })
                    }
                } header: {
                    Text("קול")
                } footer: {
                    Text(quiet
                         ? "האפליקציה לא משמיעה דבר ולא נוגעת במוזיקה שמתנגנת ברקע. תרגילי ההאזנה מחכים, סרטים רצים עם כתוביות בלבד, ואפשר עדיין לדבר למיקרופון."
                         : "כשהאפליקציה מקריאה משפט, מוזיקה מהרקע מונמכת לרגע וחוזרת. במצב שקט היא לא משמיעה דבר.")
                }

                Section {
                    Picker("גודל הטקסט בלימוד", selection: $textSize) {
                        Text("רגיל").tag(0)
                        Text("גדול").tag(1)
                        Text("גדול מאוד").tag(2)
                    }
                } header: {
                    Text("קריאה")
                } footer: {
                    Text("חל על מסך היום, הספרייה, כרטיסי הלימוד, ההסברים והקריאות.")
                }

                Section {
                    if let url = exported {
                        ShareLink(item: url) { Label("לשתף את הקובץ", systemImage: "square.and.arrow.up") }
                    } else {
                        Button { exported = mind.export() } label: { Label("להכין קובץ של נתוני השימוש שלי", systemImage: "doc.badge.gearshape") }
                    }
                } header: {
                    Text("הנתונים שלי")
                } footer: {
                    Text("האפליקציה רושמת כל תשובה, כמה זמן לקח לך, מה פתחת, מה סיימת ומה נטשת, ומתאימה את עצמה לפי זה (ראה ״מה למדתי עליך״ בלשונית המוח שלי). הכול נשמר רק על האייפון. הקובץ הזה מיועד לשליחה ל-Claude לניתוח מעמיק; אין בו דבר מלבד נתוני הלימוד.")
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
            .background(Gallery.paper)
            .navigationTitle("הגדרות")
        }
        .task(id: "\(reminderOn)-\(reminderMinutes)") {
            let done = await Reminder.set(enabled: reminderOn, hour: reminderMinutes / 60, minute: reminderMinutes % 60)
            refused = reminderOn && !done
        }
    }
}
