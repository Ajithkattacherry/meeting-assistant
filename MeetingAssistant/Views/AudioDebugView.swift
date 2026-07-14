//
//  AudioDebugView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI
import AVFoundation

struct AudioDebugView: View {
    @ObservedObject var audioManager: AudioRecordingManager
    
    @State private var debugInfo: [String] = []
    @State private var showingDebugSheet = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Audio Recording Debug")
                .font(.title2)
                .fontWeight(.bold)
            
            // Permission Status
            VStack(spacing: 10) {
                Text("Permissions")
                    .font(.headline)
                
                HStack {
                    Circle()
                        .fill(audioManager.hasPermission ? Color.green : Color.red)
                        .frame(width: 12, height: 12)
                    
                    Text("Microphone: \(audioManager.hasPermission ? "Granted" : "Denied")")
                        .font(.body)
                    
                    Spacer()
                }
                
                HStack {
                    Circle()
                        .fill(AVAudioSession.sharedInstance().recordPermission == .granted ? Color.green : Color.red)
                        .frame(width: 12, height: 12)
                    
                    Text("System Audio: \(permissionStatusText)")
                        .font(.body)
                    
                    Spacer()
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            
            // Recording Status
            VStack(spacing: 10) {
                Text("Recording Status")
                    .font(.headline)
                
                HStack {
                    Circle()
                        .fill(audioManager.isRecording ? Color.red : Color.gray)
                        .frame(width: 12, height: 12)
                    
                    Text("Is Recording: \(audioManager.isRecording ? "Yes" : "No")")
                        .font(.body)
                    
                    Spacer()
                }
                
                if audioManager.isRecording {
                    HStack {
                        Text("Duration: \(String(format: "%.1f", audioManager.recordingDuration))s")
                            .font(.body)
                        
                        Spacer()
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            
            // Test Buttons
            VStack(spacing: 15) {
                Button("Force Check Permissions") {
                    audioManager.forceCheckPermission()
                    updateDebugInfo()
                }
                .foregroundColor(.white)
                .padding()
                .background(Color.blue)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                
                Button("Request Permission Manually") {
                    requestPermissionManually()
                }
                .foregroundColor(.white)
                .padding()
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                
                Button("Test Direct Recording") {
                    testDirectRecording()
                }
                .foregroundColor(.white)
                .padding()
                .background(audioManager.hasPermission ? Color.green : Color.gray)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .disabled(!audioManager.hasPermission)
                
                Button("Open Settings") {
                    openSettings()
                }
                .foregroundColor(.blue)
                .padding()
                .background(Color.blue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                
                Button("Show Debug Log") {
                    showingDebugSheet = true
                }
                .foregroundColor(.purple)
                .padding()
                .background(Color.purple.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            
            Spacer()
        }
        .padding()
        .onAppear {
            updateDebugInfo()
        }
        .sheet(isPresented: $showingDebugSheet) {
            NavigationView {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(debugInfo.enumerated()), id: \.offset) { index, info in
                            Text("\(index + 1). \(info)")
                                .font(.caption)
                                .padding(.horizontal)
                        }
                    }
                    .padding()
                }
                .navigationTitle("Debug Log")
                .navigationBarItems(trailing: Button("Done") {
                    showingDebugSheet = false
                })
            }
        }
    }
    
    private var permissionStatusText: String {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            return "Granted"
        case .denied:
            return "Denied"
        case .undetermined:
            return "Undetermined"
        @unknown default:
            return "Unknown"
        }
    }
    
    private func requestPermissionManually() {
        debugInfo.append("🔑 Manually requesting microphone permission...")
        
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                debugInfo.append("📱 Manual permission result: \(granted)")
                audioManager.forceCheckPermission()
                updateDebugInfo()
            }
        }
    }
    
    private func updateDebugInfo() {
        debugInfo.append("=== Debug Info Updated at \(Date()) ===")
        debugInfo.append("Audio Manager hasPermission: \(audioManager.hasPermission)")
        debugInfo.append("System record permission: \(AVAudioSession.sharedInstance().recordPermission)")
        debugInfo.append("Audio session category: \(AVAudioSession.sharedInstance().category)")
        debugInfo.append("Audio session mode: \(AVAudioSession.sharedInstance().mode)")
        debugInfo.append("Audio session is active: \(AVAudioSession.sharedInstance().isOtherAudioPlaying)")
        
        do {
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            debugInfo.append("Documents directory: \(documentsPath.path)")
            let contents = try FileManager.default.contentsOfDirectory(at: documentsPath, includingPropertiesForKeys: nil)
            debugInfo.append("Files in documents: \(contents.count)")
        } catch {
            debugInfo.append("Error accessing documents: \(error)")
        }
        
        debugInfo.append("---")
    }
    
    private func testDirectRecording() {
        debugInfo.append("🧪 Starting direct recording test...")
        
        let result = audioManager.startRecording()
        if let url = result {
            debugInfo.append("✅ Direct recording started at: \(url.path)")
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                audioManager.stopRecording { audioURL, duration in
                    DispatchQueue.main.async {
                        if let audioURL = audioURL {
                            debugInfo.append("✅ Recording completed: \(audioURL.path), duration: \(duration)s")
                            
                            // Check file
                            if FileManager.default.fileExists(atPath: audioURL.path) {
                                do {
                                    let attributes = try FileManager.default.attributesOfItem(atPath: audioURL.path)
                                    let fileSize = attributes[.size] as? Int64 ?? 0
                                    debugInfo.append("📁 File size: \(fileSize) bytes")
                                } catch {
                                    debugInfo.append("❌ Error checking file: \(error)")
                                }
                            } else {
                                debugInfo.append("❌ Audio file does not exist")
                            }
                        } else {
                            debugInfo.append("❌ Recording failed - no URL returned")
                        }
                    }
                }
            }
        } else {
            debugInfo.append("❌ Direct recording failed to start")
        }
    }
    
    private func openSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

#Preview {
    AudioDebugView(audioManager: AudioRecordingManager())
}
