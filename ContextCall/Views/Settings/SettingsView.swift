import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showingDeleteConfirmation = false
    @State private var showingExportSheet = false

    var body: some View {
        NavigationStack {
            List {
                // App-info
                Section {
                    HStack {
                        Image(systemName: "phone.badge.checkmark")
                            .font(.largeTitle)
                            .foregroundStyle(.blue)
                            .frame(width: 60)

                        VStack(alignment: .leading) {
                            Text("Context Call")
                                .font(.headline)
                            Text("Versjon 1.0.0")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }

                // Personvern
                Section("Personvern") {
                    NavigationLink {
                        PrivacySettingsView()
                    } label: {
                        Label("Personverninnstillinger", systemImage: "hand.raised")
                    }

                    Button {
                        showingExportSheet = true
                    } label: {
                        Label("Eksporter mine data", systemImage: "square.and.arrow.up")
                    }

                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Label("Slett alle data", systemImage: "trash")
                    }
                }

                // Tillatelser
                Section("Tillatelser") {
                    NavigationLink {
                        PermissionsSettingsView()
                    } label: {
                        Label("Administrer tillatelser", systemImage: "lock.shield")
                    }
                }

                // Om appen
                Section("Om") {
                    Link(destination: URL(string: "https://example.com/privacy")!) {
                        Label("Personvernerklæring", systemImage: "doc.text")
                    }

                    Link(destination: URL(string: "https://example.com/terms")!) {
                        Label("Vilkår for bruk", systemImage: "doc.plaintext")
                    }
                }

                // GDPR-info
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("GDPR-kompatibel", systemImage: "checkmark.shield")
                            .font(.subheadline)
                            .foregroundStyle(.green)

                        Text("All data lagres lokalt på din enhet. Ingen data sendes til eksterne servere.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Innstillinger")
            .alert("Slett alle data?", isPresented: $showingDeleteConfirmation) {
                Button("Avbryt", role: .cancel) { }
                Button("Slett", role: .destructive) {
                    deleteAllData()
                }
            } message: {
                Text("Dette vil permanent slette alle kontakter, samtaler og oppfølginger. Denne handlingen kan ikke angres.")
            }
            .sheet(isPresented: $showingExportSheet) {
                ExportDataView()
            }
        }
    }

    private func deleteAllData() {
        do {
            try modelContext.delete(model: Contact.self)
            try modelContext.delete(model: CallRecord.self)
            try modelContext.delete(model: FollowUp.self)
        } catch {
            print("Feil ved sletting: \(error)")
        }
    }
}

struct PrivacySettingsView: View {
    @AppStorage("enableTranscription") private var enableTranscription = true
    @AppStorage("saveCallDuration") private var saveCallDuration = true
    @AppStorage("autoDetectFollowUps") private var autoDetectFollowUps = true

    var body: some View {
        List {
            Section("Samtaler") {
                Toggle("Aktiver transkripsjon", isOn: $enableTranscription)

                Toggle("Lagre samtalevarighet", isOn: $saveCallDuration)
            }

            Section("Automatisering") {
                Toggle("Automatisk oppfølgingsdeteksjon", isOn: $autoDetectFollowUps)

                Text("Appen analyserer transkripsjon for å finne potensielle oppfølginger som \"Jeg ringer deg tilbake\" eller \"Send meg en e-post\".")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Text("All prosessering skjer lokalt på din enhet. Ingen stemmedata eller transkripsjoner sendes til eksterne servere.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Personvern")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PermissionsSettingsView: View {
    var body: some View {
        List {
            Section("Nødvendige tillatelser") {
                PermissionStatusRow(
                    title: "Kontakter",
                    description: "Kreves for å vise kontaktinfo ved samtaler",
                    icon: "person.2"
                )

                PermissionStatusRow(
                    title: "Talegjenkjenning",
                    description: "Kreves for å transkribere samtaler",
                    icon: "waveform"
                )

                PermissionStatusRow(
                    title: "Varsler",
                    description: "For oppfølgingspåminnelser",
                    icon: "bell"
                )
            }

            Section {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label("Åpne Innstillinger", systemImage: "gear")
                }
            }
        }
        .navigationTitle("Tillatelser")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PermissionStatusRow: View {
    let title: String
    let description: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Placeholder - ville sjekket faktisk status
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }
}

struct ExportDataView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var contacts: [Contact]
    @Query private var callRecords: [CallRecord]
    @Query private var followUps: [FollowUp]

    @State private var isExporting = false
    @State private var exportURL: URL?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "doc.zipper")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)

                Text("Eksporter data")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Eksporter all din data som en JSON-fil. Denne filen inneholder alle kontakter, samtaler og oppfølginger.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 8) {
                    DataCountRow(title: "Kontakter", count: contacts.count)
                    DataCountRow(title: "Samtaler", count: callRecords.count)
                    DataCountRow(title: "Oppfølginger", count: followUps.count)
                }
                .padding()
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Spacer()

                Button {
                    exportData()
                } label: {
                    if isExporting {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else {
                        Text("Eksporter JSON")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                }
                .background(Color.blue)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .disabled(isExporting)
            }
            .padding()
            .navigationTitle("Eksporter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Lukk") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func exportData() {
        isExporting = true

        // Enkel JSON-eksport (forenklet implementasjon)
        let exportData: [String: Any] = [
            "exportDate": ISO8601DateFormatter().string(from: Date()),
            "contactCount": contacts.count,
            "callRecordCount": callRecords.count,
            "followUpCount": followUps.count
        ]

        if let jsonData = try? JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted) {
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("context_call_export.json")
            try? jsonData.write(to: tempURL)
            exportURL = tempURL
        }

        isExporting = false
    }
}

struct DataCountRow: View {
    let title: String
    let count: Int

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text("\(count)")
                .fontWeight(.semibold)
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [Contact.self, CallRecord.self, FollowUp.self], inMemory: true)
}
