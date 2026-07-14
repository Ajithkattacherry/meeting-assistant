//
//  SpeechRecognitionManager.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation
internal import Speech
import AVFoundation
import Combine

class SpeechRecognitionManager: ObservableObject {
    @Published var hasPermission = false
    @Published var isTranscribing = false
    @Published var errorMessage: String?
    
    var speechRecognizer: SFSpeechRecognizer? // Made public for debugging
    private var recognitionTask: SFSpeechRecognitionTask?
    
    init() {
        setupSpeechRecognizer()
        checkPermission()
    }
    
    private func setupSpeechRecognizer() {
        // Try device locale first, fallback to English
        speechRecognizer = SFSpeechRecognizer(locale: Locale.current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        
        if speechRecognizer == nil {
            print("Speech recognizer not available for current locale")
        }
    }
    
    func checkPermission() {
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            DispatchQueue.main.async {
                switch authStatus {
                case .authorized:
                    self?.hasPermission = true
                    self?.errorMessage = nil
                case .denied:
                    self?.hasPermission = false
                    self?.errorMessage = "Speech recognition access denied. Please enable it in Settings > Privacy & Security > Speech Recognition."
                case .restricted:
                    self?.hasPermission = false
                    self?.errorMessage = "Speech recognition is restricted on this device."
                case .notDetermined:
                    self?.hasPermission = false
                    self?.errorMessage = "Speech recognition permission not determined."
                @unknown default:
                    self?.hasPermission = false
                    self?.errorMessage = "Unknown speech recognition authorization status."
                }
            }
        }
    }
    
    func transcribeAudio(from url: URL, completion: @escaping (Result<String, Error>) -> Void) {
        // Add a small delay to ensure the audio file is fully written
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.performTranscription(from: url, useOnDevice: true, completion: completion)
        }
    }
    
    private func performTranscription(from url: URL, useOnDevice: Bool, completion: @escaping (Result<String, Error>) -> Void) {
        guard hasPermission else {
            let error = NSError(domain: "SpeechRecognitionManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Speech recognition permission not granted"])
            completion(.failure(error))
            return
        }
        
        guard let speechRecognizer = speechRecognizer else {
            let error = NSError(domain: "SpeechRecognitionManager", code: 2, userInfo: [NSLocalizedDescriptionKey: "Speech recognizer not available"])
            completion(.failure(error))
            return
        }
        
        guard speechRecognizer.isAvailable else {
            let error = NSError(domain: "SpeechRecognitionManager", code: 3, userInfo: [NSLocalizedDescriptionKey: "Speech recognizer is not available. This might be due to network connectivity issues or device limitations."])
            completion(.failure(error))
            return
        }
        
        // Cancel any existing task
        recognitionTask?.cancel()
        recognitionTask = nil
        
        // Verify audio file exists and validate it
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: url.path) else {
            let error = NSError(domain: "SpeechRecognitionManager", code: 4, userInfo: [NSLocalizedDescriptionKey: "Audio file not found at path: \(url.path)"])
            completion(.failure(error))
            return
        }
        
        // Check file size
        do {
            let attributes = try fileManager.attributesOfItem(atPath: url.path)
            let fileSize = attributes[.size] as? Int64 ?? 0
            print("Audio file validation - Size: \(fileSize) bytes, Path: \(url.path)")
            
            guard fileSize > 1000 else { // At least 1KB
                let error = NSError(domain: "SpeechRecognitionManager", code: 6, userInfo: [NSLocalizedDescriptionKey: "Audio file is too small (\(fileSize) bytes). Please record a longer audio sample."])
                completion(.failure(error))
                return
            }
        } catch {
            let validationError = NSError(domain: "SpeechRecognitionManager", code: 7, userInfo: [NSLocalizedDescriptionKey: "Could not validate audio file: \(error.localizedDescription)"])
            completion(.failure(validationError))
            return
        }
        
        // Test if the file can be opened by AVFoundation
        let asset = AVURLAsset(url: url)
        let duration = asset.duration
        print("Audio file duration: \(CMTimeGetSeconds(duration)) seconds")
        
        guard CMTimeGetSeconds(duration) > 0.1 else {
            let error = NSError(domain: "SpeechRecognitionManager", code: 8, userInfo: [NSLocalizedDescriptionKey: "Audio file appears to be empty or corrupted. Duration: \(CMTimeGetSeconds(duration)) seconds"])
            completion(.failure(error))
            return
        }
        
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        
        // Configure recognition mode
        if useOnDevice && speechRecognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
            print("Attempting on-device speech recognition")
        } else {
            request.requiresOnDeviceRecognition = false
            print("Attempting cloud-based speech recognition")
        }
        
        isTranscribing = true
        errorMessage = nil
        
        recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                
                if let error = error {
                    self.isTranscribing = false
                    self.recognitionTask = nil
                    
                    // Handle specific error codes
                    let nsError = error as NSError
                    print("Speech recognition error: \(error)")
                    print("Error domain: \(nsError.domain), code: \(nsError.code)")
                    print("Recognition mode: \(useOnDevice ? "on-device" : "cloud-based")")
                    
                    // If on-device failed with error 1101 and we haven't tried cloud yet, try cloud
                    if nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 1101 && useOnDevice {
                        print("On-device recognition failed, trying cloud-based recognition...")
                        self.performTranscription(from: url, useOnDevice: false, completion: completion)
                        return
                    }
                    
                    var userFriendlyMessage = "Speech recognition failed: \(error.localizedDescription)"
                    
                    if nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 1101 {
                        userFriendlyMessage = "Speech recognition service is not available. This may be due to:\n• Network connectivity issues\n• Device limitations\n• Audio format incompatibility\n\nTry recording a new, longer audio sample."
                    } else if nsError.code == 216 {
                        userFriendlyMessage = "Speech recognition request was cancelled."
                    } else if nsError.code == 203 {
                        userFriendlyMessage = "Speech recognition failed. The audio may be too quiet or unclear."
                    }
                    
                    self.errorMessage = userFriendlyMessage
                    completion(.failure(error))
                    return
                }
                
                if let result = result {
                    if result.isFinal {
                        self.isTranscribing = false
                        self.recognitionTask = nil
                        
                        let transcript = result.bestTranscription.formattedString
                        if transcript.isEmpty {
                            let emptyError = NSError(domain: "SpeechRecognitionManager", code: 5, userInfo: [NSLocalizedDescriptionKey: "No speech was detected in the audio file. Please ensure the audio contains clear speech."])
                            completion(.failure(emptyError))
                        } else {
                            print("Transcription successful: \(transcript.prefix(50))...")
                            completion(.success(transcript))
                        }
                    }
                }
            }
        }
    }
    
    func cancelTranscription() {
        recognitionTask?.cancel()
        recognitionTask = nil
        isTranscribing = false
    }
}
