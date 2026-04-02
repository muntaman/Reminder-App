import Foundation

struct ParsedInput {
    let title: String
    let date: Date
    let note: String?
    let suggestedType: EntryType?
}

struct NaturalLanguageParser {
    private let dateDetector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)

    func parse(_ transcript: String, preferredType: EntryType) -> ParsedInput {
        let cleaned = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            return ParsedInput(title: "", date: .now, note: "Speak a short sentence with a task and time.", suggestedType: nil)
        }

        let lowered = cleaned.lowercased()
        let inferredType: EntryType? = lowered.contains("remind me") || lowered.contains("remember to") ? .reminder : nil
        let detectedDate = detectedDate(in: cleaned) ?? fallbackDate(from: lowered) ?? .now
        let title = cleanedTitle(from: cleaned, lowered: lowered)
        let note = buildNote(from: transcript, title: title, date: detectedDate)

        return ParsedInput(
            title: title.isEmpty ? cleaned : title,
            date: detectedDate,
            note: note,
            suggestedType: inferredType ?? preferredType
        )
    }

    private func detectedDate(in text: String) -> Date? {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return dateDetector?.matches(in: text, options: [], range: range).first?.date
    }

    private func fallbackDate(from lowered: String) -> Date? {
        let now = Date()
        let calendar = Calendar.current

        if lowered.contains("tomorrow") {
            return calendar.date(byAdding: .day, value: 1, to: now)
        }

        if lowered.contains("tonight"), let tonight = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: now) {
            return tonight
        }

        return nil
    }

    private func cleanedTitle(from original: String, lowered: String) -> String {
        var working = original
        let leadIns = [
            "remind me to ",
            "remember to ",
            "remember ",
            "schedule ",
            "add ",
            "create "
        ]

        for prefix in leadIns where lowered.hasPrefix(prefix) {
            working = String(working.dropFirst(prefix.count))
            break
        }

        if let dateRange = firstDateRange(in: working) {
            working.removeSubrange(dateRange)
        }

        let separators = [" tomorrow", " tonight", " next", " at ", " on "]
        for separator in separators {
            if let range = working.range(of: separator, options: [.caseInsensitive, .backwards]) {
                let candidate = working[..<range.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
                if candidate.count >= 3 {
                    working = String(candidate)
                    break
                }
            }
        }

        return working
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
    }

    private func firstDateRange(in text: String) -> Range<String.Index>? {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = dateDetector?.matches(in: text, options: [], range: range).first,
              let matchRange = Range(match.range, in: text) else {
            return nil
        }
        return matchRange
    }

    private func buildNote(from transcript: String, title: String, date: Date) -> String? {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        if title.caseInsensitiveCompare(transcript) == .orderedSame {
            return "The date and task may need a quick manual check before saving."
        }

        return "Parsed date: \(formatter.string(from: date)). Edit anything before saving if needed."
    }
}
