import SwiftUI
import SwiftData

struct ContactDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var contact: Contact
    @State private var showingAddFollowUp = false
    @State private var showingEditNotes = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header med kontaktinfo
                ContactHeaderView(contact: contact)

                // Hurtighandlinger
                QuickActionsView(contact: contact, showingAddFollowUp: $showingAddFollowUp)

                // Ventende oppfølginger
                if !contact.followUps.filter({ !$0.completed }).isEmpty {
                    PendingFollowUpsSection(followUps: contact.followUps.filter { !$0.completed })
                }

                // Notater
                NotesSection(contact: contact, showingEditNotes: $showingEditNotes)

                // Samtalehistorikk
                CallHistorySection(callRecords: contact.callRecords)

                Spacer(minLength: 50)
            }
            .padding()
        }
        .navigationTitle(contact.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingAddFollowUp) {
            AddFollowUpView(contact: contact)
        }
        .sheet(isPresented: $showingEditNotes) {
            EditNotesView(contact: contact)
        }
    }
}

struct ContactHeaderView: View {
    let contact: Contact

    var body: some View {
        VStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue, .blue.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 100, height: 100)

                Text(contact.name.prefix(1).uppercased())
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.white)
            }

            Text(contact.formattedPhone)
                .font(.title3)
                .foregroundStyle(.secondary)

            if let email = contact.email {
                Text(email)
                    .font(.subheadline)
                    .foregroundStyle(.blue)
            }

            if let lastCall = contact.lastCall {
                HStack(spacing: 4) {
                    Image(systemName: "phone")
                        .font(.caption)
                    Text("Sist kontakt: \(lastCall.relativeDateString)")
                        .font(.caption)
                }
                .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
    }
}

struct QuickActionsView: View {
    let contact: Contact
    @Binding var showingAddFollowUp: Bool

    var body: some View {
        HStack(spacing: 16) {
            // Ring
            ActionButton(title: "Ring", icon: "phone.fill", color: .green) {
                if let url = URL(string: "tel://\(contact.phoneNumber)") {
                    UIApplication.shared.open(url)
                }
            }

            // SMS
            ActionButton(title: "Melding", icon: "message.fill", color: .blue) {
                if let url = URL(string: "sms:\(contact.phoneNumber)") {
                    UIApplication.shared.open(url)
                }
            }

            // Oppfølging
            ActionButton(title: "Oppfølging", icon: "bell.badge.fill", color: .orange) {
                showingAddFollowUp = true
            }
        }
    }
}

struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(color)
                    .clipShape(Circle())

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
    }
}

struct PendingFollowUpsSection: View {
    let followUps: [FollowUp]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Ventende oppfølginger", systemImage: "bell.badge")
                .font(.headline)

            ForEach(followUps) { followUp in
                FollowUpCard(followUp: followUp)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FollowUpCard: View {
    @Bindable var followUp: FollowUp

    var body: some View {
        HStack(spacing: 12) {
            Button {
                followUp.markCompleted()
            } label: {
                Image(systemName: "circle")
                    .font(.title3)
                    .foregroundStyle(.gray)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(followUp.reminder)
                    .font(.subheadline)

                if let dueDate = followUp.dueDate {
                    Text(dueDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(followUp.isOverdue ? .red : .secondary)
                }
            }

            Spacer()
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct NotesSection: View {
    let contact: Contact
    @Binding var showingEditNotes: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Notater", systemImage: "note.text")
                    .font(.headline)

                Spacer()

                Button("Rediger") {
                    showingEditNotes = true
                }
                .font(.subheadline)
            }

            if contact.notes.isEmpty {
                Text("Ingen notater ennå")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .italic()
            } else {
                Text(contact.notes)
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct CallHistorySection: View {
    let callRecords: [CallRecord]

    var sortedRecords: [CallRecord] {
        callRecords.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Samtalehistorikk", systemImage: "phone")
                .font(.headline)

            if callRecords.isEmpty {
                Text("Ingen samtaler registrert")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .italic()
                    .padding(.vertical, 8)
            } else {
                ForEach(sortedRecords) { record in
                    CallRecordCard(record: record)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CallRecordCard: View {
    let record: CallRecord
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                Image(systemName: record.direction.icon)
                    .foregroundStyle(record.direction == .incoming ? .green : .blue)

                Text(record.direction.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Text(record.relativeDateString)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("• \(record.formattedDuration)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Oppsummering
            if !record.summary.isEmpty {
                Text(record.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 2)
            }

            // Transkripsjon (utvidbar)
            if !record.transcript.isEmpty {
                Button {
                    withAnimation {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack {
                        Text(isExpanded ? "Skjul transkripsjon" : "Vis transkripsjon")
                            .font(.caption)
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                    }
                    .foregroundStyle(.blue)
                }

                if isExpanded {
                    Text(record.transcript)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct AddFollowUpView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let contact: Contact
    @State private var reminder = ""
    @State private var hasDueDate = false
    @State private var dueDate = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("Hva skal du følge opp?") {
                    TextField("F.eks. Send tilbud, Ring tilbake...", text: $reminder, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Toggle("Sett frist", isOn: $hasDueDate)

                    if hasDueDate {
                        DatePicker("Frist", selection: $dueDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("Ny oppfølging")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lagre") {
                        saveFollowUp()
                    }
                    .disabled(reminder.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func saveFollowUp() {
        let followUp = FollowUp(
            reminder: reminder.trimmingCharacters(in: .whitespaces),
            dueDate: hasDueDate ? dueDate : nil,
            contact: contact
        )
        modelContext.insert(followUp)
        dismiss()
    }
}

struct EditNotesView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var contact: Contact
    @State private var notes: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Notater") {
                    TextField("Skriv notater om kontakten...", text: $notes, axis: .vertical)
                        .lineLimit(5...10)
                }
            }
            .navigationTitle("Rediger notater")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lagre") {
                        contact.notes = notes
                        dismiss()
                    }
                }
            }
            .onAppear {
                notes = contact.notes
            }
        }
    }
}

#Preview {
    NavigationStack {
        ContactDetailView(contact: Contact(
            name: "Ola Nordmann",
            phoneNumber: "98765432",
            email: "ola@example.com",
            notes: "Viktig kunde. Interessert i premium-pakken."
        ))
    }
    .modelContainer(for: [Contact.self, CallRecord.self, FollowUp.self], inMemory: true)
}
