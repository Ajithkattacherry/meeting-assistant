//
//  OpenAIService.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation
import Combine

class OpenAIService: ObservableObject {
    private var apiKey: String
    private let baseURL = "https://api.openai.com/v1"
    private let session = URLSession.shared
    
    @Published var isProcessing = false
    @Published var errorMessage: String?
    
    init() {
        // Try to load API key from multiple sources
        if let envKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"], !envKey.isEmpty {
            self.apiKey = envKey
        } else if let savedKey = UserDefaults.standard.string(forKey: "OpenAI_API_Key"), !savedKey.isEmpty {
            self.apiKey = savedKey
            // Set environment variable for consistency
            setenv("OPENAI_API_KEY", savedKey, 1)
        } else {
            self.apiKey = "YOUR_API_KEY_HERE"
        }
        
        print("🤖 OpenAI Service initialized. API key configured: \(apiKey != "YOUR_API_KEY_HERE")")
    }
    
    func updateAPIKey(_ newKey: String) {
        apiKey = newKey
        UserDefaults.standard.set(newKey, forKey: "OpenAI_API_Key")
        setenv("OPENAI_API_KEY", newKey, 1)
        print("🔑 API key updated")
    }
    
    // MARK: - Public Methods
    
    func generateMeetingSummary(from transcript: String, completion: @escaping (Result<MeetingSummary, Error>) -> Void) {
        guard !transcript.isEmpty else {
            completion(.failure(OpenAIError.emptyTranscript))
            return
        }
        
        guard apiKey != "YOUR_API_KEY_HERE" else {
            completion(.failure(OpenAIError.missingAPIKey))
            return
        }
        
        isProcessing = true
        errorMessage = nil
        
        let prompt = createMeetingSummaryPrompt(transcript: transcript)
        
        sendChatCompletionRequest(prompt: prompt) { [weak self] result in
            DispatchQueue.main.async {
                self?.isProcessing = false
                
                switch result {
                case .success(let response):
                    if let summary = self?.parseMeetingSummaryResponse(response) {
                        completion(.success(summary))
                    } else {
                        completion(.failure(OpenAIError.parsingFailed))
                    }
                case .failure(let error):
                    self?.errorMessage = error.localizedDescription
                    completion(.failure(error))
                }
            }
        }
    }
    
    func generateActionItems(from transcript: String, completion: @escaping (Result<[MeetingSummary.ActionItem], Error>) -> Void) {
        guard !transcript.isEmpty else {
            completion(.failure(OpenAIError.emptyTranscript))
            return
        }
        
        let prompt = createActionItemsPrompt(transcript: transcript)
        
        sendChatCompletionRequest(prompt: prompt) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let response):
                    let actionItems = self?.parseActionItemsResponse(response) ?? []
                    completion(.success(actionItems))
                case .failure(let error):
                    completion(.failure(error))
                }
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func sendChatCompletionRequest(prompt: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            completion(.failure(OpenAIError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini", // Cost-effective model, good for summaries
            "messages": [
                [
                    "role": "system",
                    "content": "You are an expert meeting assistant that creates professional, structured meeting summaries. Always respond in a clear, organized format."
                ],
                [
                    "role": "user",
                    "content": prompt
                ]
            ],
            "max_tokens": 1500,
            "temperature": 0.3 // Lower temperature for more consistent, professional responses
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            completion(.failure(error))
            return
        }
        
        session.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(OpenAIError.noData))
                return
            }
            
            do {
                let jsonResponse = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
                
                if let choices = jsonResponse?["choices"] as? [[String: Any]],
                   let firstChoice = choices.first,
                   let message = firstChoice["message"] as? [String: Any],
                   let content = message["content"] as? String {
                    completion(.success(content))
                } else if let error = jsonResponse?["error"] as? [String: Any],
                         let message = error["message"] as? String {
                    completion(.failure(OpenAIError.apiError(message)))
                } else {
                    completion(.failure(OpenAIError.unexpectedResponse))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    // MARK: - Prompt Templates
    
    private func createMeetingSummaryPrompt(transcript: String) -> String {
        return """
        Please analyze the following meeting transcript and create a comprehensive summary in JSON format with the following structure:
        
        {
          "overview": "A 2-3 sentence executive summary of the meeting",
          "keyTopics": ["topic1", "topic2", "topic3"],
          "actionItems": [
            {
              "task": "description of the action item",
              "assignee": "person responsible or null",
              "priority": "high", "medium", or "low"
            }
          ],
          "decisions": ["decision1", "decision2"],
          "participants": ["name1", "name2"],
          "nextSteps": ["step1", "step2"],
          "sentiment": {
            "overall": "positive", "neutral", or "negative",
            "confidence": 0.8
          }
        }
        
        Guidelines:
        - Keep the overview concise but informative
        - Extract only the most important topics (max 6)
        - Identify clear action items with realistic priorities
        - Include only concrete decisions that were made
        - Extract participant names when mentioned
        - List specific next steps or follow-ups
        - Assess the overall meeting tone/sentiment
        
        Meeting Transcript:
        \(transcript)
        
        Please respond with valid JSON only, no additional text.
        """
    }
    
    private func createActionItemsPrompt(transcript: String) -> String {
        return """
        Extract action items from this meeting transcript. Return a JSON array of objects with this format:
        [
          {
            "task": "Clear description of what needs to be done",
            "assignee": "Person responsible (or null if unassigned)",
            "priority": "high|medium|low"
          }
        ]
        
        Look for phrases like:
        - "needs to", "should", "must", "will do"
        - "action item", "follow up", "next step"
        - "assigned to", "responsible for"
        - "by [date]", "urgent", "priority"
        
        Transcript: \(transcript)
        
        Return valid JSON only.
        """
    }
    
    // MARK: - Response Parsing
    
    private func parseMeetingSummaryResponse(_ response: String) -> MeetingSummary? {
        guard let data = response.data(using: .utf8) else { return nil }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            
            let overview = json?["overview"] as? String ?? "Meeting summary generated by AI"
            let keyTopics = json?["keyTopics"] as? [String] ?? []
            let decisions = json?["decisions"] as? [String] ?? []
            let participants = json?["participants"] as? [String] ?? []
            let nextSteps = json?["nextSteps"] as? [String] ?? []
            
            // Parse action items
            var actionItems: [MeetingSummary.ActionItem] = []
            if let actionItemsData = json?["actionItems"] as? [[String: Any]] {
                for item in actionItemsData {
                    if let task = item["task"] as? String,
                       let priorityString = item["priority"] as? String,
                       let priority = MeetingSummary.ActionItem.Priority(rawValue: priorityString.capitalized) {
                        
                        let assignee = item["assignee"] as? String
                        actionItems.append(MeetingSummary.ActionItem(
                            task: task,
                            assignee: assignee,
                            priority: priority
                        ))
                    }
                }
            }
            
            // Parse sentiment
            var sentiment = MeetingSummary.SentimentAnalysis(overall: .neutral, confidence: 0.5)
            if let sentimentData = json?["sentiment"] as? [String: Any],
               let overallString = sentimentData["overall"] as? String,
               let overallSentiment = MeetingSummary.SentimentAnalysis.Sentiment(rawValue: overallString.capitalized),
               let confidence = sentimentData["confidence"] as? Double {
                sentiment = MeetingSummary.SentimentAnalysis(overall: overallSentiment, confidence: confidence)
            }
            
            // Calculate estimated metrics
            let wordCount = overview.split(separator: " ").count
            let estimatedDuration = max(1, wordCount / 150)
            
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
            
        } catch {
            print("Error parsing AI response: \(error)")
            return nil
        }
    }
    
    private func parseActionItemsResponse(_ response: String) -> [MeetingSummary.ActionItem] {
        guard let data = response.data(using: .utf8) else { return [] }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
            var actionItems: [MeetingSummary.ActionItem] = []
            
            for item in json ?? [] {
                if let task = item["task"] as? String,
                   let priorityString = item["priority"] as? String,
                   let priority = MeetingSummary.ActionItem.Priority(rawValue: priorityString.capitalized) {
                    
                    let assignee = item["assignee"] as? String
                    actionItems.append(MeetingSummary.ActionItem(
                        task: task,
                        assignee: assignee,
                        priority: priority
                    ))
                }
            }
            
            return actionItems
        } catch {
            print("Error parsing action items: \(error)")
            return []
        }
    }
}

// MARK: - Error Types

enum OpenAIError: LocalizedError {
    case missingAPIKey
    case emptyTranscript
    case invalidURL
    case noData
    case apiError(String)
    case unexpectedResponse
    case parsingFailed
    
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "OpenAI API key not configured. Please add your API key."
        case .emptyTranscript:
            return "Cannot summarize empty transcript."
        case .invalidURL:
            return "Invalid API endpoint URL."
        case .noData:
            return "No data received from OpenAI API."
        case .apiError(let message):
            return "OpenAI API Error: \(message)"
        case .unexpectedResponse:
            return "Unexpected response format from OpenAI API."
        case .parsingFailed:
            return "Failed to parse AI response into meeting summary."
        }
    }
}
