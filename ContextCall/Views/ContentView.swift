import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showingOnboarding = !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")

    var body: some View {
        Group {
            if showingOnboarding {
                OnboardingView(isPresented: $showingOnboarding)
            } else {
                MainTabView()
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            ContactListView()
                .tabItem {
                    Label("Kontakter", systemImage: "person.2")
                }

            CallHistoryView()
                .tabItem {
                    Label("Samtaler", systemImage: "phone")
                }

            FollowUpListView()
                .tabItem {
                    Label("Oppfølging", systemImage: "bell.badge")
                }

            SettingsView()
                .tabItem {
                    Label("Innstillinger", systemImage: "gear")
                }
        }
        .tint(.blue)
    }
}

// Placeholder for CallHistoryView
struct CallHistoryView: View {
    @Query(sort: \CallRecord.date, order: .reverse) private var callRecords: [CallRecord]

    var body: some View {
        NavigationStack {
            List {
                if callRecords.isEmpty {
                    ContentUnavailableView(
                        "Ingen samtaler ennå",
                        systemImage: "phone.badge.plus",
                        description: Text("Samtaler vil vises her etter hvert som du mottar eller ringer.")
                    )
                } else {
                    ForEach(callRecords) { record in
                        CallRecordRow(record: record)
                    }
                }
            }
            .navigationTitle("Samtaler")
        }
    }
}

struct CallRecordRow: View {
    let record: CallRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.direction.icon)
                .foregroundStyle(record.direction == .incoming ? .green : .blue)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                Text(record.contact?.name ?? "Ukjent")
                    .font(.headline)
                Text(record.relativeDateString)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(record.formattedDuration)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// Placeholder for FollowUpListView
struct FollowUpListView: View {
    @Query(filter: #Predicate<FollowUp> { !$0.completed }, sort: \FollowUp.dueDate)
    private var pendingFollowUps: [FollowUp]

    var body: some View {
        NavigationStack {
            List {
                if pendingFollowUps.isEmpty {
                    ContentUnavailableView(
                        "Ingen oppfølginger",
                        systemImage: "checkmark.circle",
                        description: Text("Du er ajour! Oppfølginger legges til automatisk fra samtaler.")
                    )
                } else {
                    ForEach(pendingFollowUps) { followUp in
                        FollowUpRow(followUp: followUp)
                    }
                }
            }
            .navigationTitle("Oppfølging")
        }
    }
}

struct FollowUpRow: View {
    @Environment(\.modelContext) private var modelContext
    let followUp: FollowUp

    var body: some View {
        HStack(spacing: 12) {
            Button {
                followUp.markCompleted()
            } label: {
                Image(systemName: followUp.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(followUp.completed ? .green : .gray)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(followUp.reminder)
                    .font(.body)
                    .strikethrough(followUp.completed)

                HStack {
                    if let contact = followUp.contact {
                        Text(contact.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let dueDate = followUp.dueDate {
                        Text("• \(dueDate.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(followUp.isOverdue ? .red : .secondary)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Contact.self, CallRecord.self, FollowUp.self], inMemory: true)
}
