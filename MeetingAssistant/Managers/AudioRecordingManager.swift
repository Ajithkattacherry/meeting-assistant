//
//  AudioRecordingManager.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation
import AVFoundation
import Combine

class AudioRecordingManager: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var recordingDuration: TimeInterval = 0
    @Published var hasPermission = false
    
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    private var recordingStartTime: Date?
    private var recordingCompletionCallback: ((URL?, TimeInterval) -> Void)?
    
    override init() {
        super.init()
        checkPermission()
    }
    
    func checkPermission() {
        let currentPermission = AVAudioSession.sharedInstance().recordPermission
        print("🔍 Checking audio permission. Current status: \(currentPermission)")
        
        switch currentPermission {
        case .granted:
            print("✅ Audio permission granted")
            hasPermission = true
        case .denied:
            print("❌ Audio permission denied")
            hasPermission = false
        case .undetermined:
            print("⏳ Audio permission undetermined, requesting...")
            AVAudioSession.sharedInstance().requestRecordPermission { [weak self] allowed in
                DispatchQueue.main.async {
                    print("📱 Permission request result: \(allowed)")
                    self?.hasPermission = allowed
                }
            }
        @unknown default:
            print("⚠️ Unknown audio permission status")
            hasPermission = false
        }
    }
    
    func forceCheckPermission() {
        print("🔄 Force checking permission...")
        checkPermission()
    }
    
    func startRecording() -> URL? {
        print("🎤 Starting recording...")
        print("🎤 Has permission: \(hasPermission)")
        
        guard hasPermission else {
            print("❌ No microphone permission")
            return nil
        }
        
        // Stop any existing recording first
        if isRecording {
            print("⚠️ Already recording, stopping current recording")
            audioRecorder?.stop()
            isRecording = false
        }
        
        let audioSession = AVAudioSession.sharedInstance()
        
        do {
            // First try to deactivate any existing session
            do {
                try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
                print("✅ Deactivated existing audio session")
            } catch {
                print("⚠️ Could not deactivate existing session (this is OK): \(error)")
            }
            
            // Wait a moment for the session to properly deactivate
            Thread.sleep(forTimeInterval: 0.1)
            
            // Setup recording session with simpler configuration
            try audioSession.setCategory(.record, mode: .default, options: [])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            print("✅ Audio session setup successful")
            print("✅ Category: \(audioSession.category), Mode: \(audioSession.mode)")
        } catch {
            print("❌ Failed to setup audio session: \(error)")
            
            // Try alternative setup
            do {
                print("🔄 Trying alternative audio session setup...")
                try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                try audioSession.setActive(true)
                print("✅ Alternative audio session setup successful")
            } catch {
                print("❌ Alternative setup also failed: \(error)")
                return nil
            }
        }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("recording_\(UUID().uuidString).wav")
        
        print("🎤 Recording to: \(audioFilename.path)")
        
        // Use PCM format which is more reliable for Speech Recognition
        let settings = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16000.0, // 16kHz is optimal for speech recognition
            AVNumberOfChannelsKey: 1, // Mono is sufficient for speech and better for recognition
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ] as [String : Any]
        
        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true
            
            // Prepare to record
            guard audioRecorder?.prepareToRecord() == true else {
                print("❌ Failed to prepare recorder")
                return nil
            }
            
            // Start recording
            guard audioRecorder?.record() == true else {
                print("❌ Failed to start recording")
                return nil
            }
            
            isRecording = true
            recordingStartTime = Date()
            recordingDuration = 0
            
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                self?.updateDuration()
            }
            
            print("✅ Recording started successfully")
            return audioFilename
        } catch {
            print("❌ Could not start recording: \(error)")
            return nil
        }
    }
    
    func stopRecording(completion: @escaping (URL?, TimeInterval) -> Void) {
        recordingCompletionCallback = completion
        
        let duration = recordingDuration
        
        // Stop the timer first
        timer?.invalidate()
        timer = nil
        
        isRecording = false
        recordingDuration = 0
        
        // Stop recording - this will trigger the delegate method
        audioRecorder?.stop()
        
        // If for some reason the delegate isn't called, provide a fallback
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            if let callback = self?.recordingCompletionCallback {
                self?.recordingCompletionCallback = nil
                callback(self?.audioRecorder?.url, duration)
            }
        }
    }
    
    // Legacy method for compatibility
    func stopRecording() -> (url: URL?, duration: TimeInterval) {
        let url = audioRecorder?.url
        let duration = recordingDuration
        
        timer?.invalidate()
        timer = nil
        
        isRecording = false
        recordingDuration = 0
        
        audioRecorder?.stop()
        audioRecorder = nil
        
        do {
            try AVAudioSession.sharedInstance().setActive(false)
        } catch {
            print("Could not deactivate audio session: \(error)")
        }
        
        return (url: url, duration: duration)
    }
    
    private func updateDuration() {
        guard let startTime = recordingStartTime else { return }
        recordingDuration = Date().timeIntervalSince(startTime)
    }
}

extension AudioRecordingManager: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        print("Recording finished successfully: \(flag)")
        
        // Deactivate audio session
        do {
            try AVAudioSession.sharedInstance().setActive(false)
        } catch {
            print("Could not deactivate audio session: \(error)")
        }
        
        if let callback = recordingCompletionCallback {
            recordingCompletionCallback = nil
            
            if flag {
                // Validate that the file exists and has content
                let fileURL = recorder.url
                let fileManager = FileManager.default
                
                if fileManager.fileExists(atPath: fileURL.path) {
                    do {
                        let attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
                        let fileSize = attributes[.size] as? Int64 ?? 0
                        print("Audio file size: \(fileSize) bytes")
                        
                        if fileSize > 1000 { // At least 1KB to ensure it's not empty
                            callback(fileURL, recordingDuration)
                        } else {
                            print("Audio file is too small or empty")
                            callback(nil, recordingDuration)
                        }
                    } catch {
                        print("Could not get file attributes: \(error)")
                        callback(nil, recordingDuration)
                    }
                } else {
                    print("Audio file does not exist at path: \(fileURL.path)")
                    callback(nil, recordingDuration)
                }
            } else {
                print("Recording was not successful")
                callback(nil, recordingDuration)
            }
        }
        
        audioRecorder = nil
    }
    
    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        print("Audio recorder encode error: \(error?.localizedDescription ?? "Unknown error")")
        
        isRecording = false
        
        if let callback = recordingCompletionCallback {
            recordingCompletionCallback = nil
            callback(nil, recordingDuration)
        }
    }
}
