import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentPage = 0

    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                OnboardingPage(
                    title: "Velkommen til Context Call",
                    subtitle: "Aldri mer uforbredt på en samtale",
                    icon: "phone.badge.checkmark",
                    color: .blue
                )
                .tag(0)

                OnboardingPage(
                    title: "Instant kontekst",
                    subtitle: "Se siste samtale, notater og oppfølginger før du svarer",
                    icon: "rectangle.stack",
                    color: .green
                )
                .tag(1)

                OnboardingPage(
                    title: "Smarte påminnelser",
                    subtitle: "Appen husker løfter og avtaler fra samtalene dine",
                    icon: "bell.badge",
                    color: .orange
                )
                .tag(2)

                PermissionsPage(isPresented: $isPresented)
                    .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            if currentPage < 3 {
                Button {
                    withAnimation {
                        currentPage += 1
                    }
                } label: {
                    Text("Neste")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
        }
        .background(Color(.systemBackground))
    }
}

struct OnboardingPage: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: icon)
                .font(.system(size: 80))
                .foregroundStyle(color)
                .padding(.bottom, 20)

            Text(title)
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
        .padding()
    }
}

struct PermissionsPage: View {
    @Binding var isPresented: Bool
    @State private var contactsGranted = false
    @State private var speechGranted = false
    @State private var notificationsGranted = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "lock.shield")
                .font(.system(size: 60))
                .foregroundStyle(.blue)

            Text("Personvern & tillatelser")
                .font(.title)
                .fontWeight(.bold)

            Text("For at appen skal fungere trenger vi noen tillatelser. All data lagres lokalt på din enhet.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(spacing: 16) {
                PermissionRow(
                    title: "Kontakter",
                    description: "For å vise kontekst ved innkommende samtaler",
                    icon: "person.2",
                    isGranted: contactsGranted
                ) {
                    // Request contacts permission
                    requestContactsPermission()
                }

                PermissionRow(
                    title: "Talegjenkjenning",
                    description: "For å transkribere samtaler",
                    icon: "waveform",
                    isGranted: speechGranted
                ) {
                    // Request speech permission
                    requestSpeechPermission()
                }

                PermissionRow(
                    title: "Varsler",
                    description: "For oppfølgingspåminnelser",
                    icon: "bell",
                    isGranted: notificationsGranted
                ) {
                    // Request notification permission
                    requestNotificationPermission()
                }
            }
            .padding(.horizontal)

            Spacer()

            Button {
                completeOnboarding()
            } label: {
                Text("Kom i gang")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .padding()
    }

    private func requestContactsPermission() {
        // Implementeres i ContactsService
        contactsGranted = true
    }

    private func requestSpeechPermission() {
        // Implementeres i SpeechRecognitionService
        speechGranted = true
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                notificationsGranted = granted
            }
        }
    }

    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        isPresented = false
    }
}

struct PermissionRow: View {
    let title: String
    let description: String
    let icon: String
    let isGranted: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isGranted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Tillat") {
                    action()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

import UserNotifications

#Preview {
    OnboardingView(isPresented: .constant(true))
}
