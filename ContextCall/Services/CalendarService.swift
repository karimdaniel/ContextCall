import Foundation
import EventKit

/// Service for å integrere med iOS Calendar
@Observable
class CalendarService {
    static let shared = CalendarService()

    var isAuthorized: Bool = false
    var error: String?

    private let eventStore = EKEventStore()

    private init() {
        checkAuthorizationStatus()
    }

    // MARK: - Autorisasjon

    /// Sjekk autorisasjonsstatus
    func checkAuthorizationStatus() {
        if #available(iOS 17.0, *) {
            let status = EKEventStore.authorizationStatus(for: .event)
            isAuthorized = (status == .fullAccess || status == .writeOnly)
        } else {
            let status = EKEventStore.authorizationStatus(for: .event)
            isAuthorized = (status == .authorized)
        }
    }

    /// Be om tilgang til kalender
    func requestAccess() async -> Bool {
        do {
            var granted: Bool
            if #available(iOS 17.0, *) {
                granted = try await eventStore.requestFullAccessToEvents()
            } else {
                granted = try await eventStore.requestAccess(to: .event)
            }

            await MainActor.run {
                isAuthorized = granted
                if !granted {
                    error = "Tilgang til kalender ble avslått. Aktiver i Innstillinger."
                }
            }
            return granted
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
                isAuthorized = false
            }
            return false
        }
    }

    // MARK: - Hent hendelser

    /// Hent kommende hendelser med en bestemt kontakt
    func getUpcomingEvents(forEmail email: String, limit: Int = 5) -> [EKEvent] {
        guard isAuthorized else { return [] }

        let calendars = eventStore.calendars(for: .event)
        let startDate = Date()
        let endDate = Calendar.current.date(byAdding: .month, value: 1, to: startDate) ?? startDate

        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: calendars
        )

        let events = eventStore.events(matching: predicate)

        // Filtrer hendelser som inneholder e-postadressen
        return events
            .filter { event in
                // Sjekk deltakere
                if let attendees = event.attendees {
                    return attendees.contains { attendee in
                        attendee.url?.absoluteString.lowercased().contains(email.lowercased()) ?? false
                    }
                }
                return false
            }
            .prefix(limit)
            .map { $0 }
    }

    /// Hent nylige hendelser med en bestemt kontakt
    func getRecentEvents(forEmail email: String, limit: Int = 5) -> [EKEvent] {
        guard isAuthorized else { return [] }

        let calendars = eventStore.calendars(for: .event)
        let endDate = Date()
        let startDate = Calendar.current.date(byAdding: .month, value: -3, to: endDate) ?? endDate

        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: calendars
        )

        let events = eventStore.events(matching: predicate)

        // Filtrer og sorter
        return events
            .filter { event in
                if let attendees = event.attendees {
                    return attendees.contains { attendee in
                        attendee.url?.absoluteString.lowercased().contains(email.lowercased()) ?? false
                    }
                }
                return false
            }
            .sorted { $0.startDate > $1.startDate }
            .prefix(limit)
            .map { $0 }
    }

    /// Hent siste møte med en kontakt
    func getLastMeeting(forEmail email: String) -> EKEvent? {
        return getRecentEvents(forEmail: email, limit: 1).first
    }

    /// Hent neste møte med en kontakt
    func getNextMeeting(forEmail email: String) -> EKEvent? {
        return getUpcomingEvents(forEmail: email, limit: 1).first
    }

    // MARK: - Formater hendelse

    /// Formater hendelse for visning
    func formatEvent(_ event: EKEvent) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "nb_NO")
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short

        return "\(event.title ?? "Ukjent") - \(dateFormatter.string(from: event.startDate))"
    }

    /// Hent relativ tidsbeskrivelse
    func getRelativeTime(for event: EKEvent) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "nb_NO")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: event.startDate, relativeTo: Date())
    }
}

// MARK: - CalendarEvent Wrapper
/// En enkel wrapper for kalender-hendelser
struct CalendarEventInfo: Identifiable {
    let id = UUID()
    let title: String
    let date: Date
    let location: String?
    let isUpcoming: Bool

    init(from event: EKEvent) {
        self.title = event.title ?? "Ukjent hendelse"
        self.date = event.startDate
        self.location = event.location
        self.isUpcoming = event.startDate > Date()
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "nb_NO")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var relativeDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "nb_NO")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
