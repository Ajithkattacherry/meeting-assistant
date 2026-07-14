//
//  MeetingSummaryView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI

struct MeetingSummaryView: View {
    let summary: MeetingSummary
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                // Header with stats
                summaryHeaderView
                
                // Overview Section
                overviewSection
                
                // Sentiment Analysis
                sentimentSection
                
                // Key Topics
                if !summary.keyTopics.isEmpty {
                    keyTopicsSection
                }
                
                // Action Items
                if !summary.actionItems.isEmpty {
                    actionItemsSection
                }
                
                // Decisions Made
                if !summary.decisions.isEmpty {
                    decisionsSection
                }
                
                // Next Steps
                if !summary.nextSteps.isEmpty {
                    nextStepsSection
                }
                
                // Participants
                if !summary.participants.isEmpty {
                    participantsSection
                }
            }
            .padding()
        }
    }
    
    // MARK: - Header
    private var summaryHeaderView: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "doc.text.fill")
                    .font(.largeTitle)
                    .foregroundColor(.blue)
                
                Text("Meeting Summary")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
            }
            
            // Quick stats
            HStack(spacing: 20) {
                StatCard(
                    title: "Duration",
                    value: "\(summary.estimatedDuration) min",
                    icon: "clock.fill",
                    color: .blue
                )
                
                StatCard(
                    title: "Words",
                    value: "\(summary.wordCount)",
                    icon: "text.bubble.fill",
                    color: .green
                )
                
                StatCard(
                    title: "Topics",
                    value: "\(summary.keyTopics.count)",
                    icon: "tag.fill",
                    color: .orange
                )
                
                Spacer()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .gray.opacity(0.1), radius: 5, x: 0, y: 2)
    }
    
    // MARK: - Overview Section
    private var overviewSection: some View {
        SummarySection(
            title: "Overview",
            icon: "doc.text",
            color: .blue
        ) {
            Text(summary.overview)
                .font(.body)
                .lineSpacing(4)
        }
    }
    
    // MARK: - Sentiment Section
    private var sentimentSection: some View {
        SummarySection(
            title: "Meeting Sentiment",
            icon: summary.sentiment.overall.icon,
            color: Color(summary.sentiment.overall.color)
        ) {
            HStack {
                Label(
                    summary.sentiment.overall.rawValue,
                    systemImage: summary.sentiment.overall.icon
                )
                .font(.headline)
                .foregroundColor(Color(summary.sentiment.overall.color))
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Confidence")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(Int(summary.sentiment.confidence * 100))%")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
            }
            .padding()
            .background(Color(summary.sentiment.overall.color).opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
    
    // MARK: - Key Topics Section
    private var keyTopicsSection: some View {
        SummarySection(
            title: "Key Topics",
            icon: "tag.fill",
            color: .orange
        ) {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 100), spacing: 8)
            ], spacing: 8) {
                ForEach(summary.keyTopics, id: \.self) { topic in
                    Text(topic)
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.orange.opacity(0.1))
                        .foregroundColor(.orange)
                        .clipShape(Capsule())
                }
            }
        }
    }
    
    // MARK: - Action Items Section
    private var actionItemsSection: some View {
        SummarySection(
            title: "Action Items",
            icon: "checkmark.square.fill",
            color: .red
        ) {
            VStack(spacing: 12) {
                ForEach(summary.actionItems) { item in
                    ActionItemRow(item: item)
                }
            }
        }
    }
    
    // MARK: - Decisions Section
    private var decisionsSection: some View {
        SummarySection(
            title: "Decisions Made",
            icon: "checkmark.circle.fill",
            color: .green
        ) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(summary.decisions.enumerated()), id: \.offset) { index, decision in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                        
                        Text(decision)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Spacer()
                    }
                }
            }
        }
    }
    
    // MARK: - Next Steps Section
    private var nextStepsSection: some View {
        SummarySection(
            title: "Next Steps",
            icon: "arrow.right.circle.fill",
            color: .purple
        ) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(summary.nextSteps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(width: 20, height: 20)
                            .background(Color.purple)
                            .clipShape(Circle())
                        
                        Text(step)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Spacer()
                    }
                }
            }
        }
    }
    
    // MARK: - Participants Section
    private var participantsSection: some View {
        SummarySection(
            title: "Participants",
            icon: "person.3.fill",
            color: .indigo
        ) {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 80), spacing: 8)
            ], spacing: 8) {
                ForEach(summary.participants, id: \.self) { participant in
                    HStack {
                        Image(systemName: "person.fill")
                            .font(.caption)
                        Text(participant)
                            .font(.caption)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.indigo.opacity(0.1))
                    .foregroundColor(.indigo)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
    }
}

// MARK: - Supporting Views

struct SummarySection<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    let content: () -> Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(color)
                
                Spacer()
            }
            
            content()
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .gray.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(minWidth: 70)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct ActionItemRow: View {
    let item: MeetingSummary.ActionItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Priority indicator
            Image(systemName: item.priority.icon)
                .foregroundColor(Color(item.priority.color))
                .font(.caption)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.task)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                
                HStack {
                    // Priority badge
                    Text(item.priority.rawValue)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(item.priority.color).opacity(0.2))
                        .foregroundColor(Color(item.priority.color))
                        .clipShape(Capsule())
                    
                    if let assignee = item.assignee {
                        Text("→ \(assignee)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Preview
#Preview {
    NavigationView {
        MeetingSummaryView(summary: MeetingSummary(
            overview: "This was a productive team meeting where we discussed the upcoming product launch, reviewed current project timelines, and addressed several key challenges facing the development team.",
            keyTopics: ["Product Launch", "Timeline Review", "Development", "Budget", "Marketing", "Resources"],
            actionItems: [
                MeetingSummary.ActionItem(task: "Complete user testing by Friday", assignee: "Sarah", priority: .high),
                MeetingSummary.ActionItem(task: "Prepare marketing materials", assignee: "Mike", priority: .medium),
                MeetingSummary.ActionItem(task: "Schedule follow-up meeting", assignee: nil, priority: .low)
            ],
            decisions: [
                "We will proceed with the launch date of March 15th",
                "Budget approved for additional marketing spend",
                "John will lead the final testing phase"
            ],
            participants: ["John", "Sarah", "Mike", "Emily"],
            nextSteps: [
                "Finalize product documentation",
                "Begin pre-launch marketing campaign",
                "Conduct final security review"
            ],
            wordCount: 1250,
            estimatedDuration: 8,
            sentiment: MeetingSummary.SentimentAnalysis(
                overall: .positive,
                confidence: 0.85
            )
        ))
        .navigationTitle("Summary")
    }
}
