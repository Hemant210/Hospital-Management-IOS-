import Foundation

// MARK: - Root API Wrapper
struct WishlistContainerResponse: Decodable {
    let success: Bool
    let message: String?
    let data: [WishlistItem]?
}

// MARK: - Wishlist Item Structure
struct WishlistItem: Identifiable, Decodable, Hashable { // Added Hashable
    let id = UUID()
    let wishlistId: Int
    let userId: Int
    let productId: Int
    let wishlistDate: String
    let product: WishlistProduct
    
    enum CodingKeys: String, CodingKey {
        case wishlistId, userId, productId, wishlistDate, product
    }
    
    // Equatable & Hashable conformance overrides to accommodate the dynamic UUID
    static func == (lhs: WishlistItem, rhs: WishlistItem) -> Bool {
        return lhs.wishlistId == rhs.wishlistId && lhs.userId == rhs.userId
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(wishlistId)
        hasher.combine(userId)
    }
}

// MARK: - Product Sub-Entity
struct WishlistProduct: Identifiable, Decodable, Hashable { // Added Hashable
    let id: Int
    let name: String
    let description: String?
    let price: Double
    let imageUrl: String
    
    var productId: Int { id }
    
    enum CodingKeys: String, CodingKey {
        case id = "productId"
        case name, description, price, imageUrl
    }
}
