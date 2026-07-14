//
//  AudioPlaybackManager.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation
import AVFoundation
import Combine

class AudioPlaybackManager: NSObject, ObservableObject {
    @Published var isPlaying = false
    @Published var isPaused = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var playbackRate: Float = 1.0
    @Published var hasError = false
    @Published var errorMessage: String?
    
    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?
    private var audioURL: URL?
    
    override init() {
        super.init()
        setupAudioSession()
    }
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.allowBluetooth, .allowBluetoothA2DP])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session for playback: \(error)")
        }
    }
    
    func loadAudio(from url: URL) {
        stopPlayback()
        audioURL = url
        
        guard FileManager.default.fileExists(atPath: url.path) else {
            setError("Audio file not found")
            return
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.prepareToPlay()
            audioPlayer?.enableRate = true
            
            duration = audioPlayer?.duration ?? 0
            currentTime = 0
            hasError = false
            errorMessage = nil
            
            print("Audio loaded successfully. Duration: \(duration) seconds")
        } catch {
            setError("Failed to load audio: \(error.localizedDescription)")
        }
    }
    
    func play() {
        guard let player = audioPlayer else {
            setError("No audio loaded")
            return
        }
        
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            player.rate = playbackRate
            player.play()
            
            isPlaying = true
            isPaused = false
            startProgressTimer()
            
        } catch {
            setError("Failed to start playback: \(error.localizedDescription)")
        }
    }
    
    func pause() {
        audioPlayer?.pause()
        isPlaying = false
        isPaused = true
        stopProgressTimer()
    }
    
    func stopPlayback() {
        audioPlayer?.stop()
        audioPlayer?.currentTime = 0
        
        isPlaying = false
        isPaused = false
        currentTime = 0
        stopProgressTimer()
    }
    
    func seek(to time: TimeInterval) {
        guard let player = audioPlayer else { return }
        
        let clampedTime = max(0, min(time, duration))
        player.currentTime = clampedTime
        currentTime = clampedTime
    }
    
    func setPlaybackRate(_ rate: Float) {
        playbackRate = max(0.5, min(2.0, rate)) // Limit between 0.5x and 2.0x
        audioPlayer?.rate = playbackRate
    }
    
    func skipForward(_ seconds: TimeInterval = 15) {
        seek(to: currentTime + seconds)
    }
    
    func skipBackward(_ seconds: TimeInterval = 15) {
        seek(to: currentTime - seconds)
    }
    
    private func startProgressTimer() {
        stopProgressTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updateProgress()
        }
    }
    
    private func stopProgressTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateProgress() {
        guard let player = audioPlayer, isPlaying else { return }
        currentTime = player.currentTime
    }
    
    private func setError(_ message: String) {
        hasError = true
        errorMessage = message
        isPlaying = false
        isPaused = false
        print("AudioPlaybackManager Error: \(message)")
    }
    
    // MARK: - Computed Properties
    
    var formattedCurrentTime: String {
        formatTime(currentTime)
    }
    
    var formattedDuration: String {
        formatTime(duration)
    }
    
    var progress: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let totalSeconds = Int(time)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    deinit {
        stopProgressTimer()
        audioPlayer?.stop()
    }
}

// MARK: - AVAudioPlayerDelegate

extension AudioPlaybackManager: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.isPlaying = false
            self?.isPaused = false
            self?.currentTime = 0
            self?.stopProgressTimer()
            
            // Reset to beginning
            player.currentTime = 0
        }
    }
    
    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        DispatchQueue.main.async { [weak self] in
            self?.setError("Audio decode error: \(error?.localizedDescription ?? "Unknown error")")
        }
    }
}
