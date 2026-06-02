import Foundation
import SwiftUI

@MainActor
class CartViewModel: ObservableObject {
    @Published var cartItems: [CartItem] = []
    @Published var isLoading = false
    @Published var showNotification = false
    @Published var alertMessage = ""
    
    private let apiBaseURL = "http://172.22.10.176:5299/api/Cart"
    
    var totalPrice: Double {
        cartItems.reduce(0) { $0 + ($1.price * Double($1.quantity)) }
    }
    
    private var userId: String {
        UserDefaults.standard.string(forKey: "UserId") ?? ""
    }
    
    // 🔄 FETCH ALL DATA
    func fetchCart() async {
        guard !userId.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }
        
        guard let url = URL(string: "\(apiBaseURL)/GetCart?userId=\(userId)") else { return }
        
        do {
            let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url))
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else { return }
            
            let decodedResponse = try JSONDecoder().decode(CartResponse.self, from: data)
            self.cartItems = decodedResponse.items ?? []
        } catch {
            print("⚠️ Failed fetching data elements: \(error.localizedDescription)")
        }
    }
    
    // ➕ ADD AN ITEM TO THE CART
    func addToCart(productId: Int, quantity: Int = 1) async {
        guard let userIdInt = Int(userId) else {
            triggerAlert(message: "Please login again to manage your items.")
            return
        }
        
        guard let url = URL(string: "\(apiBaseURL)/AddToCart") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let payload = AddToCartRequest(userId: userIdInt, productId: productId, quantity: quantity)
        
        do {
            request.httpBody = try JSONEncoder().encode(payload)
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                triggerAlert(message: "Item added to your basket successfully!")
                await fetchCart() // Instantly recalculate local state arrays
            }
        } catch {
            print("⚠️ Adding processing fault: \(error.localizedDescription)")
        }
    }
    
    // 🔼/🔽 MODIFY QUANTITY SPECIFICATIONS
    func updateQuantity(cartItemId: Int, newQty: Int) async {
        guard newQty > 0 else { return }
        guard let url = URL(string: "\(apiBaseURL)/\(cartItemId)/UpdateCart") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let payload = UpdateQuantityRequest(quantity: newQty)
        
        do {
            request.httpBody = try JSONEncoder().encode(payload)
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                await fetchCart()
            }
        } catch {
            print("⚠️ Quantity scaling runtime variance error: \(error.localizedDescription)")
        }
    }
    
    // ❌ REMOVE COMPLETE ITEM MATRIX BLOCK
    func removeItem(cartItemId: Int) async {
        guard let url = URL(string: "\(apiBaseURL)/\(cartItemId)/DeleteCart") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                await fetchCart()
            }
        } catch {
            print("⚠️ Dropping item failed execution layout: \(error.localizedDescription)")
        }
    }
    
    private func triggerAlert(message: String) {
        self.alertMessage = message
        self.showNotification = true
    }
}
