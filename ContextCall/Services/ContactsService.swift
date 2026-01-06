import Foundation
import Contacts
import SwiftData

/// Service for å integrere med iOS Contacts
@Observable
class ContactsService {
    static let shared = ContactsService()

    var isAuthorized: Bool = false
    var error: String?

    private let contactStore = CNContactStore()

    private init() {
        checkAuthorizationStatus()
    }

    // MARK: - Autorisasjon

    /// Sjekk autorisasjonsstatus
    func checkAuthorizationStatus() {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        isAuthorized = (status == .authorized)
    }

    /// Be om tilgang til kontakter
    func requestAccess() async -> Bool {
        do {
            let granted = try await contactStore.requestAccess(for: .contacts)
            await MainActor.run {
                isAuthorized = granted
                if !granted {
                    error = "Tilgang til kontakter ble avslått. Aktiver i Innstillinger."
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

    // MARK: - Hent kontakter

    /// Hent alle kontakter fra iOS
    func fetchAllContacts() -> [CNContact] {
        guard isAuthorized else {
            print("ContactsService: Ikke autorisert")
            return []
        }

        let keysToFetch: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactImageDataKey as CNKeyDescriptor,
            CNContactThumbnailImageDataKey as CNKeyDescriptor,
            CNContactNoteKey as CNKeyDescriptor
        ]

        let request = CNContactFetchRequest(keysToFetch: keysToFetch)
        var contacts: [CNContact] = []

        do {
            try contactStore.enumerateContacts(with: request) { contact, _ in
                contacts.append(contact)
            }
        } catch {
            print("ContactsService: Feil ved henting av kontakter: \(error)")
        }

        return contacts
    }

    /// Søk etter kontakt basert på telefonnummer
    func findContact(byPhoneNumber phoneNumber: String) -> CNContact? {
        guard isAuthorized else { return nil }

        let normalizedNumber = normalizePhoneNumber(phoneNumber)

        let keysToFetch: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactNoteKey as CNKeyDescriptor
        ]

        let request = CNContactFetchRequest(keysToFetch: keysToFetch)

        do {
            var foundContact: CNContact?
            try contactStore.enumerateContacts(with: request) { contact, stop in
                for phoneNumberValue in contact.phoneNumbers {
                    let contactNumber = normalizePhoneNumber(phoneNumberValue.value.stringValue)
                    if contactNumber == normalizedNumber {
                        foundContact = contact
                        stop.pointee = true
                        break
                    }
                }
            }
            return foundContact
        } catch {
            print("ContactsService: Feil ved søk: \(error)")
            return nil
        }
    }

    /// Søk etter kontakt basert på navn
    func searchContacts(name: String) -> [CNContact] {
        guard isAuthorized else { return [] }

        let keysToFetch: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor
        ]

        do {
            let predicate = CNContact.predicateForContacts(matchingName: name)
            return try contactStore.unifiedContacts(matching: predicate, keysToFetch: keysToFetch)
        } catch {
            print("ContactsService: Feil ved søk: \(error)")
            return []
        }
    }

    // MARK: - Synkronisering

    /// Importer iOS-kontakter til app-databasen
    func importContactsToDatabase(modelContext: ModelContext) async {
        let iosContacts = fetchAllContacts()

        for iosContact in iosContacts {
            // Sjekk om kontakten allerede eksisterer
            let phoneNumbers = iosContact.phoneNumbers.map { $0.value.stringValue }
            guard let primaryPhone = phoneNumbers.first else { continue }

            let fullName = "\(iosContact.givenName) \(iosContact.familyName)".trimmingCharacters(in: .whitespaces)
            guard !fullName.isEmpty else { continue }

            // Opprett ny kontakt i databasen
            let contact = Contact(
                name: fullName,
                phoneNumber: primaryPhone,
                email: iosContact.emailAddresses.first?.value as String?,
                notes: iosContact.note
            )

            modelContext.insert(contact)
        }

        do {
            try modelContext.save()
            print("ContactsService: Importerte \(iosContacts.count) kontakter")
        } catch {
            print("ContactsService: Feil ved import: \(error)")
        }
    }

    // MARK: - Hjelpefunksjoner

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

    /// Hent fullt navn fra CNContact
    func getFullName(from contact: CNContact) -> String {
        let formatter = CNContactFormatter()
        return formatter.string(from: contact) ?? "\(contact.givenName) \(contact.familyName)"
    }
}
