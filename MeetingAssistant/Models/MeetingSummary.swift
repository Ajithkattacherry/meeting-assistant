//
//  MeetingSummary.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation

struct MeetingSummary: Codable {
    let overview: String
    let keyTopics: [String]
    let actionItems: [ActionItem]
    let decisions: [String]
    let participants: [String]
    let nextSteps: [String]
    let wordCount: Int
    let estimatedDuration: Int // in minutes
    let sentiment: SentimentAnalysis
    
    struct ActionItem: Codable, Identifiable {
        let id = UUID()
        let task: String
        let assignee: String?
        let priority: Priority
        
        enum Priority: String, Codable, CaseIterable {
            case high = "High"
            case medium = "Medium"
            case low = "Low"
            
            var color: String {
                switch self {
                case .high: return "red"
                case .medium: return "orange"
                case .low: return "green"
                }
            }
            
            var icon: String {
                switch self {
                case .high: return "exclamationmark.triangle.fill"
                case .medium: return "exclamationmark.circle.fill"
                case .low: return "checkmark.circle.fill"
                }
            }
        }
    }
    
    struct SentimentAnalysis: Codable {
        let overall: Sentiment
        let confidence: Double
        
        enum Sentiment: String, Codable {
            case positive = "Positive"
            case neutral = "Neutral"
            case negative = "Negative"
            
            var color: String {
                switch self {
                case .positive: return "green"
                case .neutral: return "blue"
                case .negative: return "red"
                }
            }
            
            var icon: String {
                switch self {
                case .positive: return "face.smiling"
                case .neutral: return "face.dashed"
                case .negative: return "face.dashed.fill"
                }
            }
        }
    }
}

// Update Meeting model to include structured summary
extension Meeting {
    var structuredSummary: MeetingSummary? {
        get {
            guard let summaryData = summary?.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(MeetingSummary.self, from: summaryData)
        }
        set {
            if let newValue = newValue {
                let encoder = JSONEncoder()
                encoder.outputFormatting = .prettyPrinted
                if let data = try? encoder.encode(newValue),
                   let jsonString = String(data: data, encoding: .utf8) {
                    summary = jsonString
                }
            } else {
                summary = nil
            }
        }
    }
    
    // Legacy text summary for backwards compatibility
    var legacyTextSummary: String? {
        if let structured = structuredSummary {
            return createLegacyTextFromStructured(structured)
        }
        return summary
    }
    
    private func createLegacyTextFromStructured(_ structured: MeetingSummary) -> String {
        var text = "Meeting Summary:\n\n"
        text += "📊 Overview:\n\(structured.overview)\n\n"
        
        if !structured.keyTopics.isEmpty {
            text += "🔑 Key Topics:\n"
            for topic in structured.keyTopics {
                text += "• \(topic)\n"
            }
            text += "\n"
        }
        
        if !structured.decisions.isEmpty {
            text += "✅ Decisions Made:\n"
            for decision in structured.decisions {
                text += "• \(decision)\n"
            }
            text += "\n"
        }
        
        if !structured.actionItems.isEmpty {
            text += "📋 Action Items:\n"
            for item in structured.actionItems {
                text += "• \(item.task)"
                if let assignee = item.assignee {
                    text += " (Assigned to: \(assignee))"
                }
                text += " - Priority: \(item.priority.rawValue)\n"
            }
            text += "\n"
        }
        
        if !structured.nextSteps.isEmpty {
            text += "🚀 Next Steps:\n"
            for step in structured.nextSteps {
                text += "• \(step)\n"
            }
        }
        
        return text
    }
}
