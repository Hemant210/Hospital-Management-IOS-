import Foundation

// Payload for /SendOTP
struct SendOtpRequest: Encodable {
    let email: String
    
    enum CodingKeys: String, CodingKey {
        case email = "Email"
    }
}

// Payload for /VerifyOTP
struct VerifyOtpRequest: Encodable {
    let email: String
    let otp: String
    
    enum CodingKeys: String, CodingKey {
        case email = "Email"
        case otp = "Otp"
    }
}

// Payload for /Register
struct RegisterUserRequest: Encodable {
    let name: String
    let email: String
    let password: String
    let phoneNo: String
    
    enum CodingKeys: String, CodingKey {
        case name = "Name"
        case email = "Email"
        case password = "Password"
        case phoneNo = "PhoneNo"
    }
}
