//
//  StorageInfoView.swift
//  MeetingAssistant
//
//  Created by Assistant on 8/25/25.
//

import SwiftUI

struct StorageInfoView: View {
    @ObservedObject var meetingStore: MeetingStore
    @ObservedObject var storageManager = StorageManager.shared
    @State private var storageInfo: StorageInfo?
    @State private var showingClearAlert = false
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            List {
                // Storage Statistics
                Section("Offline Storage") {
                    VStack(alignment: .leading, spacing: 8) {
                        if let info = storageInfo {
                            HStack {
                                Image(systemName: "folder.fill")
                                    .foregroundColor(.blue)
                                VStack(alignment: .leading) {
                                    Text("Total Storage Used")
                                        .font(.headline)
                                    Text(info.formattedSize)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            
                            HStack {
                                Image(systemName: "doc.fill")
                                    .foregroundColor(.orange)
                                VStack(alignment: .leading) {
                                    Text("Total Files")
                                        .font(.headline)
                                    Text("\(info.totalFiles) files")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            
                            HStack {
                                Image(systemName: "waveform")
                                    .foregroundColor(.purple)
                                VStack(alignment: .leading) {
                                    Text("Audio Recordings")
                                        .font(.headline)
                                    Text("\(info.audioFiles) recordings")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            
                            HStack {
                                Image(systemName: "list.bullet.clipboard")
                                    .foregroundColor(.green)
                                VStack(alignment: .leading) {
                                    Text("Saved Meetings")
                                        .font(.headline)
                                    Text("\(meetingStore.meetings.count) meetings")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                        } else {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Loading storage info...")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // Sync Status
                Section("Sync Status") {
                    HStack {
                        Image(systemName: "icloud.and.arrow.down.fill")
                            .foregroundColor(.blue)
                        VStack(alignment: .leading) {
                            Text("Offline Mode")
                                .font(.headline)
                            Text("All data stored locally on device")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                    
                    if let syncDate = storageManager.lastSyncDate {
                        HStack {
                            Image(systemName: "clock.fill")
                                .foregroundColor(.orange)
                            VStack(alignment: .leading) {
                                Text("Last Saved")
                                    .font(.headline)
                                Text(syncDate, style: .relative)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                    }
                }
                
                // Storage Actions
                Section("Storage Actions") {
                    Button(action: {
                        refreshStorageInfo()
                        meetingStore.syncWithStorage()
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(.blue)
                            Text("Refresh Storage Info")
                            Spacer()
                        }
                    }
                    
                    Button(action: {
                        showingClearAlert = true
                    }) {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundColor(.red)
                            Text("Clear All Data")
                            Spacer()
                        }
                    }
                }
                
                // Storage Path Info
                Section("Storage Location") {
                    if let info = storageInfo {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Documents Folder")
                                .font(.headline)
                            Text(info.documentsPath)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(3)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Offline Storage")
            .navigationBarItems(trailing: Button("Done") {
                presentationMode.wrappedValue.dismiss()
            })
            .onAppear {
                refreshStorageInfo()
            }
            .alert("Clear All Data", isPresented: $showingClearAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Clear All", role: .destructive) {
                    meetingStore.clearAllData()
                    refreshStorageInfo()
                }
            } message: {
                Text("This will permanently delete all meetings, recordings, and app data. This action cannot be undone.")
            }
        }
    }
    
    private func refreshStorageInfo() {
        storageInfo = meetingStore.getStorageInfo()
    }
}

#Preview {
    StorageInfoView(meetingStore: MeetingStore())
}
