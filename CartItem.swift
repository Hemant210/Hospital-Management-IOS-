import Foundation

// Structural response coming out of the DB architecture mapping individual line elements
struct CartItem: Identifiable, Decodable {
    var id: Int { cartitemId }
    let cartitemId: Int
    let productName: String
    let price: Double
    let quantity: Int
    let imageUrl: String
}

struct CartResponse: Decodable {
    let items: [CartItem]?
}

// Payload contract structured precisely for modifying target element counts via PUT endpoints
struct UpdateQuantityRequest: Encodable {
    let quantity: Int
}

// Payload contract structured precisely for initialization via POST endpoints
struct AddToCartRequest: Encodable {
    let userId: Int
    let productId: Int
    let quantity: Int
}
