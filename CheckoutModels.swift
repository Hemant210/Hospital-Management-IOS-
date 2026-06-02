import Foundation

// MARK: - User Profile Models
struct UserProfileWrapper: Decodable {
    let user: UserDetails
}

struct UserDetails: Decodable {
    let userId: Int
    let name: String
    let email: String
    let phoneNo: String
}

// MARK: - Order Request Payload Contracts
struct CreateOrderRequest: Encodable {
    let UserId: Int
    let PhoneNo: String
    let Address: String
}

struct OrderResponse: Decodable {
    // Tolerates variations in backend response naming strategies (.orderId or .id)
    let orderId: Int?
    let id: Int?
    
    var resolvedOrderId: Int {
        orderId ?? id ?? 0
    }
}

// MARK: - Payment Request Payload Contracts
struct CreatePaymentRequest: Encodable {
    let orderId: Int
    let paymentMethod: String
    let transactionId: String
    let amount: Double
    let paymentStatus: String
}
