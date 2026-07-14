//
//  SummarizationManager.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation
import Combine

class SummarizationManager: ObservableObject {
    @Published var isSummarizing = false
    @Published var useAI = true
    @Published var selectedProvider: AIProvider = .gemini
    @Published var summarySource: SummarySource = .ai
    
    private let openAIService = OpenAIService()
    private let geminiService = GeminiAIService()
    private let appleAIService = AppleAIService()
    private let storageManager = StorageManager.shared
    
    init() {
        loadSettings()
        print("🤖 SummarizationManager initialized with Gemini as default AI provider")
    }
    
    enum AIProvider: String, CaseIterable {
        case openai = "OpenAI ChatGPT"
        case gemini = "Google Gemini"
        case appleLocal = "Apple Local AI"
        
        var icon: String {
            switch self {
            case .openai: return "brain"
            case .gemini: return "sparkles"
            case .appleLocal: return "apple.logo"
            }
        }
        
        var description: String {
            switch self {
            case .openai: return "Most powerful, requires API key"
            case .gemini: return "Free tier available, good quality"
            case .appleLocal: return "100% local, no internet needed"
            }
        }
        
        var isAPIRequired: Bool {
            switch self {
            case .openai, .gemini: return true
            case .appleLocal: return false
            }
        }
    }
    
    enum SummarySource {
        case ai
        case basic
        case fallback
    }
    
    func generateSummary(from transcript: String, completion: @escaping (MeetingSummary?) -> Void) {
        guard !transcript.isEmpty else {
            completion(nil)
            return
        }
        
        isSummarizing = true
        summarySource = .ai
        
        if useAI {
            // Try AI-powered summarization with selected provider
            print("🤖 Attempting AI-powered summarization with \(selectedProvider.rawValue)...")
            
            let aiService: AnyObject
            switch selectedProvider {
            case .openai:
                aiService = openAIService
            case .gemini:
                aiService = geminiService
            case .appleLocal:
                aiService = appleAIService
            }
            
            // Call the appropriate service
            switch selectedProvider {
            case .openai:
                openAIService.generateMeetingSummary(from: transcript) { [weak self] result in
                    self?.handleAIResult(result: result, provider: .openai, transcript: transcript, completion: completion)
                }
            case .gemini:
                geminiService.generateMeetingSummary(from: transcript) { [weak self] result in
                    self?.handleAIResult(result: result, provider: .gemini, transcript: transcript, completion: completion)
                }
            case .appleLocal:
                appleAIService.generateMeetingSummary(from: transcript) { [weak self] result in
                    self?.handleAIResult(result: result, provider: .appleLocal, transcript: transcript, completion: completion)
                }
            }
        } else {
            // Use basic summarization
            print("🔧 Using basic summarization (AI disabled)")
            summarySource = .basic
            generateBasicSummary(from: transcript, completion: completion)
        }
    }
    
    func toggleAI() {
        useAI.toggle()
        saveSettings()
        print("🤖 AI summarization \(useAI ? "enabled" : "disabled")")
    }
    
    func setAIProvider(_ provider: AIProvider) {
        selectedProvider = provider
        saveSettings()
        print("🔄 AI provider switched to \(provider.rawValue)")
    }
    
    // MARK: - Settings Persistence
    
    private func loadSettings() {
        if let settings = storageManager.loadAppSettings() {
            if let provider = AIProvider.allCases.first(where: { $0.rawValue == settings.selectedAIProvider }) {
                selectedProvider = provider
            }
            useAI = settings.useAI
            print("⚙️ Loaded saved AI settings: \(selectedProvider.rawValue), AI enabled: \(useAI)")
        } else {
            // First launch - save default settings
            saveSettings()
            print("⚙️ First launch - using default settings with Gemini AI")
        }
    }
    
    private func saveSettings() {
        let settings = AppSettings(
            selectedAIProvider: selectedProvider.rawValue,
            useAI: useAI,
            openAIAPIKey: UserDefaults.standard.string(forKey: "OpenAI_API_Key"),
            geminiAPIKey: UserDefaults.standard.string(forKey: "Gemini_API_Key"),
            autoSummarize: true,
            keepAudioFiles: true,
            maxStoredMeetings: 100
        )
        storageManager.saveAppSettings(settings)
    }
    
    private func handleAIResult(result: Result<MeetingSummary, Error>, provider: AIProvider, transcript: String, completion: @escaping (MeetingSummary?) -> Void) {
        DispatchQueue.main.async { [weak self] in
            switch result {
            case .success(let aiSummary):
                print("✅ \(provider.rawValue) summarization successful")
                self?.summarySource = .ai
                self?.isSummarizing = false
                completion(aiSummary)
                
            case .failure(let error):
                print("❌ \(provider.rawValue) summarization failed: \(error.localizedDescription)")
                
                // For Apple Local AI, don't fall back since it should always work
                if provider == .appleLocal {
                    self?.isSummarizing = false
                    completion(nil)
                    return
                }
                
                // For API-based services, try fallback strategies
                self?.handleAIFailure(provider: provider, transcript: transcript, completion: completion)
            }
        }
    }
    
    private func handleAIFailure(provider: AIProvider, transcript: String, completion: @escaping (MeetingSummary?) -> Void) {
        print("🔄 Handling \(provider.rawValue) failure...")
        
        // Try Apple Local AI as fallback for API failures
        if provider != .appleLocal {
            print("🍎 Falling back to Apple Local AI...")
            appleAIService.generateMeetingSummary(from: transcript) { [weak self] result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let fallbackSummary):
                        print("✅ Apple AI fallback successful")
                        self?.summarySource = .fallback
                        self?.isSummarizing = false
                        completion(fallbackSummary)
                        
                    case .failure(let fallbackError):
                        print("❌ Apple AI fallback failed: \(fallbackError.localizedDescription)")
                        print("🔄 Using basic summarization as final fallback...")
                        self?.summarySource = .fallback
                        self?.generateBasicSummary(from: transcript, completion: completion)
                    }
                }
            }
        } else {
            // If Apple AI fails, go to basic
            print("🔧 Using basic summarization as fallback...")
            summarySource = .fallback
            generateBasicSummary(from: transcript, completion: completion)
        }
    }
    
    private func generateBasicSummary(from transcript: String, completion: @escaping (MeetingSummary?) -> Void) {
        DispatchQueue.global(qos: .background).async { [weak self] in
            let summary = self?.createStructuredSummary(from: transcript)
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self?.isSummarizing = false
                completion(summary)
            }
        }
    }
    
    private func createStructuredSummary(from transcript: String) -> MeetingSummary {
        let words = transcript.split(separator: " ")
        let wordCount = words.count
        let estimatedDuration = max(1, wordCount / 150) // Approximate speaking duration
        
        let sentences = transcript.components(separatedBy: ". ")
        let keyTopics = extractKeyTopics(from: sentences)
        let actionItems = extractActionItems(from: sentences)
        let decisions = extractDecisions(from: sentences)
        let participants = extractParticipants(from: transcript)
        let nextSteps = extractNextSteps(from: sentences)
        let sentiment = analyzeSentiment(from: transcript)
        
        let overview = createOverview(from: transcript, wordCount: wordCount, duration: estimatedDuration)
        
        return MeetingSummary(
            overview: overview,
            keyTopics: keyTopics,
            actionItems: actionItems,
            decisions: decisions,
            participants: participants,
            nextSteps: nextSteps,
            wordCount: wordCount,
            estimatedDuration: estimatedDuration,
            sentiment: sentiment
        )
    }
    
    private func createOverview(from transcript: String, wordCount: Int, duration: Int) -> String {
        let sentences = transcript.components(separatedBy: ". ")
        
        // Take the first few sentences as overview, or create a generic one
        if sentences.count >= 3 {
            let overview = sentences.prefix(3).joined(separator: ". ").trimmingCharacters(in: .whitespacesAndNewlines)
            return overview.isEmpty ? "This meeting covered various topics and discussions." : overview + "."
        } else {
            return "This \(duration)-minute meeting involved discussions covering key business topics and decision-making processes."
        }
    }
    
    private func extractKeyTopics(from sentences: [String]) -> [String] {
        let commonWords = Set(["the", "and", "or", "but", "in", "on", "at", "to", "for", "of", "with", "by", "a", "an", "is", "are", "was", "were", "will", "would", "could", "should", "this", "that", "these", "those", "i", "you", "he", "she", "it", "we", "they", "me", "him", "her", "us", "them", "about", "also", "just", "can", "like", "have", "has", "been", "said", "say", "think", "know", "going", "need", "want", "make", "get", "see", "come", "time"])
        
        var topicWords: [String: Int] = [:]
        
        for sentence in sentences {
            let words = sentence.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { !$0.isEmpty && !commonWords.contains($0) && $0.count > 3 }
            
            for word in words {
                topicWords[word.capitalized] = (topicWords[word.capitalized] ?? 0) + 1
            }
        }
        
        // Get top topics by frequency
        let sortedTopics = topicWords.sorted { $0.value > $1.value }
        return Array(sortedTopics.prefix(6).map { $0.key })
    }
    
    private func extractActionItems(from sentences: [String]) -> [MeetingSummary.ActionItem] {
        var actionItems: [MeetingSummary.ActionItem] = []
        let actionKeywords = ["need to", "should", "must", "action", "task", "todo", "assign", "responsible", "follow up", "complete", "finish"]
        
        for sentence in sentences {
            let lowercased = sentence.lowercased()
            if actionKeywords.contains(where: { lowercased.contains($0) }) {
                let priority: MeetingSummary.ActionItem.Priority = {
                    if lowercased.contains("urgent") || lowercased.contains("asap") || lowercased.contains("immediately") {
                        return .high
                    } else if lowercased.contains("soon") || lowercased.contains("priority") {
                        return .medium
                    } else {
                        return .low
                    }
                }()
                
                let assignee: String? = {
                    // Simple pattern matching for assignees
                    if lowercased.contains("john") { return "John" }
                    if lowercased.contains("sarah") { return "Sarah" }
                    if lowercased.contains("mike") { return "Mike" }
                    if lowercased.contains("team") { return "Team" }
                    return nil
                }()
                
                let cleanedTask = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleanedTask.isEmpty && cleanedTask.count > 10 {
                    actionItems.append(MeetingSummary.ActionItem(
                        task: cleanedTask,
                        assignee: assignee,
                        priority: priority
                    ))
                }
            }
        }
        
        // Limit to top 5 action items
        return Array(actionItems.prefix(5))
    }
    
    private func extractDecisions(from sentences: [String]) -> [String] {
        var decisions: [String] = []
        let decisionKeywords = ["decided", "agreed", "concluded", "resolved", "determined", "approved", "final decision", "we will"]
        
        for sentence in sentences {
            let lowercased = sentence.lowercased()
            if decisionKeywords.contains(where: { lowercased.contains($0) }) {
                let cleanedDecision = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleanedDecision.isEmpty {
                    decisions.append(cleanedDecision)
                }
            }
        }
        
        return Array(decisions.prefix(4))
    }
    
    private func extractParticipants(from transcript: String) -> [String] {
        // Simple pattern matching for common names
        let namePatterns = ["John", "Sarah", "Mike", "Emily", "David", "Lisa", "Alex", "Maria", "Chris", "Anna"]
        var participants: Set<String> = []
        
        let lowercased = transcript.lowercased()
        for name in namePatterns {
            if lowercased.contains(name.lowercased()) {
                participants.insert(name)
            }
        }
        
        // Add generic participants if none found
        if participants.isEmpty {
            participants.insert("Meeting Participants")
        }
        
        return Array(participants.sorted())
    }
    
    private func extractNextSteps(from sentences: [String]) -> [String] {
        var nextSteps: [String] = []
        let nextStepKeywords = ["next", "following", "upcoming", "future", "plan", "schedule", "will do", "going forward"]
        
        for sentence in sentences {
            let lowercased = sentence.lowercased()
            if nextStepKeywords.contains(where: { lowercased.contains($0) }) {
                let cleanedStep = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleanedStep.isEmpty {
                    nextSteps.append(cleanedStep)
                }
            }
        }
        
        return Array(nextSteps.prefix(4))
    }
    
    private func analyzeSentiment(from transcript: String) -> MeetingSummary.SentimentAnalysis {
        let positiveWords = ["good", "great", "excellent", "positive", "success", "happy", "pleased", "satisfied", "love", "like", "amazing", "wonderful", "fantastic", "perfect"]
        let negativeWords = ["bad", "terrible", "awful", "negative", "problem", "issue", "concern", "worried", "disappointed", "hate", "dislike", "difficult", "challenging", "frustrating"]
        
        let words = transcript.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
        
        let positiveCount = words.filter { positiveWords.contains($0) }.count
        let negativeCount = words.filter { negativeWords.contains($0) }.count
        
        let sentiment: MeetingSummary.SentimentAnalysis.Sentiment
        let confidence: Double
        
        if positiveCount > negativeCount {
            sentiment = .positive
            confidence = min(0.9, 0.5 + Double(positiveCount - negativeCount) / Double(words.count) * 10)
        } else if negativeCount > positiveCount {
            sentiment = .negative
            confidence = min(0.9, 0.5 + Double(negativeCount - positiveCount) / Double(words.count) * 10)
        } else {
            sentiment = .neutral
            confidence = 0.6
        }
        
        return MeetingSummary.SentimentAnalysis(overall: sentiment, confidence: confidence)
    }
}
