//
//  MeetingRowView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI

struct MeetingRowView: View {
    let meeting: Meeting
    @State private var showingPlayer = false
    @StateObject private var playbackManager = AudioPlaybackManager()
    
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: meeting.isRecording ? "record.circle.fill" : "waveform.circle.fill")
                    .font(.title2)
                    .foregroundColor(meeting.isRecording ? .red : .blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(meeting.title)
                        .font(.headline)
                        .lineLimit(1)
                    
                    HStack {
                        Text(meeting.formattedDate)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(meeting.formattedDuration)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Status indicators
                    HStack(spacing: 8) {
                        if meeting.isRecording {
                            Label("Recording", systemImage: "record.circle")
                                .font(.caption2)
                                .foregroundColor(.red)
                        }
                        
                        if meeting.transcript != nil {
                            Label("Transcribed", systemImage: "text.bubble")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                        
                        if meeting.structuredSummary != nil {
                            Label("Smart Summary", systemImage: "doc.richtext")
                                .font(.caption2)
                                .foregroundColor(.purple)
                        } else if meeting.summary != nil {
                            Label("Summarized", systemImage: "doc.text")
                                .font(.caption2)
                                .foregroundColor(.purple)
                        }
                        
                        Spacer()
                    }
                }
                
                Spacer()
                
                // Audio play button
                if meeting.audioFileURL != nil && !meeting.isRecording {
                    Button(action: { 
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showingPlayer.toggle()
                        }
                    }) {
                        Image(systemName: showingPlayer ? "speaker.wave.2.fill" : "play.circle")
                            .font(.title3)
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            
            // Compact audio player (expandable)
            if showingPlayer, let audioURL = meeting.audioFileURL {
                CompactAudioPlayerView(
                    playbackManager: playbackManager,
                    audioURL: audioURL
                )
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .top)),
                    removal: .opacity.combined(with: .move(edge: .top))
                ))
            }
        }
    }
}

#Preview {
    List {
        MeetingRowView(meeting: Meeting(
            title: "Team Standup",
            date: Date(),
            duration: 1234,
            audioFileURL: nil,
            transcript: "Sample transcript",
            summary: "Sample summary"
        ))
        
        MeetingRowView(meeting: Meeting(
            title: "Client Meeting",
            date: Date().addingTimeInterval(-3600),
            duration: 2456,
            audioFileURL: nil,
            isRecording: true
        ))
    }
}
