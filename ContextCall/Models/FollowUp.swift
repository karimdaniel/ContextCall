import Foundation
import SwiftData

@Model
final class FollowUp {
    var id: UUID
    var reminder: String
    var dueDate: Date?
    var completed: Bool
    var createdAt: Date
    var completedAt: Date?

    // Relasjoner
    var contact: Contact?
    var callRecord: CallRecord?

    init(
        reminder: String,
        dueDate: Date? = nil,
        contact: Contact? = nil,
        callRecord: CallRecord? = nil
    ) {
        self.id = UUID()
        self.reminder = reminder
        self.dueDate = dueDate
        self.completed = false
        self.createdAt = Date()
        self.contact = contact
        self.callRecord = callRecord
    }

    // Marker som fullført
    func markCompleted() {
        completed = true
        completedAt = Date()
    }

    // Sjekk om forfalt
    var isOverdue: Bool {
        guard let dueDate = dueDate else { return false }
        return !completed && dueDate < Date()
    }

    // Prioritet basert på forfallsdato
    var priority: FollowUpPriority {
        guard let dueDate = dueDate else { return .none }
        let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: dueDate).day ?? 0

        if daysUntil < 0 { return .overdue }
        if daysUntil == 0 { return .today }
        if daysUntil <= 3 { return .soon }
        return .normal
    }
}

enum FollowUpPriority {
    case overdue, today, soon, normal, none

    var color: String {
        switch self {
        case .overdue: return "red"
        case .today: return "orange"
        case .soon: return "yellow"
        case .normal: return "blue"
        case .none: return "gray"
        }
    }

    var displayName: String {
        switch self {
        case .overdue: return "Forfalt"
        case .today: return "I dag"
        case .soon: return "Snart"
        case .normal: return "Planlagt"
        case .none: return "Ingen frist"
        }
    }
}
