//
//  APIConfigurationView.swift
//  MeetingAssistant
//
//  Created by Ajith Antony on 8/25/25.
//

import SwiftUI

struct APIConfigurationView: View {
    @State private var apiKey: String = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isAPIKeyValid = false
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("AI Configuration")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Set up ChatGPT integration for intelligent meeting summaries")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    
                    // API Key Configuration
                    VStack(alignment: .leading, spacing: 16) {
                        Text("OpenAI API Key")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            SecureField("Enter your OpenAI API key", text: $apiKey)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .onChange(of: apiKey) { newValue in
                                    validateAPIKey(newValue)
                                }
                            
                            if isAPIKeyValid {
                                Label("API key format looks valid", systemImage: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            } else if !apiKey.isEmpty {
                                Label("Invalid API key format", systemImage: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                        
                        // Instructions
                        VStack(alignment: .leading, spacing: 12) {
                            Text("How to get your API key:")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top) {
                                    Text("1.")
                                        .fontWeight(.semibold)
                                    Text("Go to platform.openai.com")
                                }
                                
                                HStack(alignment: .top) {
                                    Text("2.")
                                        .fontWeight(.semibold)
                                    Text("Create an account or sign in")
                                }
                                
                                HStack(alignment: .top) {
                                    Text("3.")
                                        .fontWeight(.semibold)
                                    Text("Navigate to API Keys section")
                                }
                                
                                HStack(alignment: .top) {
                                    Text("4.")
                                        .fontWeight(.semibold)
                                    Text("Create a new API key")
                                }
                                
                                HStack(alignment: .top) {
                                    Text("5.")
                                        .fontWeight(.semibold)
                                    Text("Copy and paste it here")
                                }
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .gray.opacity(0.1), radius: 5, x: 0, y: 2)
                    
                    // Pricing Information
                    VStack(alignment: .leading, spacing: 16) {
                        Text("💰 Pricing Information")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("GPT-4o-mini (Recommended)")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            Text("• Very cost-effective for summaries")
                            Text("• ~$0.01-0.02 per meeting summary")
                            Text("• Excellent quality for meeting analysis")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        
                        Text("Your first $5 of usage is typically free for new OpenAI accounts.")
                            .font(.caption)
                            .foregroundColor(.green)
                            .padding(.top, 8)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .gray.opacity(0.1), radius: 5, x: 0, y: 2)
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        Button(action: saveAPIKey) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Save API Key")
                            }
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(isAPIKeyValid ? Color.green : Color.gray)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(!isAPIKeyValid)
                        
                        Button("Open OpenAI Platform") {
                            openOpenAIPlatform()
                        }
                        .foregroundColor(.blue)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        
                        Button("Skip for Now (Use Basic Summaries)") {
                            skipConfiguration()
                        }
                        .foregroundColor(.secondary)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.secondary.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("AI Setup")
            .navigationBarItems(trailing: Button("Done") {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .alert(isPresented: $showingAlert) {
            Alert(title: Text("Configuration"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
        .onAppear {
            loadExistingAPIKey()
        }
    }
    
    private func validateAPIKey(_ key: String) {
        // Basic validation for OpenAI API key format
        isAPIKeyValid = key.hasPrefix("sk-") && key.count > 20
    }
    
    private func saveAPIKey() {
        // In a production app, you should use Keychain for secure storage
        UserDefaults.standard.set(apiKey, forKey: "OpenAI_API_Key")
        
        // Set environment variable for the current session
        setenv("OPENAI_API_KEY", apiKey, 1)
        
        alertMessage = "API key saved successfully! You can now use AI-powered meeting summaries."
        showingAlert = true
    }
    
    private func loadExistingAPIKey() {
        if let savedKey = UserDefaults.standard.string(forKey: "OpenAI_API_Key") {
            apiKey = savedKey
            validateAPIKey(savedKey)
            
            // Set environment variable
            setenv("OPENAI_API_KEY", savedKey, 1)
        }
    }
    
    private func openOpenAIPlatform() {
        if let url = URL(string: "https://platform.openai.com/api-keys") {
            UIApplication.shared.open(url)
        }
    }
    
    private func skipConfiguration() {
        presentationMode.wrappedValue.dismiss()
    }
}

#Preview {
    APIConfigurationView()
}
