//
//  AudioPlayerView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI

struct AudioPlayerView: View {
    @ObservedObject var playbackManager: AudioPlaybackManager
    let audioURL: URL
    
    @State private var isDragging = false
    @State private var dragProgress: Double = 0
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Image(systemName: "waveform")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                Text("Audio Playback")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                // Playback speed button
                Menu {
                    ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { speed in
                        Button("\(speed, specifier: "%.2g")x") {
                            playbackManager.setPlaybackRate(Float(speed))
                        }
                    }
                } label: {
                    Text("\(playbackManager.playbackRate, specifier: "%.2g")x")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            
            // Progress bar with time labels
            VStack(spacing: 8) {
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background track
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.gray.opacity(0.3))
                            .frame(height: 8)
                        
                        // Progress track
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.blue)
                            .frame(width: geometry.size.width * currentProgress, height: 8)
                        
                        // Draggable thumb
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 20, height: 20)
                            .offset(x: geometry.size.width * currentProgress - 10)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        isDragging = true
                                        let progress = max(0, min(1, value.location.x / geometry.size.width))
                                        dragProgress = progress
                                    }
                                    .onEnded { _ in
                                        isDragging = false
                                        let newTime = dragProgress * playbackManager.duration
                                        playbackManager.seek(to: newTime)
                                    }
                            )
                    }
                }
                .frame(height: 20)
                
                // Time labels
                HStack {
                    Text(playbackManager.formattedCurrentTime)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(playbackManager.formattedDuration)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }
            }
            
            // Control buttons
            HStack(spacing: 24) {
                // Skip backward button
                Button(action: { playbackManager.skipBackward(15) }) {
                    Image(systemName: "gobackward.15")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .disabled(playbackManager.duration == 0)
                
                // Main play/pause button
                Button(action: togglePlayback) {
                    Image(systemName: playbackIcon)
                        .font(.largeTitle)
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(playbackManager.duration > 0 ? Color.blue : Color.gray)
                        .clipShape(Circle())
                        .scaleEffect(playbackManager.isPlaying ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 0.1), value: playbackManager.isPlaying)
                }
                .disabled(playbackManager.duration == 0)
                
                // Skip forward button
                Button(action: { playbackManager.skipForward(15) }) {
                    Image(systemName: "goforward.15")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .disabled(playbackManager.duration == 0)
            }
            
            // Error message
            if playbackManager.hasError, let errorMessage = playbackManager.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                    
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .gray.opacity(0.1), radius: 5, x: 0, y: 2)
        .onAppear {
            loadAudioIfNeeded()
        }
        .onChange(of: audioURL) { newURL in
            playbackManager.loadAudio(from: newURL)
        }
    }
    
    // MARK: - Private Methods
    
    private var currentProgress: Double {
        if isDragging {
            return dragProgress
        }
        return playbackManager.progress
    }
    
    private var playbackIcon: String {
        if playbackManager.isPlaying {
            return "pause.fill"
        } else if playbackManager.isPaused {
            return "play.fill"
        } else {
            return "play.fill"
        }
    }
    
    private func togglePlayback() {
        if playbackManager.isPlaying {
            playbackManager.pause()
        } else {
            playbackManager.play()
        }
    }
    
    private func loadAudioIfNeeded() {
        if playbackManager.duration == 0 {
            playbackManager.loadAudio(from: audioURL)
        }
    }
}

// MARK: - Compact Player View

struct CompactAudioPlayerView: View {
    @ObservedObject var playbackManager: AudioPlaybackManager
    let audioURL: URL
    
    var body: some View {
        HStack(spacing: 12) {
            // Play/pause button
            Button(action: togglePlayback) {
                Image(systemName: playbackManager.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(playbackManager.duration > 0 ? Color.blue : Color.gray)
                    .clipShape(Circle())
            }
            .disabled(playbackManager.duration == 0)
            
            VStack(alignment: .leading, spacing: 4) {
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.gray.opacity(0.3))
                            .frame(height: 4)
                        
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.blue)
                            .frame(width: geometry.size.width * playbackManager.progress, height: 4)
                    }
                }
                .frame(height: 4)
                
                // Time display
                HStack {
                    Text(playbackManager.formattedCurrentTime)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(playbackManager.formattedDuration)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            // Speed control
            Text("\(playbackManager.playbackRate, specifier: "%.1g")x")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .onAppear {
            if playbackManager.duration == 0 {
                playbackManager.loadAudio(from: audioURL)
            }
        }
    }
    
    private func togglePlayback() {
        if playbackManager.isPlaying {
            playbackManager.pause()
        } else {
            playbackManager.play()
        }
    }
}

// MARK: - Preview

#Preview {
    VStack {
        AudioPlayerView(
            playbackManager: AudioPlaybackManager(),
            audioURL: URL(fileURLWithPath: "/tmp/sample.wav")
        )
        
        CompactAudioPlayerView(
            playbackManager: AudioPlaybackManager(),
            audioURL: URL(fileURLWithPath: "/tmp/sample.wav")
        )
    }
    .padding()
}
