import Foundation

// ==========================================
// BACKEND RESPONSE SCHEMAS
// ==========================================
struct DashboardProductResponse: Codable {
    let success: Bool
    let message: String?
    let products: [DashboardProduct]?
}

struct DashboardProduct: Codable, Identifiable, Hashable {
    let productId: Int
    let name: String?
    let price: Double
    let category: String?
    let brand: String?
    let imageUrl: String?
    let stock: Int?
    
    var id: Int { productId }
    
    var isOutOfStock: Bool {
        return (stock ?? 0) == 0
    }
}

// ==========================================
// NAVIGATION TRACKING MATRIX
// ==========================================
enum DashboardRoute: Hashable {
    case productDetail(product: DashboardProduct)
}

enum DashboardTab: Int, CaseIterable {
    case home = 0
    case cart = 1
    case profile = 2
    
    var title: String {
        switch self {
        case .home: return "Home"
        case .cart: return "Cart"
        case .profile: return "Profile"
        }
    }
    
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .cart: return "cart.fill"
        case .profile: return "person.fill"
        }
    }
}

extension Int {
    func toLocaleString() -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_IN")
        return formatter.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}
