//
//  AIProviderSelectionView.swift
//  MeetingAssistant
//
//  AI Provider Selection and Configuration View
//

import SwiftUI

struct AIProviderSelectionView: View {
    @ObservedObject var summarizationManager: SummarizationManager
    @State private var showingOpenAIConfig = false
    @State private var showingGeminiConfig = false
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "cpu.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("Choose AI Provider")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Select your preferred AI service for intelligent meeting summaries")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    
                    // AI Provider Options
                    VStack(spacing: 16) {
                        ForEach(SummarizationManager.AIProvider.allCases, id: \.self) { provider in
                            AIProviderCard(
                                provider: provider,
                                isSelected: summarizationManager.selectedProvider == provider,
                                onSelect: { 
                                    summarizationManager.setAIProvider(provider)
                                    handleProviderSelection(provider)
                                }
                            )
                        }
                    }
                    
                    // Current Status
                    if summarizationManager.useAI {
                        VStack(spacing: 8) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("AI Enabled")
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                            
                            HStack {
                                Text("Current: \(summarizationManager.selectedProvider.rawValue)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                            }
                        }
                        .padding()
                        .background(Color.green.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    
                    // Toggle AI
                    VStack(spacing: 12) {
                        Button(summarizationManager.useAI ? "Disable AI (Use Basic Mode)" : "Enable AI") {
                            summarizationManager.toggleAI()
                        }
                        .foregroundColor(summarizationManager.useAI ? .red : .blue)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background((summarizationManager.useAI ? Color.red : Color.blue).opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("AI Settings")
            .navigationBarItems(trailing: Button("Done") {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .sheet(isPresented: $showingOpenAIConfig) {
            OpenAIConfigurationView()
        }
        .sheet(isPresented: $showingGeminiConfig) {
            GeminiConfigurationView()
        }
    }
    
    private func handleProviderSelection(_ provider: SummarizationManager.AIProvider) {
        switch provider {
        case .openai:
            showingOpenAIConfig = true
        case .gemini:
            showingGeminiConfig = true
        case .appleLocal:
            // No configuration needed for Apple Local AI
            break
        }
    }
}

struct AIProviderCard: View {
    let provider: SummarizationManager.AIProvider
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 16) {
                // Provider Icon
                VStack {
                    Image(systemName: provider.icon)
                        .font(.system(size: 32))
                        .foregroundColor(isSelected ? .white : .blue)
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundColor(.white)
                    }
                }
                .frame(width: 60)
                
                // Provider Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(provider.rawValue)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(isSelected ? .white : .primary)
                    
                    Text(provider.description)
                        .font(.caption)
                        .foregroundColor(isSelected ? Color.white.opacity(0.9) : .secondary)
                    
                    // Status badges
                    HStack(spacing: 8) {
                        if !provider.isAPIRequired {
                            Text("FREE")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(isSelected ? Color.white.opacity(0.3) : Color.green.opacity(0.2))
                                .foregroundColor(isSelected ? .white : .green)
                                .clipShape(Capsule())
                        } else {
                            Text("API KEY")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(isSelected ? Color.white.opacity(0.3) : Color.orange.opacity(0.2))
                                .foregroundColor(isSelected ? .white : .orange)
                                .clipShape(Capsule())
                        }
                        
                        if provider == .appleLocal {
                            Text("OFFLINE")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(isSelected ? Color.white.opacity(0.3) : Color.purple.opacity(0.2))
                                .foregroundColor(isSelected ? .white : .purple)
                                .clipShape(Capsule())
                        }
                    }
                }
                
                Spacer()
                
                // Selection indicator
                if isSelected {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                } else {
                    Image(systemName: "arrow.right.circle")
                        .font(.title2)
                        .foregroundColor(.gray)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue : Color(.systemBackground))
                    .shadow(color: .gray.opacity(isSelected ? 0.3 : 0.1), radius: 5, x: 0, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.gray.opacity(0.2), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Individual Configuration Views

struct OpenAIConfigurationView: View {
    @State private var apiKey = ""
    @State private var isValid = false
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "brain")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                    
                    Text("OpenAI ChatGPT Setup")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("API Key")
                            .font(.headline)
                        
                        SecureField("sk-...", text: $apiKey)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .onChange(of: apiKey) { value in
                                isValid = value.hasPrefix("sk-") && value.count > 20
                            }
                        
                        Text("Get your free API key from platform.openai.com")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Button("Save & Use OpenAI") {
                        UserDefaults.standard.set(apiKey, forKey: "OpenAI_API_Key")
                        presentationMode.wrappedValue.dismiss()
                    }
                    .disabled(!isValid)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(isValid ? Color.blue : Color.gray)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    
                    Button("Open OpenAI Platform") {
                        if let url = URL(string: "https://platform.openai.com/api-keys") {
                            UIApplication.shared.open(url)
                        }
                    }
                    .foregroundColor(.blue)
                }
                .padding()
            }
            .navigationTitle("OpenAI Setup")
            .navigationBarItems(trailing: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .onAppear {
            apiKey = UserDefaults.standard.string(forKey: "OpenAI_API_Key") ?? ""
            isValid = apiKey.hasPrefix("sk-") && apiKey.count > 20
        }
    }
}

struct GeminiConfigurationView: View {
    @State private var apiKey = ""
    @State private var isValid = false
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 50))
                        .foregroundColor(.purple)
                    
                    Text("Google Gemini Setup")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("API Key")
                            .font(.headline)
                        
                        SecureField("AIza...", text: $apiKey)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .onChange(of: apiKey) { value in
                                isValid = value.hasPrefix("AIza") && value.count > 20
                            }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("🎉 FREE Tier Available!")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.green)
                            
                            Text("• 15 requests per minute")
                            Text("• 1 million tokens per month")
                            Text("• Perfect for personal use")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        
                        Text("Get your free API key from aistudio.google.com")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    
                    Button("Save & Use Gemini") {
                        UserDefaults.standard.set(apiKey, forKey: "Gemini_API_Key")
                        presentationMode.wrappedValue.dismiss()
                    }
                    .disabled(!isValid)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(isValid ? Color.purple : Color.gray)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    
                    Button("Open Google AI Studio") {
                        if let url = URL(string: "https://aistudio.google.com/app/apikey") {
                            UIApplication.shared.open(url)
                        }
                    }
                    .foregroundColor(.purple)
                }
                .padding()
            }
            .navigationTitle("Gemini Setup")
            .navigationBarItems(trailing: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .onAppear {
            apiKey = UserDefaults.standard.string(forKey: "Gemini_API_Key") ?? ""
            isValid = apiKey.hasPrefix("AIza") && apiKey.count > 20
        }
    }
}

#Preview {
    AIProviderSelectionView(summarizationManager: SummarizationManager())
}
