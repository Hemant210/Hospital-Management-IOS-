import Foundation

// Request Model matching React payload
struct LoginRequest: Encodable {
    let email: String
    let password: String
    
    enum CodingKeys: String, CodingKey {
        case email = "Email"
        case password = "Password"
    }
}

// Response Model matching your .NET Controller login output
struct LoginResponse: Decodable {
    let success: Bool
    let message: String
    let token: String?
    let roleId: Int?
    let userId: Int? // 🎯 Decodes the user ID directly from the API response
    let redirectUrl: String?
}
