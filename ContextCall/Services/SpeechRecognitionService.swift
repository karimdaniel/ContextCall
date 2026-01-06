import Foundation
import Speech
import AVFoundation

/// Service for tale-til-tekst transkripsjon
/// Bruker Apple's Speech Framework for on-device prosessering
@Observable
class SpeechRecognitionService: NSObject {
    static let shared = SpeechRecognitionService()

    // Status
    var isAuthorized: Bool = false
    var isRecording: Bool = false
    var currentTranscript: String = ""
    var error: String?

    // Internt
    private let speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    private override init() {
        // Bruk norsk språk for gjenkjenning
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "nb-NO"))
        super.init()
    }

    // MARK: - Autorisasjon

    /// Be om tillatelse til talegjenkjenning
    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                DispatchQueue.main.async {
                    switch status {
                    case .authorized:
                        self.isAuthorized = true
                        self.error = nil
                    case .denied:
                        self.isAuthorized = false
                        self.error = "Talegjenkjenning ble avslått. Aktiver i Innstillinger."
                    case .restricted:
                        self.isAuthorized = false
                        self.error = "Talegjenkjenning er begrenset på denne enheten."
                    case .notDetermined:
                        self.isAuthorized = false
                        self.error = nil
                    @unknown default:
                        self.isAuthorized = false
                    }
                    continuation.resume(returning: self.isAuthorized)
                }
            }
        }
    }

    /// Sjekk gjeldende autorisasjonsstatus
    func checkAuthorizationStatus() -> SFSpeechRecognizerAuthorizationStatus {
        return SFSpeechRecognizer.authorizationStatus()
    }

    // MARK: - Opptak og transkripsjon

    /// Start opptak og transkripsjon
    func startRecording() throws {
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            throw SpeechError.recognizerUnavailable
        }

        guard isAuthorized else {
            throw SpeechError.notAuthorized
        }

        // Stopp eventuelt pågående opptak
        if isRecording {
            stopRecording()
        }

        // Konfigurer audio session
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        // Opprett recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw SpeechError.requestCreationFailed
        }

        // Aktiver on-device gjenkjenning hvis tilgjengelig
        if #available(iOS 13, *) {
            recognitionRequest.requiresOnDeviceRecognition = speechRecognizer.supportsOnDeviceRecognition
        }

        recognitionRequest.shouldReportPartialResults = true

        // Start recognition task
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                // Oppdater transkripsjon
                DispatchQueue.main.async {
                    self.currentTranscript = result.bestTranscription.formattedString
                }

                // Hvis final result
                if result.isFinal {
                    self.stopRecording()
                }
            }

            if let error = error {
                DispatchQueue.main.async {
                    self.error = error.localizedDescription
                }
                self.stopRecording()
            }
        }

        // Sett opp audio input
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        isRecording = true
        currentTranscript = ""
        error = nil

        print("SpeechRecognitionService: Opptak startet")
    }

    /// Stopp opptak og transkripsjon
    func stopRecording() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)

        recognitionRequest?.endAudio()
        recognitionRequest = nil

        recognitionTask?.cancel()
        recognitionTask = nil

        isRecording = false

        print("SpeechRecognitionService: Opptak stoppet")
    }

    /// Hent endelig transkripsjon
    func getFinalTranscript() -> String {
        return currentTranscript
    }

    // MARK: - Analyse

    /// Analyser transkripsjon for å finne potensielle oppfølginger
    func detectFollowUps(in transcript: String) -> [String] {
        var followUps: [String] = []

        // Norske oppfølgings-fraser
        let patterns = [
            "jeg ringer deg",
            "jeg sender",
            "jeg skal sende",
            "vi snakkes",
            "jeg tar kontakt",
            "jeg kommer tilbake",
            "jeg følger opp",
            "jeg sjekker",
            "jeg undersøker",
            "neste uke",
            "i morgen",
            "på mandag",
            "på tirsdag",
            "på onsdag",
            "på torsdag",
            "på fredag"
        ]

        let lowercasedTranscript = transcript.lowercased()

        for pattern in patterns {
            if lowercasedTranscript.contains(pattern) {
                // Finn setningen som inneholder mønsteret
                let sentences = transcript.components(separatedBy: CharacterSet(charactersIn: ".!?"))
                for sentence in sentences {
                    if sentence.lowercased().contains(pattern) {
                        let trimmed = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty && !followUps.contains(trimmed) {
                            followUps.append(trimmed)
                        }
                    }
                }
            }
        }

        return followUps
    }

    /// Ekstraher nøkkelord fra transkripsjon
    func extractKeywords(from transcript: String) -> [String] {
        // Enkel nøkkelord-ekstraksjon
        // I en fullversjon ville vi brukt NaturalLanguage framework

        let stopWords = Set([
            "og", "eller", "men", "så", "da", "hvis", "at", "som", "med",
            "for", "på", "i", "til", "fra", "av", "om", "er", "var", "har",
            "det", "den", "de", "vi", "du", "jeg", "hun", "han", "dette",
            "en", "et", "ikke", "kan", "skal", "vil", "bare", "også"
        ])

        let words = transcript
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 3 && !stopWords.contains($0) }

        // Tell forekomster
        var wordCounts: [String: Int] = [:]
        for word in words {
            wordCounts[word, default: 0] += 1
        }

        // Returner topp 5 mest brukte ord
        return wordCounts
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { $0.key }
    }
}

// MARK: - Errors
enum SpeechError: LocalizedError {
    case recognizerUnavailable
    case notAuthorized
    case requestCreationFailed

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "Talegjenkjenning er ikke tilgjengelig på denne enheten."
        case .notAuthorized:
            return "Talegjenkjenning er ikke autorisert. Aktiver i Innstillinger."
        case .requestCreationFailed:
            return "Kunne ikke opprette gjenkjenningsforespørsel."
        }
    }
}
