//
//  StorageManager.swift
//  MeetingAssistant
//
//  Created by Assistant on 8/25/25.
//

import Foundation
import Combine

class StorageManager: ObservableObject {
    static let shared = StorageManager()
    
    private let meetingsKey = "SavedMeetings"
    private let settingsKey = "AppSettings"
    private let documentsDirectory: URL
    
    @Published var isLoading = false
    @Published var lastSyncDate: Date?
    
    private init() {
        documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        print("📱 StorageManager initialized. Documents directory: \(documentsDirectory.path)")
    }
    
    // MARK: - Meeting Storage
    
    func saveMeetings(_ meetings: [Meeting]) {
        isLoading = true
        
        DispatchQueue.global(qos: .background).async { [weak self] in
            do {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                let data = try encoder.encode(meetings)
                
                UserDefaults.standard.set(data, forKey: self?.meetingsKey ?? "SavedMeetings")
                
                DispatchQueue.main.async {
                    self?.isLoading = false
                    self?.lastSyncDate = Date()
                    print("💾 Successfully saved \(meetings.count) meetings to device storage")
                }
                
            } catch {
                DispatchQueue.main.async {
                    self?.isLoading = false
                    print("❌ Failed to save meetings: \(error.localizedDescription)")
                }
            }
        }
    }
    
    func loadMeetings() -> [Meeting] {
        guard let data = UserDefaults.standard.data(forKey: meetingsKey) else {
            print("📱 No saved meetings found")
            return []
        }
        
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let meetings = try decoder.decode([Meeting].self, from: data)
            print("📱 Successfully loaded \(meetings.count) meetings from device storage")
            return meetings
        } catch {
            print("❌ Failed to load meetings: \(error.localizedDescription)")
            return []
        }
    }
    
    func deleteMeetingFiles(for meeting: Meeting) {
        // Clean up audio file
        if let audioURL = meeting.audioFileURL {
            try? FileManager.default.removeItem(at: audioURL)
            print("🗑️ Deleted audio file: \(audioURL.lastPathComponent)")
        }
    }
    
    // MARK: - Settings Storage
    
    func saveAppSettings(_ settings: AppSettings) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(settings)
            UserDefaults.standard.set(data, forKey: settingsKey)
            print("⚙️ App settings saved to device storage")
        } catch {
            print("❌ Failed to save app settings: \(error.localizedDescription)")
        }
    }
    
    func loadAppSettings() -> AppSettings? {
        guard let data = UserDefaults.standard.data(forKey: settingsKey) else {
            print("⚙️ No saved app settings found, using defaults")
            return nil
        }
        
        do {
            let decoder = JSONDecoder()
            let settings = try decoder.decode(AppSettings.self, from: data)
            print("⚙️ App settings loaded from device storage")
            return settings
        } catch {
            print("❌ Failed to load app settings: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Device Info & Storage Stats
    
    func getStorageInfo() -> StorageInfo {
        let fileManager = FileManager.default
        
        do {
            let documentsContents = try fileManager.contentsOfDirectory(at: documentsDirectory, includingPropertiesForKeys: [.fileSizeKey], options: [])
            
            var totalSize: Int64 = 0
            var audioFileCount = 0
            
            for fileURL in documentsContents {
                if fileURL.pathExtension.lowercased() == "wav" {
                    audioFileCount += 1
                }
                
                if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
                   let fileSize = resourceValues.fileSize {
                    totalSize += Int64(fileSize)
                }
            }
            
            return StorageInfo(
                totalFiles: documentsContents.count,
                audioFiles: audioFileCount,
                totalSizeBytes: totalSize,
                documentsPath: documentsDirectory.path
            )
            
        } catch {
            print("❌ Failed to get storage info: \(error.localizedDescription)")
            return StorageInfo(totalFiles: 0, audioFiles: 0, totalSizeBytes: 0, documentsPath: documentsDirectory.path)
        }
    }
    
    func clearAllData() {
        // Clear UserDefaults
        UserDefaults.standard.removeObject(forKey: meetingsKey)
        UserDefaults.standard.removeObject(forKey: settingsKey)
        
        // Clear audio files
        do {
            let fileManager = FileManager.default
            let documentsContents = try fileManager.contentsOfDirectory(at: documentsDirectory, includingPropertiesForKeys: nil, options: [])
            
            for fileURL in documentsContents {
                if fileURL.pathExtension.lowercased() == "wav" {
                    try fileManager.removeItem(at: fileURL)
                }
            }
            
            print("🗑️ All app data cleared from device storage")
            
        } catch {
            print("❌ Failed to clear audio files: \(error.localizedDescription)")
        }
    }
}

// MARK: - Supporting Models

struct AppSettings: Codable {
    var selectedAIProvider: String
    var useAI: Bool
    var openAIAPIKey: String?
    var geminiAPIKey: String?
    var autoSummarize: Bool
    var keepAudioFiles: Bool
    var maxStoredMeetings: Int
    
    static let defaultSettings = AppSettings(
        selectedAIProvider: "gemini",
        useAI: true,
        openAIAPIKey: nil,
        geminiAPIKey: nil,
        autoSummarize: true,
        keepAudioFiles: true,
        maxStoredMeetings: 100
    )
}

struct StorageInfo {
    let totalFiles: Int
    let audioFiles: Int
    let totalSizeBytes: Int64
    let documentsPath: String
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: totalSizeBytes)
    }
}
