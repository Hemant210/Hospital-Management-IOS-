import Foundation
import SwiftUI

@MainActor
class WishlistViewModel: ObservableObject {
    @Published var wishlistItems: [WishlistItem] = []
    @Published var isLoading = false
    
    @Published var alertMessage = ""
    @Published var showAlert = false
    
    // Local device User ID fallback mapping tracking
    private var userId: Int {
        Int(UserDefaults.standard.string(forKey: "UserId") ?? "12") ?? 12
    }
    
    // GET: Fetch entire Wishlist array
    func fetchWishlist() async {
        isLoading = true
        defer { isLoading = false }
        
        guard let url = URL(string: "http://172.22.10.176:5299/api/Wishlist/GetWishlist/\(userId)") else { return }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                print("❌ Server returned non-200 connection status code.")
                return
            }
            
            let container = try JSONDecoder().decode(WishlistContainerResponse.self, from: data)
            
            if container.success {
                self.wishlistItems = container.data ?? []
                print("✅ Found and rendered \(self.wishlistItems.count) wishlist items.")
            } else {
                self.wishlistItems = []
                print("ℹ️ Server indicated search mismatch: \(container.message ?? "No items")")
            }
        } catch {
            print("❌ Wishlist JSON Unpacking Error: \(error)")
        }
    }
    
    // DELETE: Remove Item via Swipe Action
    func removeFromWishlist(productId: Int) async {
        guard let url = URL(string: "http://172.22.10.176:5299/api/Wishlist/RemoveFromWishlist") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let payload: [String: Int] = ["userId": userId, "productId": productId]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                let container = try JSONDecoder().decode(WishlistContainerResponse.self, from: data)
                if container.success {
                    withAnimation {
                        self.wishlistItems.removeAll(where: { $0.product.productId == productId })
                    }
                }
            }
        } catch {
            print("❌ Swipe removal tracing failed: \(error)")
        }
    }
    
    // POST: Add Item to Shopping Cart View Channel
    func addItemToCart(product: WishlistProduct) async {
        guard let url = URL(string: "http://172.22.10.176:5299/api/Cart/AddToCart") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let payload: [String: Int] = ["userId": userId, "productId": product.productId, "quantity": 1]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, _) = try await URLSession.shared.data(for: request)
            
            if let rawString = String(data: data, encoding: .utf8), rawString.contains("\"success\":true") {
                self.alertMessage = "Added to Cart!"
            } else {
                self.alertMessage = "This product is already in your cart."
            }
            self.showAlert = true
        } catch {
            print("❌ Processing add-to-cart call failed: \(error)")
        }
    }
}
