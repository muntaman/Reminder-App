import EventKit
import Foundation

enum EventStoreError: LocalizedError {
    case noCalendarAvailable
    case noReminderListAvailable

    var errorDescription: String? {
        switch self {
        case .noCalendarAvailable:
            return "No writable calendar was found."
        case .noReminderListAvailable:
            return "No writable reminders list was found."
        }
    }
}

actor EventStoreService {
    private let store = EKEventStore()

    func saveEvent(title: String, date: Date) async throws {
        try await requestEventAccessIfNeeded()

        guard let calendar = store.defaultCalendarForNewEvents else {
            throw EventStoreError.noCalendarAvailable
        }

        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = title
        event.startDate = date
        event.endDate = Calendar.current.date(byAdding: .hour, value: 1, to: date) ?? date.addingTimeInterval(3600)
        event.notes = "Created by VoiceReminderMVP"

        try store.save(event, span: .thisEvent)
    }

    func saveReminder(title: String, date: Date) async throws {
        try await requestReminderAccessIfNeeded()

        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.calendar = try preferredReminderCalendar()
        reminder.dueDateComponents = Calendar.current.dateComponents(in: .current, from: date)
        reminder.notes = "Created by VoiceReminderMVP"

        try store.save(reminder, commit: true)
    }

    private func preferredReminderCalendar() throws -> EKCalendar {
        if let calendar = store.calendars(for: .reminder).first(where: \.allowsContentModifications) {
            return calendar
        }
        throw EventStoreError.noReminderListAvailable
    }

    private func requestEventAccessIfNeeded() async throws {
        if #available(iOS 17.0, *) {
            try await store.requestFullAccessToEvents()
        } else {
            try await withCheckedThrowingContinuation { continuation in
                store.requestAccess(to: .event) { granted, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if granted {
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: EKError(.notAuthorized))
                    }
                }
            }
        }
    }

    private func requestReminderAccessIfNeeded() async throws {
        if #available(iOS 17.0, *) {
            try await store.requestFullAccessToReminders()
        } else {
            try await withCheckedThrowingContinuation { continuation in
                store.requestAccess(to: .reminder) { granted, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if granted {
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: EKError(.notAuthorized))
                    }
                }
            }
        }
    }
}
