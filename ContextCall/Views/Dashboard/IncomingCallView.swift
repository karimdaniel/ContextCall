import SwiftUI
import SwiftData

/// Hovedvisning for innkommende samtale-kontekst
/// Vises som en overlay eller i en ny scene når en samtale kommer inn
struct IncomingCallView: View {
    let contact: Contact?
    let phoneNumber: String
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // Header med kontaktinfo
            CallerHeaderView(contact: contact, phoneNumber: phoneNumber)

            // Flashcards med kontekst
            if let contact = contact {
                TabView(selection: $selectedTab) {
                    // Siste samtale
                    if let lastCall = contact.lastCall {
                        FlashcardView(
                            title: "Siste samtale",
                            icon: "phone",
                            content: lastCall.summary.isEmpty ? "Ingen oppsummering" : lastCall.summary,
                            subtitle: lastCall.relativeDateString,
                            color: .blue
                        )
                        .tag(0)
                    }

                    // Ventende oppfølginger
                    let pending = contact.followUps.filter { !$0.completed }
                    if !pending.isEmpty {
                        FollowUpFlashcard(followUps: pending)
                            .tag(1)
                    }

                    // Notater
                    if !contact.notes.isEmpty {
                        FlashcardView(
                            title: "Notater",
                            icon: "note.text",
                            content: contact.notes,
                            color: .purple
                        )
                        .tag(2)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
                .frame(height: 200)

                // Historikk-tidslinje
                HistoryTimelineView(contact: contact)
            } else {
                // Ukjent nummer
                UnknownCallerView(phoneNumber: phoneNumber)
            }

            Spacer()
        }
        .background(Color(.systemBackground))
    }
}

struct CallerHeaderView: View {
    let contact: Contact?
    let phoneNumber: String

    var body: some View {
        VStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: contact != nil ? [.blue, .blue.opacity(0.7)] : [.gray, .gray.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)

                if let contact = contact {
                    Text(contact.name.prefix(1).uppercased())
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: "person.fill.questionmark")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                }
            }

            VStack(spacing: 4) {
                Text(contact?.name ?? "Ukjent nummer")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(contact?.formattedPhone ?? phoneNumber)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Status-badges
            if let contact = contact {
                HStack(spacing: 8) {
                    if contact.pendingFollowUps > 0 {
                        StatusBadge(
                            text: "\(contact.pendingFollowUps) oppfølging\(contact.pendingFollowUps > 1 ? "er" : "")",
                            color: .orange
                        )
                    }

                    if let lastCall = contact.lastCall {
                        StatusBadge(
                            text: "Sist: \(lastCall.relativeDateString)",
                            color: .blue
                        )
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6))
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption)
            .fontWeight(.medium)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }
}

struct FlashcardView: View {
    let title: String
    let icon: String
    let content: String
    var subtitle: String? = nil
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.headline)

                Spacer()

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text(content)
                .font(.body)
                .foregroundStyle(.primary)
                .lineLimit(4)

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

struct FollowUpFlashcard: View {
    let followUps: [FollowUp]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "bell.badge")
                    .foregroundStyle(.orange)
                Text("Ventende oppfølginger")
                    .font(.headline)
            }

            ForEach(followUps.prefix(3)) { followUp in
                HStack(spacing: 8) {
                    Circle()
                        .fill(followUp.isOverdue ? .red : .orange)
                        .frame(width: 8, height: 8)

                    Text(followUp.reminder)
                        .font(.subheadline)
                        .lineLimit(1)

                    if let dueDate = followUp.dueDate {
                        Spacer()
                        Text(dueDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if followUps.count > 3 {
                Text("+ \(followUps.count - 3) til")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

struct HistoryTimelineView: View {
    let contact: Contact
    @State private var isExpanded = false

    var recentCalls: [CallRecord] {
        contact.callRecords.sorted { $0.date > $1.date }.prefix(5).map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(.blue)
                    Text("Historikk")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                if recentCalls.isEmpty {
                    Text("Ingen tidligere samtaler")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .italic()
                } else {
                    ForEach(recentCalls) { call in
                        TimelineItem(call: call)
                    }
                }
            }
        }
        .padding()
    }
}

struct TimelineItem: View {
    let call: CallRecord

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Tidslinje
            VStack(spacing: 0) {
                Circle()
                    .fill(call.direction == .incoming ? .green : .blue)
                    .frame(width: 10, height: 10)
                Rectangle()
                    .fill(Color(.systemGray4))
                    .frame(width: 2)
            }
            .frame(width: 10)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(call.direction.displayName)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text("• \(call.formattedDuration)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(call.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.tertiary)

                if !call.summary.isEmpty {
                    Text(call.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct UnknownCallerView: View {
    let phoneNumber: String

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "person.fill.questionmark")
                .font(.system(size: 50))
                .foregroundStyle(.gray)

            Text("Ukjent nummer")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Ingen tidligere interaksjon registrert med dette nummeret.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            // Hurtighandlinger
            HStack(spacing: 24) {
                Button {
                    // Legg til som ny kontakt
                } label: {
                    VStack {
                        Image(systemName: "person.badge.plus")
                            .font(.title2)
                        Text("Legg til")
                            .font(.caption)
                    }
                    .foregroundStyle(.blue)
                }

                Button {
                    // Blokker nummer
                } label: {
                    VStack {
                        Image(systemName: "hand.raised")
                            .font(.title2)
                        Text("Blokker")
                            .font(.caption)
                    }
                    .foregroundStyle(.red)
                }
            }
            .padding(.top)

            Spacer()
        }
        .padding()
    }
}

#Preview("Kjent kontakt") {
    let contact = Contact(
        name: "Ola Nordmann",
        phoneNumber: "98765432",
        notes: "Viktig kunde fra Stavanger. Interessert i enterprise-løsning."
    )

    return IncomingCallView(contact: contact, phoneNumber: "98765432")
}

#Preview("Ukjent nummer") {
    IncomingCallView(contact: nil, phoneNumber: "+47 123 45 678")
}
