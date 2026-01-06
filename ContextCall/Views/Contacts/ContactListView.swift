import SwiftUI
import SwiftData

struct ContactListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Contact.name) private var contacts: [Contact]
    @State private var searchText = ""
    @State private var showingAddContact = false

    var filteredContacts: [Contact] {
        if searchText.isEmpty {
            return contacts
        }
        return contacts.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.phoneNumber.contains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filteredContacts.isEmpty && !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else if contacts.isEmpty {
                    ContentUnavailableView(
                        "Ingen kontakter",
                        systemImage: "person.crop.circle.badge.plus",
                        description: Text("Legg til kontakter for å se samtalekontekst.")
                    )
                } else {
                    ForEach(filteredContacts) { contact in
                        NavigationLink(destination: ContactDetailView(contact: contact)) {
                            ContactRow(contact: contact)
                        }
                    }
                    .onDelete(perform: deleteContacts)
                }
            }
            .navigationTitle("Kontakter")
            .searchable(text: $searchText, prompt: "Søk etter navn eller nummer")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddContact = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddContact) {
                AddContactView()
            }
        }
    }

    private func deleteContacts(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredContacts[index])
        }
    }
}

struct ContactRow: View {
    let contact: Contact

    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 50, height: 50)

                Text(contact.name.prefix(1).uppercased())
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.blue)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(contact.name)
                    .font(.headline)

                Text(contact.formattedPhone)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                // Viser siste samtale hvis tilgjengelig
                if let lastCall = contact.lastCall {
                    Text("Sist: \(lastCall.relativeDateString)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            // Viser antall ventende oppfølginger
            if contact.pendingFollowUps > 0 {
                Text("\(contact.pendingFollowUps)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red)
                    .clipShape(Capsule())
            }
        }
        .padding(.vertical, 4)
    }
}

struct AddContactView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var phoneNumber = ""
    @State private var email = ""
    @State private var notes = ""

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !phoneNumber.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Kontaktinfo") {
                    TextField("Navn", text: $name)
                        .textContentType(.name)

                    TextField("Telefonnummer", text: $phoneNumber)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)

                    TextField("E-post (valgfritt)", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                }

                Section("Notater") {
                    TextField("Legg til notater...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Ny kontakt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lagre") {
                        saveContact()
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private func saveContact() {
        let contact = Contact(
            name: name.trimmingCharacters(in: .whitespaces),
            phoneNumber: phoneNumber.trimmingCharacters(in: .whitespaces),
            email: email.isEmpty ? nil : email.trimmingCharacters(in: .whitespaces),
            notes: notes
        )
        modelContext.insert(contact)
        dismiss()
    }
}

#Preview {
    ContactListView()
        .modelContainer(for: Contact.self, inMemory: true)
}
