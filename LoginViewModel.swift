import Foundation
import SwiftUI

@MainActor
class LoginViewModel: ObservableObject {
    @Published var email = "" {
        didSet { if emailError != nil { emailError = nil } }
    }
    @Published var password = "" {
        didSet { if passwordError != nil { passwordError = nil } }
    }
    
    // UI States
    @Published var isLoading = false
    @Published var showPassword = false
    
    // Validation Errors
    @Published var emailError: String? = nil
    @Published var passwordError: String? = nil
    
    // Alert Presenter Properties
    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    
    // Routing Matrix State
    @Published var destinationRoute: AppRoute? = nil
    
    enum AppRoute {
        case userDashboard
        case adminDashboard
    }
    
    private let apiURL = URL(string: "http://172.22.10.176:5299/api/Users/login")!
    
    // MARK: - Form Validation
    func validateForm() -> Bool {
        var isValid = true
        let cleanedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if cleanedEmail.isEmpty {
            emailError = "Email is required!"
            isValid = false
        } else if !validateEmailRegex(cleanedEmail) {
            emailError = "Enter a valid email!"
            isValid = false
        } else {
            emailError = nil
        }
        
        if password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            passwordError = "Password is required!"
            isValid = false
        } else if password.count < 6 {
            passwordError = "Password must be at least 6 characters!"
            isValid = false
        } else {
            passwordError = nil
        }
        
        return isValid
    }
    
    private func validateEmailRegex(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: email)
    }
    
    // MARK: - Authentication Request
    func handleLogin() async {
        guard validateForm() else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let credentials = LoginRequest(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
        
        do {
            request.httpBody = try JSONEncoder().encode(credentials)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                showSwalAlert(title: "Error", message: "Invalid credentials!")
                return
            }
            
            let loginResult = try JSONDecoder().decode(LoginResponse.self, from: data)
            
            if loginResult.success {
                // 🔑 React-like Local Storage Persistence
                if let token = loginResult.token {
                    UserDefaults.standard.set(token, forKey: "token")
                    
                    // Option A: Try reading userId straight from the root JSON response
                    if let userIdNum = loginResult.userId {
                        let userStrId = String(userIdNum)
                        UserDefaults.standard.set(userStrId, forKey: "UserId")
                        print("🔑 SUCCESS: Stored User ID directly from API payload: \(userStrId)")
                    }
                    // Option B: Backup fallback. Decrypt it directly out of the JWT claims payload
                    else if let extractedUserId = decodeJWTClaim(token: token, claimName: "UserId") {
                        UserDefaults.standard.set(extractedUserId, forKey: "UserId")
                        print("🔑 SUCCESS: Extracted and stored User ID from JWT Claim fallback: \(extractedUserId)")
                    } else {
                        print("⚠️ ERROR: Backend token was set, but user tracking identifier could not be verified.")
                    }
                }
                
                if let roleId = loginResult.roleId {
                    UserDefaults.standard.set(roleId, forKey: "roleId")
                }
                
                showSwalAlert(title: "Success", message: "Login Successful!")
                
                // 🧭 Navigation Engine
                if loginResult.roleId == 1 {
                    destinationRoute = .adminDashboard
                } else {
                    destinationRoute = .userDashboard
                }
                
            } else {
                showSwalAlert(title: "Error", message: loginResult.message)
            }
            
        } catch {
            print("⚠️ Transport layer network crash: \(error.localizedDescription)")
            showSwalAlert(title: "Error", message: "Network error connecting to local server endpoint!")
        }
    }
    
    // MARK: - Private Helpers
    private func showSwalAlert(title: String, message: String) {
        self.alertTitle = title
        self.alertMessage = message
        self.showAlert = true
    }
    
    /// Decodes base64 JWT fragments safely to read structural data claims directly on-device
    private func decodeJWTClaim(token: String, claimName: String) -> String? {
        let segments = token.components(separatedBy: ".")
        guard segments.count > 1 else { return nil }
        
        var payload64 = segments[1]
        while payload64.count % 4 != 0 {
            payload64.append("=")
        }
        
        guard let data = Data(base64Encoded: payload64, options: .ignoreUnknownCharacters) else { return nil }
        
        do {
            if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                if let claimValue = json[claimName] {
                    return String(describing: claimValue)
                }
            }
        } catch {
            print("⚠️ Failed to parse JWT payload claim: \(error.localizedDescription)")
        }
        return nil
    }
}
