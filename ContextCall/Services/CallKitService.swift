import Foundation
import CallKit
import SwiftData
import Combine

/// Service for å håndtere CallKit-integrasjon
/// Detekterer innkommende og utgående samtaler
@Observable
class CallKitService: NSObject {
    static let shared = CallKitService()

    // Nåværende samtale-status
    var currentCallPhoneNumber: String?
    var isInCall: Bool = false
    var callStartTime: Date?

    private var callObserver: CXCallObserver?
    private var modelContext: ModelContext?

    // Callback for når en samtale starter
    var onIncomingCall: ((String) -> Void)?
    var onCallEnded: ((TimeInterval) -> Void)?

    private override init() {
        super.init()
    }

    /// Start observering av samtaler
    func startObserving(modelContext: ModelContext) {
        self.modelContext = modelContext

        callObserver = CXCallObserver()
        callObserver?.setDelegate(self, queue: .main)

        print("CallKitService: Startet observering av samtaler")
    }

    /// Finn kontakt basert på telefonnummer
    func findContact(forPhoneNumber phoneNumber: String) -> Contact? {
        guard let modelContext = modelContext else { return nil }

        // Normaliser telefonnummer (fjern mellomrom, +47, etc.)
        let normalizedNumber = normalizePhoneNumber(phoneNumber)

        let descriptor = FetchDescriptor<Contact>()

        do {
            let contacts = try modelContext.fetch(descriptor)
            return contacts.first { contact in
                normalizePhoneNumber(contact.phoneNumber) == normalizedNumber
            }
        } catch {
            print("Feil ved henting av kontakt: \(error)")
            return nil
        }
    }

    /// Registrer en ny samtale i databasen
    func registerCall(
        contact: Contact?,
        phoneNumber: String,
        direction: CallDirection,
        duration: TimeInterval
    ) {
        guard let modelContext = modelContext else { return }

        let callRecord = CallRecord(
            date: Date(),
            duration: duration,
            direction: direction
        )

        if let contact = contact {
            callRecord.contact = contact
            contact.lastContactDate = Date()
            contact.callRecords.append(callRecord)
        }

        modelContext.insert(callRecord)

        do {
            try modelContext.save()
            print("CallKitService: Samtale registrert")
        } catch {
            print("Feil ved lagring av samtale: \(error)")
        }
    }

    /// Normaliser telefonnummer for sammenligning
    private func normalizePhoneNumber(_ phoneNumber: String) -> String {
        var normalized = phoneNumber.filter { $0.isNumber }

        // Fjern norsk landskode hvis tilstede
        if normalized.hasPrefix("47") && normalized.count > 8 {
            normalized = String(normalized.dropFirst(2))
        }
        if normalized.hasPrefix("0047") {
            normalized = String(normalized.dropFirst(4))
        }

        return normalized
    }
}

// MARK: - CXCallObserverDelegate
extension CallKitService: CXCallObserverDelegate {
    func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        // Samtale startet
        if !call.hasEnded && !call.hasConnected && !isInCall {
            // Innkommende eller utgående samtale starter
            isInCall = true
            callStartTime = Date()

            // Prøv å finne telefonnummer (begrenset tilgang via CallKit)
            // I praksis må vi bruke CallDirectoryExtension for full funksjonalitet
            print("CallKitService: Samtale startet - UUID: \(call.uuid)")

            // Trigger callback
            if let phoneNumber = currentCallPhoneNumber {
                onIncomingCall?(phoneNumber)
            }
        }

        // Samtale koblet til
        if call.hasConnected && !call.hasEnded {
            print("CallKitService: Samtale koblet til")
        }

        // Samtale avsluttet
        if call.hasEnded {
            print("CallKitService: Samtale avsluttet")

            if let startTime = callStartTime {
                let duration = Date().timeIntervalSince(startTime)
                onCallEnded?(duration)
            }

            isInCall = false
            callStartTime = nil
            currentCallPhoneNumber = nil
        }
    }
}

// MARK: - Call Directory Extension Handler
/// Denne klassen brukes i Call Directory Extension for å identifisere innringere
/// Må implementeres som en egen Extension target i Xcode
class CallDirectoryHandler: CXCallDirectoryProvider {

    override func beginRequest(with context: CXCallDirectoryExtensionContext) {
        context.delegate = self

        // Legg til identifikasjons-oppføringer
        // I praksis ville vi hentet disse fra SharedContainer/AppGroup
        addIdentificationEntries(to: context)

        context.completeRequest()
    }

    private func addIdentificationEntries(to context: CXCallDirectoryExtensionContext) {
        // Eksempel: Legg til kjente kontakter for caller ID
        // Dette må synkroniseres med hovedappen via App Groups

        // Format: context.addIdentificationEntry(
        //     withNextSequentialPhoneNumber: 4798765432,
        //     label: "Ola Nordmann"
        // )

        print("CallDirectoryHandler: Legger til identifikasjons-oppføringer")
    }
}

extension CallDirectoryHandler: CXCallDirectoryExtensionContextDelegate {
    func requestFailed(for extensionContext: CXCallDirectoryExtensionContext, withError error: Error) {
        print("CallDirectoryHandler feilet: \(error)")
    }
}
