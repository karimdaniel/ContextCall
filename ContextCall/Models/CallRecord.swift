import Foundation
import SwiftData

@Model
final class CallRecord {
    var id: UUID
    var date: Date
    var duration: TimeInterval // Sekunder
    var direction: CallDirection
    var transcript: String
    var summary: String
    var keywords: [String]

    // Relasjon til kontakt
    var contact: Contact?

    init(
        date: Date = Date(),
        duration: TimeInterval = 0,
        direction: CallDirection,
        transcript: String = "",
        summary: String = ""
    ) {
        self.id = UUID()
        self.date = date
        self.duration = duration
        self.direction = direction
        self.transcript = transcript
        self.summary = summary
        self.keywords = []
    }

    // Formatert varighet
    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        if minutes > 0 {
            return "\(minutes) min \(seconds) sek"
        }
        return "\(seconds) sek"
    }

    // Relativ dato
    var relativeDateString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "nb_NO")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

enum CallDirection: String, Codable {
    case incoming = "incoming"
    case outgoing = "outgoing"

    var displayName: String {
        switch self {
        case .incoming: return "Innkommende"
        case .outgoing: return "Utgående"
        }
    }

    var icon: String {
        switch self {
        case .incoming: return "phone.arrow.down.left"
        case .outgoing: return "phone.arrow.up.right"
        }
    }
}
