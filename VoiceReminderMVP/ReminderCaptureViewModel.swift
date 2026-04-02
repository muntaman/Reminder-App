import Foundation
import SwiftUI

enum EntryType: String, CaseIterable, Identifiable {
    case calendarEvent
    case reminder

    var id: String { rawValue }

    var title: String {
        switch self {
        case .calendarEvent:
            return "Event"
        case .reminder:
            return "Reminder"
        }
    }
}

@MainActor
final class ReminderCaptureViewModel: ObservableObject {
    @Published var selectedType: EntryType = .calendarEvent
    @Published var transcript = ""
    @Published var title = ""
    @Published var scheduledDate: Date = .now
    @Published var parseNote: String?
    @Published var isRecording = false
    @Published var showAlert = false
    @Published var alertMessage = ""

    private let speechService = SpeechRecognizerService()
    private let parser = NaturalLanguageParser()
    private let eventStoreService = EventStoreService()

    var transcriptDisplayText: String {
        transcript.isEmpty ? "Say something like “Remember to go to the gym tomorrow at 7”" : transcript
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func prepare() async {
        do {
            try await speechService.requestPermissions()
        } catch {
            show(message: error.localizedDescription)
        }
    }

    func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    func save() async {
        do {
            switch selectedType {
            case .calendarEvent:
                try await eventStoreService.saveEvent(title: title, date: scheduledDate)
                show(message: "Calendar event saved.")
            case .reminder:
                try await eventStoreService.saveReminder(title: title, date: scheduledDate)
                show(message: "Reminder saved.")
            }
        } catch {
            show(message: error.localizedDescription)
        }
    }

    private func startRecording() {
        do {
            try speechService.startRecording(
                onTranscript: { [weak self] text in
                    guard let self else { return }
                    transcript = text
                    applyParsedResult(for: text)
                },
                onFinish: { [weak self] finalText in
                    guard let self else { return }
                    transcript = finalText
                    applyParsedResult(for: finalText)
                    isRecording = false
                }
            )
            isRecording = true
        } catch {
            show(message: error.localizedDescription)
        }
    }

    private func stopRecording() {
        speechService.stopRecording()
        isRecording = false
        if !transcript.isEmpty {
            applyParsedResult(for: transcript)
        }
    }

    private func applyParsedResult(for transcript: String) {
        let parsed = parser.parse(transcript, preferredType: selectedType)
        if !parsed.title.isEmpty {
            title = parsed.title
        }
        scheduledDate = parsed.date
        parseNote = parsed.note
        if let inferredType = parsed.suggestedType {
            selectedType = inferredType
        }
    }

    private func show(message: String) {
        alertMessage = message
        showAlert = true
    }
}
