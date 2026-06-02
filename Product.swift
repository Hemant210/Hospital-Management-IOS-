import Foundation

// MARK: - API Response Layout Mapping
struct ProductResponse: Codable {
    let success: Bool
    let message: String?
    let products: [Product]?
}

// MARK: - Product Domain Model
struct Product: Codable, Identifiable {
    let id: Int
    let name: String
    let price: Double
    let category: String
    let description: String?
    let imageUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "productId" // Maps to your database entity primary key identifier
        case name, price, category, description, imageUrl
    }
}

// MARK: - Native JWT Token Parsing Utility
struct JWTDecoder {
    static func decodeUserId(from token: String) -> String? {
        let segments = token.components(separatedBy: ".")
        guard segments.count > 1 else { return nil }
        
        var base64 = segments[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        
        while base64.count % 4 != 0 {
            base64.append("=")
        }
        
        guard let data = Data(base64Encoded: base64),
              let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
            return nil
        }
        
        // Check for common variant keys matching .NET token issuance patterns
        if let userId = json["UserId"] as? String { return userId }
        if let userId = json["userId"] as? String { return userId }
        if let sub = json["sub"] as? String { return sub }
        
        return nil
    }
}
