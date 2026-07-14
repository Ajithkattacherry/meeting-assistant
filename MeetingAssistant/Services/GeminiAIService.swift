//
//  GeminiAIService.swift
//  MeetingAssistant
//
//  Google Gemini API Integration (FREE tier available)
//

import Foundation
import Combine

class GeminiAIService: ObservableObject {
    private var apiKey: String
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta"
    private let session = URLSession.shared
    
    @Published var isProcessing = false
    @Published var errorMessage: String?
    
    init() {
        // Try to load API key from multiple sources
        if let envKey = ProcessInfo.processInfo.environment["GEMINI_API_KEY"], !envKey.isEmpty {
            self.apiKey = envKey
        } else if let savedKey = UserDefaults.standard.string(forKey: "Gemini_API_Key"), !savedKey.isEmpty {
            self.apiKey = savedKey
        } else {
            self.apiKey = "YOUR_GEMINI_API_KEY_HERE"
        }
        
        print("🤖 Gemini AI Service initialized. API key configured: \(apiKey != "YOUR_GEMINI_API_KEY_HERE")")
    }
    
    func updateAPIKey(_ newKey: String) {
        apiKey = newKey
        UserDefaults.standard.set(newKey, forKey: "Gemini_API_Key")
        setenv("GEMINI_API_KEY", newKey, 1)
        print("🔑 Gemini API key updated")
    }
    
    // MARK: - Public Methods
    
    func generateMeetingSummary(from transcript: String, completion: @escaping (Result<MeetingSummary, Error>) -> Void) {
        guard !transcript.isEmpty else {
            completion(.failure(GeminiError.emptyTranscript))
            return
        }
        
        guard apiKey != "YOUR_GEMINI_API_KEY_HERE" else {
            completion(.failure(GeminiError.missingAPIKey))
            return
        }
        
        isProcessing = true
        errorMessage = nil
        
        let prompt = createMeetingSummaryPrompt(transcript: transcript)
        
        sendGenerateContentRequest(prompt: prompt) { [weak self] result in
            DispatchQueue.main.async {
                self?.isProcessing = false
                
                switch result {
                case .success(let response):
                    if let summary = self?.parseMeetingSummaryResponse(response) {
                        completion(.success(summary))
                    } else {
                        completion(.failure(GeminiError.parsingFailed))
                    }
                case .failure(let error):
                    self?.errorMessage = error.localizedDescription
                    completion(.failure(error))
                }
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func sendGenerateContentRequest(prompt: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let url = URL(string: "\(baseURL)/models/gemini-1.5-flash:generateContent?key=\(apiKey)") else {
            completion(.failure(GeminiError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        [
                            "text": prompt
                        ]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.3,
                "maxOutputTokens": 2048,
                "topP": 0.8,
                "topK": 10
            ]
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
                completion(.failure(GeminiError.noData))
                return
            }
            
            do {
                let jsonResponse = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
                
                if let candidates = jsonResponse?["candidates"] as? [[String: Any]],
                   let firstCandidate = candidates.first,
                   let content = firstCandidate["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let firstPart = parts.first,
                   let text = firstPart["text"] as? String {
                    completion(.success(text))
                } else if let error = jsonResponse?["error"] as? [String: Any],
                         let message = error["message"] as? String {
                    completion(.failure(GeminiError.apiError(message)))
                } else {
                    completion(.failure(GeminiError.unexpectedResponse))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
    
    // MARK: - Prompt Templates
    
    private func createMeetingSummaryPrompt(transcript: String) -> String {
        return """
        You are an expert meeting assistant. Analyze the following meeting transcript and create a comprehensive summary in JSON format.
        
        Please respond with ONLY valid JSON in this exact structure:
        
        {
          "overview": "A clear 2-3 sentence executive summary of the meeting's purpose and outcomes",
          "keyTopics": ["topic1", "topic2", "topic3"],
          "actionItems": [
            {
              "task": "specific action item description",
              "assignee": "person responsible or null if unassigned",
              "priority": "High" or "Medium" or "Low"
            }
          ],
          "decisions": ["concrete decision 1", "concrete decision 2"],
          "participants": ["name1", "name2", "name3"],
          "nextSteps": ["next step 1", "next step 2"],
          "sentiment": {
            "overall": "Positive" or "Neutral" or "Negative",
            "confidence": 0.85
          }
        }
        
        Guidelines:
        - Keep overview concise but informative
        - Extract only the most important topics (max 6)
        - Identify clear, actionable items with realistic priorities
        - Include only concrete decisions that were actually made
        - Extract participant names when they're mentioned
        - List specific next steps or follow-ups
        - Assess the overall meeting tone and your confidence level (0.0-1.0)
        
        Meeting Transcript:
        \(transcript)
        
        Respond with valid JSON only, no additional text or markdown formatting.
        """
    }
    
    // MARK: - Response Parsing
    
    private func parseMeetingSummaryResponse(_ response: String) -> MeetingSummary? {
        // Clean the response - remove markdown formatting if present
        let cleanedResponse = response
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let data = cleanedResponse.data(using: .utf8) else { return nil }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            
            let overview = json?["overview"] as? String ?? "AI-generated meeting summary"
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
                       let priority = MeetingSummary.ActionItem.Priority(rawValue: priorityString) {
                        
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
               let overallSentiment = MeetingSummary.SentimentAnalysis.Sentiment(rawValue: overallString),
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
            print("Error parsing Gemini response: \(error)")
            print("Response was: \(cleanedResponse)")
            return nil
        }
    }
}

// MARK: - Error Types

enum GeminiError: LocalizedError {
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
            return "Google Gemini API key not configured. Please add your API key."
        case .emptyTranscript:
            return "Cannot summarize empty transcript."
        case .invalidURL:
            return "Invalid Gemini API endpoint URL."
        case .noData:
            return "No data received from Gemini API."
        case .apiError(let message):
            return "Gemini API Error: \(message)"
        case .unexpectedResponse:
            return "Unexpected response format from Gemini API."
        case .parsingFailed:
            return "Failed to parse Gemini response into meeting summary."
        }
    }
}
