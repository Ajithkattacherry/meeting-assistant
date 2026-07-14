//
//  Meeting.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import Foundation
import Combine

struct Meeting: Identifiable, Codable {
    let id = UUID()
    var title: String
    var date: Date
    var duration: TimeInterval
    var audioFileURL: URL?
    var transcript: String?
    var summary: String?
    var isRecording: Bool = false
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

class MeetingStore: ObservableObject {
    @Published var meetings: [Meeting] = []
    private let storageManager = StorageManager.shared
    
    init() {
        loadMeetings()
        print("📱 MeetingStore initialized with offline storage capability")
    }
    
    func addMeeting(_ meeting: Meeting) {
        meetings.insert(meeting, at: 0)
        saveMeetings()
        print("➕ Meeting added and saved to offline storage: \(meeting.title)")
    }
    
    func updateMeeting(_ meeting: Meeting) {
        if let index = meetings.firstIndex(where: { $0.id == meeting.id }) {
            meetings[index] = meeting
            saveMeetings()
            print("✏️ Meeting updated and saved to offline storage: \(meeting.title)")
        }
    }
    
    func deleteMeeting(_ meeting: Meeting) {
        meetings.removeAll { $0.id == meeting.id }
        
        // Clean up audio file using StorageManager
        storageManager.deleteMeetingFiles(for: meeting)
        saveMeetings()
        print("🗑️ Meeting deleted and removed from offline storage: \(meeting.title)")
    }
    
    // MARK: - Offline Storage
    
    private func loadMeetings() {
        meetings = storageManager.loadMeetings()
        print("📱 Loaded \(meetings.count) meetings from offline storage")
    }
    
    private func saveMeetings() {
        storageManager.saveMeetings(meetings)
    }
    
    func syncWithStorage() {
        saveMeetings()
        print("🔄 Manual sync with offline storage completed")
    }
    
    func getStorageInfo() -> StorageInfo {
        return storageManager.getStorageInfo()
    }
    
    func clearAllData() {
        meetings.removeAll()
        storageManager.clearAllData()
        print("🗑️ All meeting data cleared from offline storage")
    }
}
