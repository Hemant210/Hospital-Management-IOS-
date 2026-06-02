import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @AppStorage("isUserLoggedIn") private var isUserLoggedIn: Bool = false
    
    // Premium Design Palette
    private let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    private let surfaceNeutral = Color(.secondarySystemBackground)
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                
                // --- PREMIUM MINIMALIST HEADER ---
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(brandColor.opacity(0.1))
                            .frame(width: 38, height: 38)
                        Image(systemName: "clock.fill")
                            .foregroundColor(brandColor)
                            .font(.system(size: 18, weight: .semibold))
                    }
                    
                    Text("Tick Tock Trends")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                
                Divider()
                
                // --- MAIN SCROLLVIEW CONTAINER ---
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // Intro Context Hero
                        VStack(spacing: 8) {
                            Text("Welcome Back")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text("Sign in to access your dashboard and records")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 24)
                        
                        // --- INTERACTIVE FORM CARD ---
                        VStack(spacing: 20) {
                            
                            // Email Layout Input Card
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Email Address")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 4)
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "envelope.fill")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(viewModel.emailError != nil ? .red : brandColor.opacity(0.7))
                                        .frame(width: 24)
                                    
                                    TextField("name@example.com", text: $viewModel.email)
                                        .font(.system(size: 15, weight: .medium))
                                        .textInputAutocapitalization(.none)
                                        .keyboardType(.emailAddress)
                                        .autocorrectionDisabled()
                                }
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                                .background(surfaceNeutral)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(viewModel.emailError != nil ? Color.red : Color.clear, lineWidth: 1.5)
                                )
                                
                                if let emailError = viewModel.emailError {
                                    Label(emailError, systemImage: "exclamationmark.circle.fill")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.red)
                                        .padding(.leading, 4)
                                        .transition(.opacity)
                                }
                            }
                            
                            // Password Layout Input Card
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Password")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 4)
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(viewModel.passwordError != nil ? .red : brandColor.opacity(0.7))
                                        .frame(width: 24)
                                    
                                    if viewModel.showPassword {
                                        TextField("Enter Password", text: $viewModel.password)
                                            .font(.system(size: 15, weight: .medium))
                                            .textInputAutocapitalization(.none)
                                            .autocorrectionDisabled()
                                    } else {
                                        SecureField("Enter Password", text: $viewModel.password)
                                            .font(.system(size: 15, weight: .medium))
                                    }
                                    
                                    Button(action: { viewModel.showPassword.toggle() }) {
                                        Image(systemName: viewModel.showPassword ? "eye.slash.fill" : "eye.fill")
                                            .font(.system(size: 15))
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                                .background(surfaceNeutral)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(viewModel.passwordError != nil ? Color.red : Color.clear, lineWidth: 1.5)
                                )
                                
                                if let passwordError = viewModel.passwordError {
                                    Label(passwordError, systemImage: "exclamationmark.circle.fill")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.red)
                                        .padding(.leading, 4)
                                        .transition(.opacity)
                                }
                                
                                
                            }
                            
                            // --- SUBMIT ACTION BUTTON ---
                            Button(action: {
                                Task {
                                    await viewModel.handleLogin()
                                    let activeUserId = UserDefaults.standard.string(forKey: "UserId") ?? "Not Set"
                                    print("🚀 LOGIN VIEW READ-OUT: The UserID stored in memory is: \(activeUserId)")
                                }
                            }) {
                                HStack(spacing: 12) {
                                    if viewModel.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        Text("Signing into session...")
                                    } else {
                                        Text("Sign In")
                                    }
                                }
                                .font(.system(size: 16, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(viewModel.isLoading ? brandColor.opacity(0.6) : brandColor)
                                .foregroundColor(.white)
                                .cornerRadius(14)
                                .shadow(color: brandColor.opacity(0.2), radius: 8, x: 0, y: 4)
                            }
                            .disabled(viewModel.isLoading)
                            .padding(.top, 8)
                            
                            // Footer Account Switcher
                            HStack(spacing: 4) {
                                Text("Don't have an account?")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.secondary)
                                
                                NavigationLink(destination: Text("Registration View UI Placeholder")) {
                                    Text("Sign up")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(brandColor)
                                }
                            }
                            .padding(.top, 12)
                        }
                        .padding(24)
                        .background(Color(.systemBackground))
                        .cornerRadius(24)
                        .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .background(Color(.systemGroupedBackground))
            }
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("OK") {
                    if viewModel.destinationRoute == .userDashboard {
                        withAnimation(.spring()) {
                            self.isUserLoggedIn = true
                        }
                    }
                }
            } message: {
                Text(viewModel.alertMessage)
            }
        }
    }
}
