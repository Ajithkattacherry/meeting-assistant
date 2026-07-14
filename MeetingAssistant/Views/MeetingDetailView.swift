//
//  MeetingDetailView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI
import AVFoundation
internal import Speech

struct MeetingDetailView: View {
    @State var meeting: Meeting
    @ObservedObject var speechManager: SpeechRecognitionManager
    @ObservedObject var summarizationManager: SummarizationManager
    let onUpdate: (Meeting) -> Void
    
    @Environment(\.presentationMode) var presentationMode
    @State private var showingShareSheet = false
    @State private var showingAIConfig = false
    @StateObject private var playbackManager = AudioPlaybackManager()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Meeting Info Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(meeting.title)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        HStack {
                            Label(meeting.formattedDate, systemImage: "calendar")
                            Spacer()
                            Label(meeting.formattedDuration, systemImage: "clock")
                        }
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    
                    Divider()
                    
                    // Audio Player
                    if let audioURL = meeting.audioFileURL {
                        VStack(alignment: .leading, spacing: 8) {
                            AudioPlayerView(
                                playbackManager: playbackManager,
                                audioURL: audioURL
                            )
                        }
                        .padding(.horizontal)
                    }
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        if meeting.transcript == nil && meeting.audioFileURL != nil {
                            Button(action: transcribeAudio) {
                                HStack {
                                    if speechManager.isTranscribing {
                                        ProgressView()
                                            .scaleEffect(0.8)
                                    } else {
                                        Image(systemName: "text.bubble")
                                    }
                                    Text(speechManager.isTranscribing ? "Transcribing..." : "Generate Transcript")
                                }
                                .foregroundColor(.white)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(speechManager.isTranscribing ? Color.gray : Color.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .disabled(speechManager.isTranscribing || !speechManager.hasPermission)
                        }
                        
                        if meeting.transcript != nil && meeting.structuredSummary == nil && meeting.summary == nil {
                            VStack(spacing: 8) {
                                Button(action: generateSummary) {
                                    HStack {
                                        if summarizationManager.isSummarizing {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                        } else {
                                            Image(systemName: summarizationManager.useAI ? "brain" : "doc.text")
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(summarizationManager.isSummarizing ? "Generating Summary..." : "Generate Summary")
                                                .font(.body)
                                            
                                            if !summarizationManager.isSummarizing {
                                                Text(summarizationManager.useAI ? "AI-Powered ✨" : "Basic Analysis")
                                                    .font(.caption)
                                                    .foregroundColor(Color.white.opacity(0.8))
                                            }
                                        }
                                        
                                        Spacer()
                                    }
                                    .foregroundColor(.white)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(summarizationManager.isSummarizing ? Color.gray : (summarizationManager.useAI ? Color.blue : Color.purple))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .disabled(summarizationManager.isSummarizing)
                                
                                // AI Toggle and Config
                                HStack(spacing: 8) {
                                    Button(summarizationManager.useAI ? "Switch to Basic" : "Enable AI") {
                                        summarizationManager.toggleAI()
                                    }
                                    .font(.caption)
                                    .foregroundColor(.blue)
                                    
                                    Text("•")
                                        .foregroundColor(.secondary)
                                        .font(.caption)
                                    
                                    Button("AI Settings") {
                                        showingAIConfig = true
                                    }
                                    .font(.caption)
                                    .foregroundColor(.blue)
                                    
                                    Spacer()
                                }
                            }
                        }
                        
                        if meeting.transcript != nil || meeting.structuredSummary != nil || meeting.summary != nil {
                            Button(action: shareContent) {
                                HStack {
                                    Image(systemName: "square.and.arrow.up")
                                    Text("Share")
                                }
                                .foregroundColor(.blue)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        
                        // Debug info for troubleshooting
                        if let audioURL = meeting.audioFileURL {
                            Button("Debug Audio Info") {
                                printAudioDebugInfo(url: audioURL)
                            }
                            .font(.caption)
                            .foregroundColor(.gray)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Content Sections
                    if let structuredSummary = meeting.structuredSummary {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Summary")
                                    .font(.headline)
                                
                                Spacer()
                                
                                // Summary source badge
                                Text(summarySourceBadge)
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(summarySourceColor.opacity(0.2))
                                    .foregroundColor(summarySourceColor)
                                    .clipShape(Capsule())
                            }
                            .padding(.horizontal)
                            
                            MeetingSummaryView(summary: structuredSummary)
                                .padding(.horizontal)
                        }
                    } else if let legacySummary = meeting.summary {
                        // Fallback for legacy text summaries
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Summary")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            Text(legacySummary)
                                .padding()
                                .background(Color.purple.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .padding(.horizontal)
                        }
                    }
                    
                    if let transcript = meeting.transcript {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Transcript")
                                .font(.headline)
                                .padding(.horizontal)
                            
                            Text(transcript)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .padding(.horizontal)
                        }
                    }
                    
                    // Error Messages
                    if let errorMessage = speechManager.errorMessage {
                        VStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            
                            Text("Speech Recognition Error")
                                .font(.headline)
                            
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            
                            VStack(spacing: 8) {
                                Button("Retry Transcription") {
                                    speechManager.errorMessage = nil
                                    transcribeAudio()
                                }
                                .font(.caption)
                                .foregroundColor(.blue)
                                
                                if errorMessage.contains("1101") {
                                    Text("💡 Tip: Try recording a new, longer audio sample (5+ seconds) with clear speech")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }
                            }
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal)
                    }
                    
                    // Permission Warning
                    if !speechManager.hasPermission && speechManager.errorMessage == nil {
                        VStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            
                            Text("Speech Recognition Permission Required")
                                .font(.headline)
                            
                            Text("To generate transcripts, please enable speech recognition in Settings")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Meeting Details")
            .navigationBarItems(
                leading: Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
            )
        }
        .sheet(isPresented: $showingShareSheet) {
            ShareSheet(activityItems: [createShareContent()])
        }
        .sheet(isPresented: $showingAIConfig) {
            AIProviderSelectionView(summarizationManager: summarizationManager)
        }
    }
    
    private func transcribeAudio() {
        guard let audioURL = meeting.audioFileURL else { return }
        
        speechManager.transcribeAudio(from: audioURL) { result in
            switch result {
            case .success(let transcript):
                meeting.transcript = transcript
                onUpdate(meeting)
            case .failure(let error):
                print("Transcription failed: \(error.localizedDescription)")
                // Error is already handled in the speechManager, UI will show the error message
            }
        }
    }
    
    private func generateSummary() {
        guard let transcript = meeting.transcript else { return }
        
        summarizationManager.generateSummary(from: transcript) { structuredSummary in
            if let structuredSummary = structuredSummary {
                meeting.structuredSummary = structuredSummary
                onUpdate(meeting)
            }
        }
    }
    
    private func shareContent() {
        showingShareSheet = true
    }
    
    private func createShareContent() -> String {
        var content = "\(meeting.title)\n"
        content += "Date: \(meeting.formattedDate)\n"
        content += "Duration: \(meeting.formattedDuration)\n\n"
        
        // Use structured summary if available, otherwise fall back to legacy
        if let structuredSummary = meeting.structuredSummary {
            content += "MEETING SUMMARY\n"
            content += "================\n\n"
            
            content += "📊 OVERVIEW:\n\(structuredSummary.overview)\n\n"
            
            if !structuredSummary.keyTopics.isEmpty {
                content += "🔑 KEY TOPICS:\n"
                for topic in structuredSummary.keyTopics {
                    content += "• \(topic)\n"
                }
                content += "\n"
            }
            
            if !structuredSummary.actionItems.isEmpty {
                content += "📋 ACTION ITEMS:\n"
                for item in structuredSummary.actionItems {
                    content += "• \(item.task)"
                    if let assignee = item.assignee {
                        content += " (Assigned to: \(assignee))"
                    }
                    content += " - Priority: \(item.priority.rawValue)\n"
                }
                content += "\n"
            }
            
            if !structuredSummary.decisions.isEmpty {
                content += "✅ DECISIONS MADE:\n"
                for decision in structuredSummary.decisions {
                    content += "• \(decision)\n"
                }
                content += "\n"
            }
            
            if !structuredSummary.nextSteps.isEmpty {
                content += "🚀 NEXT STEPS:\n"
                for (index, step) in structuredSummary.nextSteps.enumerated() {
                    content += "\(index + 1). \(step)\n"
                }
                content += "\n"
            }
            
            if !structuredSummary.participants.isEmpty {
                content += "👥 PARTICIPANTS:\n"
                content += structuredSummary.participants.joined(separator: ", ") + "\n\n"
            }
            
            content += "📈 SENTIMENT: \(structuredSummary.sentiment.overall.rawValue) (\(Int(structuredSummary.sentiment.confidence * 100))% confidence)\n"
            content += "⏱️ ESTIMATED DURATION: \(structuredSummary.estimatedDuration) minutes\n"
            content += "💬 WORD COUNT: \(structuredSummary.wordCount) words\n\n"
            
        } else if let legacySummary = meeting.summary {
            content += "SUMMARY:\n\(legacySummary)\n\n"
        }
        
        if let transcript = meeting.transcript {
            content += "TRANSCRIPT:\n\(transcript)\n"
        }
        
        return content
    }
    
    private func printAudioDebugInfo(url: URL) {
        print("=== AUDIO DEBUG INFO ===")
        print("File URL: \(url.path)")
        print("File exists: \(FileManager.default.fileExists(atPath: url.path))")
        
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let fileSize = attributes[.size] as? Int64 ?? 0
            print("File size: \(fileSize) bytes")
            
            let asset = AVURLAsset(url: url)
            let duration = CMTimeGetSeconds(asset.duration)
            print("Audio duration: \(duration) seconds")
            
            // Try to get audio format info
            if let track = asset.tracks(withMediaType: .audio).first {
                let descriptions = track.formatDescriptions
                for description in descriptions {
                    let format = CMFormatDescriptionGetMediaSubType(description as! CMFormatDescription)
                    print("Audio format: \(format)")
                }
            }
            
            print("Speech recognizer available: \(speechManager.speechRecognizer?.isAvailable ?? false)")
            print("Speech recognizer supports on-device: \(speechManager.speechRecognizer?.supportsOnDeviceRecognition ?? false)")
            print("Has speech permission: \(speechManager.hasPermission)")
            
        } catch {
            print("Error getting debug info: \(error)")
        }
        print("=== END DEBUG INFO ===")
    }
    
    // MARK: - Computed Properties
    
    private var summarySourceBadge: String {
        switch summarizationManager.summarySource {
        case .ai:
            return "\(summarizationManager.selectedProvider.rawValue) ✨"
        case .basic:
            return "Basic Analysis"
        case .fallback:
            return "AI Fallback"
        }
    }
    
    private var summarySourceColor: Color {
        switch summarizationManager.summarySource {
        case .ai:
            return .blue
        case .basic:
            return .purple
        case .fallback:
            return .orange
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    var sampleMeeting = Meeting(
        title: "Team Standup",
        date: Date(),
        duration: 1234,
        audioFileURL: nil,
        transcript: "This is a sample transcript of the meeting discussion where we talked about the product launch, discussed marketing strategies, and assigned action items to team members."
    )
    
    sampleMeeting.structuredSummary = MeetingSummary(
        overview: "This was a productive team standup where we discussed the upcoming product launch, reviewed current project timelines, and addressed key challenges.",
        keyTopics: ["Product Launch", "Timeline", "Marketing", "Development"],
        actionItems: [
            MeetingSummary.ActionItem(task: "Complete user testing by Friday", assignee: "Sarah", priority: .high),
            MeetingSummary.ActionItem(task: "Prepare marketing materials", assignee: "Mike", priority: .medium)
        ],
        decisions: ["We will proceed with the launch date of March 15th"],
        participants: ["John", "Sarah", "Mike"],
        nextSteps: ["Finalize documentation", "Begin marketing campaign"],
        wordCount: 150,
        estimatedDuration: 8,
        sentiment: MeetingSummary.SentimentAnalysis(overall: .positive, confidence: 0.85)
    )
    
    return MeetingDetailView(
        meeting: sampleMeeting,
        speechManager: SpeechRecognitionManager(),
        summarizationManager: SummarizationManager(),
        onUpdate: { _ in }
    )
}
