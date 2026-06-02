import SwiftUI

// ==========================================
// 1. DATA MODELS (Perfect Backend Alignment)
// ==========================================
 

// ==========================================
// 2. MAIN PROFILE INTERFACE MODULE
// ==========================================
struct ProfileSettingsView: View {
    @Binding var isUserLoggedIn: Bool
    @State private var userIdString: String = ""
    @State private var username: String = ""
    @State private var email: String = ""
    @State private var mobile: String = ""
    @State private var isLoadingProfile = false
    
    private let apiBaseURL = "http://172.22.10.176:5299/api"
    private var token: String {
        UserDefaults.standard.string(forKey: "token") ?? ""
    }
    
    let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    
    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(spacing: 20) {
                        
                        // --- PROFILE HERO CARD ---
                        VStack(spacing: 14) {
                            ZStack(alignment: .bottomTrailing) {
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.system(size: 84))
                                    .foregroundColor(brandColor)
                                
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(.blue)
                                    .background(Circle().fill(Color.white))
                                    .offset(x: -2, y: -2)
                            }
                            .padding(.top, 10)
                            
                            VStack(spacing: 4) {
                                Text(username.isEmpty ? "TickTock Shopper" : username)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.primary)
                                
                                Text(email.isEmpty ? "Syncing credentials..." : email)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            
                            HStack {
                                Spacer()
                                VStack(spacing: 2) {
                                    Text("Member").font(.system(size: 11, weight: .bold)).foregroundColor(.secondary)
                                    Text("Premium").font(.system(size: 13, weight: .bold)).foregroundColor(brandColor)
                                }
                                Spacer()
                                Divider().frame(height: 24)
                                Spacer()
                                VStack(spacing: 2) {
                                    Text("User Tag").font(.system(size: 11, weight: .bold)).foregroundColor(.secondary)
                                    Text("#\(userIdString.isEmpty ? "00" : userIdString)").font(.system(size: 13, weight: .bold)).foregroundColor(.primary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 10)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .padding(.horizontal, 14)
                        }
                        .padding(.vertical, 20)
                        .frame(maxWidth: .infinity)
                        .background(Color(.systemBackground))
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
                        .padding(.horizontal)
                        .padding(.top, 10)
                        
                        // --- ACCOUNT DATABASE DETAILS ---
                        VStack(alignment: .leading, spacing: 0) {
                            Text("ACCOUNT DETAILS")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.secondary)
                                .padding(.leading, 24)
                                .padding(.bottom, 8)
                            
                            VStack(spacing: 0) {
                                ProfileInformationRow(icon: "number", title: "User Reference ID", value: userIdString.isEmpty ? "Fetching..." : "ID-\(userIdString)", brandColor: brandColor)
                                Divider().padding(.leading, 50)
                                ProfileInformationRow(icon: "person", title: "Full Name Registration", value: username.isEmpty ? "Guest Profile" : username, brandColor: brandColor)
                                Divider().padding(.leading, 50)
                                ProfileInformationRow(icon: "envelope", title: "Email Workspace", value: email.isEmpty ? "Not available" : email, brandColor: brandColor)
                                Divider().padding(.leading, 50)
                                ProfileInformationRow(icon: "phone", title: "Contact Number", value: mobile.isEmpty ? "Not Provided" : mobile, brandColor: brandColor)
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(16)
                            .padding(.horizontal)
                        }
                        
                        // --- PREFERENCES UTILITY LINKS ---
                        VStack(alignment: .leading, spacing: 0) {
                            Text("PREFERENCES")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.secondary)
                                .padding(.leading, 24)
                                .padding(.bottom, 8)
                                .padding(.top, 10)
                            
                            VStack(spacing: 0) {
                                NavigationLink(destination: OrderHistoryView(apiBaseURL: apiBaseURL, token: token)) {
                                    NavigationRowLink(icon: "bag", title: "My Order History")
                                }
                                Divider().padding(.leading, 50)
                                
                                NavigationLink(destination: Text("Manage Shipping Addresses")) {
                                    NavigationRowLink(icon: "mappin.and.ellipse", title: "Manage Shipping Addresses")
                                }
                                Divider().padding(.leading, 50)
                                
                                NavigationLink(destination: Text("Saved Payments")) {
                                    NavigationRowLink(icon: "creditcard", title: "Saved Payment Configurations")
                                }
                            }
                            .background(Color(.systemBackground))
                            .cornerRadius(16)
                            .padding(.horizontal)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        // --- LOGOUT TERMINATION BUTTON ---
                        Button(action: {
                            withAnimation(.spring()) {
                                UserDefaults.standard.removeObject(forKey: "UserId")
                                UserDefaults.standard.removeObject(forKey: "token")
                                isUserLoggedIn = false
                            }
                        }) {
                            HStack(spacing: 10) {
                                Image(systemName: "power")
                                    .font(.system(size: 16, weight: .bold))
                                Text("Log Out Safe Session")
                                    .font(.system(size: 15, weight: .bold))
                            }
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.08))
                            .cornerRadius(14)
                            .padding(.horizontal)
                                .padding(.top, 10)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Profile Settings")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(.systemGray6).edgesIgnoringSafeArea(.all))
            .refreshable {
                await loadUserProfile()
            }
            .task {
                await loadUserProfile()
            }
        }
    }
    
    private func loadUserProfile() async {
        guard !token.isEmpty else { return }
        guard let url = URL(string: "\(apiBaseURL)/Users/profile") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return }
            
            let profileWrapper = try JSONDecoder().decode(UserProfileWrapper.self, from: data)
            
            await MainActor.run {
                self.userIdString = String(profileWrapper.user.userId)
                self.username = profileWrapper.user.name
                self.email = profileWrapper.user.email
                self.mobile = profileWrapper.user.phoneNo ?? ""
                
                UserDefaults.standard.set(self.userIdString, forKey: "UserId")
            }
        } catch {
            print("⚠️ Profile Network Fetch Error: \(error)")
        }
    }
}

struct ProfileInformationRow: View {
    let icon: String
    let title: String
    let value: String
    let brandColor: Color
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(brandColor.opacity(0.08))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(brandColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
            }
            Spacer()
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
    }
}

struct NavigationRowLink: View {
    let icon: String
    let title: String
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.08))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
            }
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Color(.systemGray3))
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 14)
    }
}
