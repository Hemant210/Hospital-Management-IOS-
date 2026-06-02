import Foundation
import SwiftUI

@MainActor
class UserDashboardViewModel: ObservableObject {
    @Published var products: [DashboardProduct] = []
    @Published var wishlistProductIds: Set<Int> = []
    @Published var processingProductIds: Set<Int> = [] // Handles specific card loading spinners
    @Published var isLoading: Bool = false
    
    let baseURL = "http://172.22.10.176:5299"
    
    var filteredProducts: [DashboardProduct] {
        return products
    }
    
    // ==========================================
    // DATA FETCH ENGINE
    // ==========================================
    func fetchProductsFromAPI() async {
        guard let url = URL(string: "\(baseURL)/api/Products/GetProducts") else { return }
        
        // Use detached task to survive SwiftUI runtime cancellation sweeps
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self = self else { return }
            
            await MainActor.run { self.isLoading = true }
            
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let decodedResponse = try JSONDecoder().decode(DashboardProductResponse.self, from: data)
                
                await MainActor.run {
                    if decodedResponse.success {
                        self.products = decodedResponse.products ?? []
                    }
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                    if (error as NSError).code != NSURLErrorCancelled {
                        print("⚠️ API Fetch Exception: \(error.localizedDescription)")
                    }
                }
            }
        }
    }
    
    // ==========================================
    // WISHLIST FETCH KEYS ENGINE
    // ==========================================
    func fetchUserWishlistIds() async {
        let savedUserId = UserDefaults.standard.string(forKey: "UserId") ?? "1"
        guard let url = URL(string: "\(baseURL)/api/Wishlist/GetWishlistProductIds?userId=\(savedUserId)") else { return }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                if let decodedIds = try? JSONDecoder().decode([Int].self, from: data) {
                    await MainActor.run {
                        self.wishlistProductIds = Set(decodedIds)
                    }
                }
            }
        } catch {
            print("⚠️ Error syncing startup wishlist keys: \(error.localizedDescription)")
        }
    }
    
    // ==========================================
    // WISHLIST INTERACTION NETWORK ENGINE
    // ==========================================
    func toggleWishlistAction(productId: Int) async -> String {
        let savedUserId = UserDefaults.standard.string(forKey: "UserId") ?? "1"
        let userIdInt = Int(savedUserId) ?? 1
        
        let isCurrentlyWishlisted = wishlistProductIds.contains(productId)
        
        // Pick correct endpoint matching backend architecture design
        let endpoint = isCurrentlyWishlisted ? "RemoveFromWishlist" : "AddToWishlist"
        guard let url = URL(string: "\(baseURL)/api/Wishlist/\(endpoint)") else {
            return "Invalid wishlist endpoint address"
        }
        
        let requestBody: [String: Any] = [
            "userId": userIdInt,
            "productId": productId
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
                print("❌ Wishlist Server Error Status: \(httpResponse.statusCode)")
                return "Failed to update wishlist server side"
            }
            
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let successValue = json["success"] as? Bool, successValue == false {
                return json["message"] as? String ?? "Error modifying wishlist storage"
            }
            
            // Sync current state sets
            await MainActor.run {
                if isCurrentlyWishlisted {
                    self.wishlistProductIds.remove(productId)
                } else {
                    self.wishlistProductIds.insert(productId)
                }
            }
            
            return isCurrentlyWishlisted ? "Removed from Wishlist" : "Added to Wishlist! ❤️"
            
        } catch {
            print("⚠️ Wishlist Pipeline Exception: \(error.localizedDescription)")
            return "Connection error: Unable to update wishlist"
        }
    }
    
    // ==========================================
    // ADD TO CART BACKEND WRAPPER
    // ==========================================
    func addProductToCart(productId: Int) async -> (success: Bool, message: String) {
        let savedUserId = UserDefaults.standard.string(forKey: "UserId") ?? "1"
        
        guard let url = URL(string: "\(baseURL)/api/Cart/AddToCart") else {
            return (false, "Invalid endpoint layout address")
        }
        
        await MainActor.run {
            self.processingProductIds.insert(productId)
        }
        
        let requestBody: [String: Any] = [
            "userId": Int(savedUserId) ?? 1,
            "productId": productId,
            "quantity": 1
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("🛒 Server Response Status Code: \(httpResponse.statusCode)")
                
                if !(200...299).contains(httpResponse.statusCode) {
                    let errorDetails = String(data: data, encoding: .utf8) ?? "Unknown Exception"
                    print("❌ Backend Error Trace: \(errorDetails)")
                    
                    await MainActor.run { self.processingProductIds.remove(productId) }
                    return (false, "Server Error: \(httpResponse.statusCode)")
                }
            }
            
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let successValue = json["success"] as? Bool {
                
                let serverMessage = json["message"] as? String ?? "Added to cart 🛒"
                
                await MainActor.run {
                    self.processingProductIds.remove(productId)
                }
                return (successValue, serverMessage)
            }
            
            await MainActor.run { self.processingProductIds.remove(productId) }
            return (true, "Added to cart 🛒")
            
        } catch {
            print("⚠️ SSL Pipeline Connection Exception: \(error.localizedDescription)")
            await MainActor.run {
                self.processingProductIds.remove(productId)
            }
            return (false, "Connection error: \(error.localizedDescription)")
        }
    }
}
