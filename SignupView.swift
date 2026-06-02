import SwiftUI

struct SignupView: View {
    @StateObject private var viewModel = SignupViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            
            // MARK: - Header Bar
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "clock.fill")
                        .foregroundColor(.blue)
                        .font(.title2)
                    Text("Tick Tock Trends")
                        .font(.title3)
                        .bold()
                        .foregroundColor(.black)
                }
                Spacer()
            }
            .padding()
            .background(Color.white)
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 2)
            
            // MARK: - Form Area Container
            ScrollView {
                VStack(spacing: 20) {
                    VStack(alignment: .center, spacing: 20) {
                        Text("Create your account")
                            .font(.title2)
                            .bold()
                            .foregroundColor(.primary)
                        
                        // Name Row (Using Standalone Struct for Perfect Redraws)
                        SignupInputField(title: "Name", placeholder: "Enter Name", icon: "person", text: $viewModel.name, error: viewModel.nameError)
                        
                        // Email Row
                        SignupInputField(title: "Email", placeholder: "Enter Email", icon: "envelope", text: $viewModel.email, error: viewModel.emailError, keyboard: .emailAddress)
                        
                        // Phone Number Row
                        SignupInputField(title: "Phone Number", placeholder: "Enter Phone Number", icon: "phone", text: $viewModel.phoneNo, error: viewModel.phoneNoError, keyboard: .phonePad)
                        
                        // Password Row
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Password")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.gray)
                            HStack {
                                Image(systemName: "lock")
                                    .foregroundColor(.gray)
                                    .frame(width: 24)
                                SecureField("Enter Password", text: $viewModel.password)
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(8)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(viewModel.passwordError != nil ? Color.red : Color.gray.opacity(0.3), lineWidth: 1))
                            
                            if let error = viewModel.passwordError {
                                Text(error).font(.caption).foregroundColor(.red)
                            }
                        }
                        
                        // MARK: - Conditional OTP Phase Element Matrix
                        if viewModel.isOtpSent && !viewModel.isOtpVerified {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Enter OTP")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(.gray)
                                TextField("OTP sent to email", text: $viewModel.otp)
                                    .padding()
                                    .background(Color.white)
                                    .cornerRadius(8)
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                                    .keyboardType(.numberPad)
                                
                                Button(action: { Task { await viewModel.verifyOtp() } }) {
                                    actionButtonContent(label: "Verify OTP", runningLabel: "Verifying...")
                                }
                                .disabled(viewModel.isLoading)
                                .padding(.top, 4)
                            }
                        }
                        
                        // MARK: - Conditional Master Buttons Configuration
                        if !viewModel.isOtpSent && !viewModel.isOtpVerified {
                            Button(action: { Task { await viewModel.sendOtp() } }) {
                                actionButtonContent(label: "Send OTP", runningLabel: "Sending...")
                            }
                            .disabled(viewModel.isLoading)
                        }
                        
                        if viewModel.isOtpVerified {
                            Button(action: { Task { await viewModel.handleRegisterSubmit() } }) {
                                actionButtonContent(label: "Register", runningLabel: "Registering...", backgroundColor: .init(uiColor: .systemBlue))
                            }
                            .disabled(viewModel.isLoading)
                        }
                    }
                    .padding(24)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 4)
                    
                    // MARK: - Footer Route Link Redirect Toggle
                    HStack {
                        Text("Already have an account?")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        Button(action: { dismiss() }) {
                            Text("Sign in")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 32)
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .navigationBarBackButtonHidden(true)
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("OK", role: .cancel) {
                if viewModel.shouldNavigateToLogin { dismiss() }
            }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
    
    // MARK: Button Content Component Helper
    private func actionButtonContent(label: String, runningLabel: String, backgroundColor: Color = .blue) -> some View {
        HStack {
            if viewModel.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .padding(.trailing, 8)
                Text(runningLabel)
            } else {
                Text(label)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(viewModel.isLoading ? backgroundColor.opacity(0.6) : backgroundColor)
        .foregroundColor(.white)
        .fontWeight(.medium)
        .cornerRadius(8)
    }
}

// MARK: - Standalone Component (Ensures layout renders dynamically on keypress errors)
struct SignupInputField: View {
    let title: String
    let placeholder: String
    let icon: String
    @Binding var text: String
    let error: String?
    var keyboard: UIKeyboardType = .default
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.gray)
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.gray)
                    .frame(width: 24)
                TextField(placeholder, text: $text)
                    .textInputAutocapitalization(.none)
                    .autocorrectionDisabled()
                    .keyboardType(keyboard)
            }
            .padding()
            .background(Color.white)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(error != nil ? Color.red : Color.gray.opacity(0.3), lineWidth: 1)
            )
            
            if let error = error {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .transition(.opacity) // Graceful animation transition
            }
        }
        .animation(.default, value: error) // Animates red stroke when validation trips or clears
    }
}

struct SignupView_Previews: PreviewProvider {
    static var previews: some View {
        SignupView()
    }
}
