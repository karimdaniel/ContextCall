import Foundation
import SwiftData

@Model
final class Contact {
    var id: UUID
    var name: String
    var phoneNumber: String
    var email: String?
    var notes: String
    var lastContactDate: Date?
    var createdAt: Date

    // Relasjoner
    @Relationship(deleteRule: .cascade) var callRecords: [CallRecord] = []
    @Relationship(deleteRule: .cascade) var followUps: [FollowUp] = []

    init(
        name: String,
        phoneNumber: String,
        email: String? = nil,
        notes: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.phoneNumber = phoneNumber
        self.email = email
        self.notes = notes
        self.createdAt = Date()
    }

    // Formatert telefonnummer for visning
    var formattedPhone: String {
        // Enkel norsk formatering: +47 XXX XX XXX
        let digits = phoneNumber.filter { $0.isNumber }
        if digits.count == 8 {
            let index1 = digits.index(digits.startIndex, offsetBy: 3)
            let index2 = digits.index(digits.startIndex, offsetBy: 5)
            return "\(digits[..<index1]) \(digits[index1..<index2]) \(digits[index2...])"
        }
        return phoneNumber
    }

    // Antall ventende oppfølginger
    var pendingFollowUps: Int {
        followUps.filter { !$0.completed }.count
    }

    // Siste samtale
    var lastCall: CallRecord? {
        callRecords.sorted { $0.date > $1.date }.first
    }
}
