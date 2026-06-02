import Foundation

@MainActor
class SignupViewModel: ObservableObject {
    // Form Inputs
    @Published var name = ""
    @Published var email = ""
    @Published var phoneNo = ""
    @Published var password = ""
    @Published var otp = ""
    
    // Step Coordination States
    @Published var isOtpSent = false
    @Published var isOtpVerified = false
    @Published var isLoading = false
    
    // Validation Error Mappings
    @Published var nameError: String?
    @Published var emailError: String?
    @Published var phoneNoError: String?
    @Published var passwordError: String?
    
    // Alert State Variables (SweetAlert2 Replacement)
    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    
    // Navigation Control
    @Published var shouldNavigateToLogin = false
    
    private let baseURL = "http://172.22.10.176:5299/api/Users/"
    
    // Form validation matching React logic precisely
    func validateForm() -> Bool {
        var isValid = true
        
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            nameError = "Name is required!"
            isValid = false
        } else { nameError = nil }
        
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            emailError = "Email is required!"
            isValid = false
        } else if !validateEmailRegex(email) {
            emailError = "Enter a valid email!"
            isValid = false
        } else { emailError = nil }
        
        if phoneNo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            phoneNoError = "Phone number is required!"
            isValid = false
        } else if phoneNo.count != 10 {
            phoneNoError = "Phone number must be 10 digits!"
            isValid = false
        } else { phoneNoError = nil }
        
        if password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            passwordError = "Password is required!"
            isValid = false
        } else if password.count < 6 {
            passwordError = "Password must be at least 6 characters!"
            isValid = false
        } else { passwordError = nil }
        
        return isValid
    }
    
    private func validateEmailRegex(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: email)
    }
    
    // MARK: - API Action: Send OTP
    func sendOtp() async {
        guard validateEmailRegex(email) else {
            emailError = "Enter a valid email!"
            return
        }
        emailError = nil
        isLoading = true
        
        guard let url = URL(string: baseURL + "SendOTP") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = SendOtpRequest(email: email)
        
        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, _) = try await URLSession.shared.data(for: request)
            let response = try JSONDecoder().decode(StandardResponse.self, from: data)
            
            isLoading = false
            if response.success {
                isOtpSent = true
                triggerAlert(title: "Success", message: response.message)
            } else {
                triggerAlert(title: "Error", message: response.message)
            }
        } catch {
            isLoading = false
            triggerAlert(title: "Error", message: "Failed to send OTP!")
        }
    }
    
    // MARK: - API Action: Verify OTP
    func verifyOtp() async {
        if otp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            triggerAlert(title: "Error", message: "Please enter the OTP!")
            return
        }
        isLoading = true
        
        guard let url = URL(string: baseURL + "VerifyOTP") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = VerifyOtpRequest(email: email, otp: otp)
        
        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, urlResponse) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = urlResponse as? HTTPURLResponse, httpResponse.statusCode != 200 {
                isLoading = false
                triggerAlert(title: "Error", message: "Invalid or expired OTP!")
                return
            }
            
            let response = try JSONDecoder().decode(StandardResponse.self, from: data)
            isLoading = false
            
            if response.success {
                isOtpVerified = true
                isOtpSent = false
                triggerAlert(title: "Success", message: response.message)
            } else {
                triggerAlert(title: "Error", message: response.message)
            }
        } catch {
            isLoading = false
            triggerAlert(title: "Error", message: "Invalid or expired OTP!")
        }
    }
    
    // MARK: - API Action: Submit Registration
    func handleRegisterSubmit() async {
        guard validateForm() else { return }
        
        if !isOtpVerified {
            triggerAlert(title: "Error", message: "Please verify OTP before registering!")
            return
        }
        isLoading = true
        
        guard let url = URL(string: baseURL + "Register") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = RegisterUserRequest(name: name, email: email, password: password, phoneNo: phoneNo)
        
        do {
            request.httpBody = try JSONEncoder().encode(body)
            let (data, _) = try await URLSession.shared.data(for: request)
            let response = try JSONDecoder().decode(StandardResponse.self, from: data)
            
            isLoading = false
            if response.success {
                triggerAlert(title: "Success", message: "User registered successfully!")
                // Reset Fields
                name = ""; email = ""; phoneNo = ""; password = ""; otp = ""
                shouldNavigateToLogin = true
            } else {
                triggerAlert(title: "Error", message: response.message)
            }
        } catch {
            isLoading = false
            triggerAlert(title: "Error", message: "Something went wrong during registration!")
        }
    }
    
    private func triggerAlert(title: String, message: String) {
        self.alertTitle = title
        self.alertMessage = message
        self.showAlert = true
    }
}

// Reusable model for handling API statuses
struct StandardResponse: Decodable {
    let success: Bool
    let message: String
}
