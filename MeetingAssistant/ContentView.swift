//
//  ContentView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var meetingStore = MeetingStore()
    @StateObject private var audioManager = AudioRecordingManager()
    @StateObject private var speechManager = SpeechRecognitionManager()
    @StateObject private var summarizationManager = SummarizationManager()
    
    @State private var currentMeeting: Meeting?
    @State private var showingMeetingDetail = false
    @State private var meetingTitle = ""
    @State private var showingNewMeetingAlert = false
    @State private var showingDebugView = false
    @State private var showingAIConfig = false
    @State private var showingStorageInfo = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Meeting Assistant")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                            
                            Text("Record, transcribe, and summarize your meetings")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        HStack(spacing: 8) {
                            // AI Settings button
                            Button {
                                showingAIConfig = true
                            } label: {
                                VStack(spacing: 2) {
                                    Image(systemName: summarizationManager.selectedProvider.icon)
                                        .font(.caption)
                                        .foregroundColor(summarizationManager.useAI ? .blue : .gray)
                                    
                                    if summarizationManager.useAI {
                                        Text("AI")
                                            .font(.caption2)
                                            .foregroundColor(.blue)
                                    }
                                }
                            }
                            .padding(6)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            
                            // Storage button
                            Button {
                                showingStorageInfo = true
                            } label: {
                                VStack(spacing: 2) {
                                    Image(systemName: "externaldrive.fill")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                    Text("Storage")
                                        .font(.caption2)
                                        .foregroundColor(.green)
                                }
                            }
                            .padding(6)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            
                            // Debug button (only show if recording isn't working)
                            if !audioManager.hasPermission || audioManager.isRecording {
                                Button("Debug") {
                                    showingDebugView = true
                                }
                                .font(.caption)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                        }
                    }
                }
                .padding(.top)
                
                // Recording Controls
                VStack(spacing: 15) {
                    if audioManager.isRecording {
                        VStack(spacing: 10) {
                            Text("Recording...")
                                .font(.headline)
                                .foregroundColor(.red)
                            
                            Text(formatDuration(audioManager.recordingDuration))
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.red)
                            
                            Button(action: stopRecording) {
                                HStack {
                                    Image(systemName: "stop.fill")
                                    Text("Stop Recording")
                                }
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.red)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                    } else {
                        Button(action: startRecording) {
                            HStack {
                                Image(systemName: "mic.fill")
                                Text("Start New Meeting")
                            }
                            .foregroundColor(.white)
                            .padding()
                            .background(audioManager.hasPermission ? Color.blue : Color.gray)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(!audioManager.hasPermission)
                    }
                }
                
                // Permissions Status
                if !audioManager.hasPermission || !speechManager.hasPermission {
                    VStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        
                        Text("Permissions Required")
                            .font(.headline)
                        
                        if !audioManager.hasPermission {
                            Text("Microphone access is needed to record meetings")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        if !speechManager.hasPermission {
                            Text("Speech recognition access is needed for transcription")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        if let errorMessage = speechManager.errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.red)
                                .multilineTextAlignment(.center)
                        }
                        
                        // Debug and retry button
                        Button("Check Permissions") {
                            audioManager.forceCheckPermission()
                            speechManager.checkPermission()
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.top, 8)
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                // Meetings List
                if !meetingStore.meetings.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Recent Meetings")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        List {
                            ForEach(meetingStore.meetings) { meeting in
                                MeetingRowView(meeting: meeting)
                                    .onTapGesture {
                                        currentMeeting = meeting
                                        showingMeetingDetail = true
                                    }
                            }
                            .onDelete(perform: deleteMeetings)
                        }
                        .listStyle(PlainListStyle())
                    }
                } else if !audioManager.isRecording {
                    Spacer()
                    
                    VStack(spacing: 15) {
                        Image(systemName: "mic.slash.circle")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        
                        Text("No meetings recorded yet")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Tap 'Start New Meeting' to begin recording your first meeting")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    
                    Spacer()
                }
                
                Spacer()
            }
            .padding()
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingMeetingDetail) {
            if let meeting = currentMeeting {
                MeetingDetailView(
                    meeting: meeting,
                    speechManager: speechManager,
                    summarizationManager: summarizationManager,
                    onUpdate: { updatedMeeting in
                        meetingStore.updateMeeting(updatedMeeting)
                    }
                )
            }
        }
        .alert("Meeting Title", isPresented: $showingNewMeetingAlert) {
            TextField("Enter meeting title", text: $meetingTitle)
            Button("Start") {
                if meetingTitle.isEmpty {
                    meetingTitle = "Meeting \(DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short))"
                }
                beginRecording()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Enter a title for this meeting")
        }
        .sheet(isPresented: $showingDebugView) {
            AudioDebugView(audioManager: audioManager)
        }
        .sheet(isPresented: $showingAIConfig) {
            AIProviderSelectionView(summarizationManager: summarizationManager)
        }
        .sheet(isPresented: $showingStorageInfo) {
            StorageInfoView(meetingStore: meetingStore)
        }
    }
    
    private func startRecording() {
        showingNewMeetingAlert = true
    }
    
    private func beginRecording() {
        print("🚀 beginRecording() called")
        print("🚀 Meeting title: \(meetingTitle)")
        print("🚀 Audio manager has permission: \(audioManager.hasPermission)")
        
        guard let audioURL = audioManager.startRecording() else {
            print("❌ Failed to start recording - audioManager.startRecording() returned nil")
            return
        }
        
        print("✅ Recording started, creating meeting with URL: \(audioURL.path)")
        
        let newMeeting = Meeting(
            title: meetingTitle,
            date: Date(),
            duration: 0,
            audioFileURL: audioURL,
            isRecording: true
        )
        
        currentMeeting = newMeeting
        meetingStore.addMeeting(newMeeting)
        meetingTitle = ""
        
        print("✅ Meeting created and added to store")
    }
    
    private func stopRecording() {
        guard var meeting = currentMeeting else { return }
        
        audioManager.stopRecording { audioURL, duration in
            DispatchQueue.main.async {
                meeting.duration = duration
                meeting.isRecording = false
                meeting.audioFileURL = audioURL
                
                meetingStore.updateMeeting(meeting)
                currentMeeting = meeting
                
                if audioURL != nil {
                    print("Recording saved successfully to: \(audioURL?.path ?? "unknown")")
                    showingMeetingDetail = true
                } else {
                    print("Recording failed - no audio file created")
                    // Could show an error alert here
                }
            }
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    private func deleteMeetings(offsets: IndexSet) {
        for index in offsets {
            meetingStore.deleteMeeting(meetingStore.meetings[index])
        }
    }
}

#Preview {
    ContentView()
}
