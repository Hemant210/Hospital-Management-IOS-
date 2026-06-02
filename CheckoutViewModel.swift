import Foundation
import SwiftUI

@MainActor
class CheckoutViewModel: ObservableObject {
    // Stateful UI Properties
    @Published var checkoutItems: [CartItem] = []
    @Published var address: String = ""
    @Published var selectedPaymentMethod: String = "cod"
    
    // Asynchronous Status Indicators
    @Published var isLoadingProfile = false
    @Published var isRemovingItemId: Int? = nil
    @Published var isPlacingOrder = false
    
    // User Profile Properties
    @Published var userId: Int? = nil
    @Published var username: String = ""
    @Published var email: String = ""
    @Published var mobile: String = ""
    
    // Alert Triggers
    @Published var alertMessage: String = ""
    @Published var showAlert: Bool = false
    @Published var orderCompletedSuccessfully: Bool = false
    @Published var generatedOrderId: Int = 0
    
    private let apiBaseURL = "http://172.22.10.176:5299/api"
    
    var grandTotal: Double {
        checkoutItems.reduce(0) { $0 + ($1.price * Double($1.quantity)) }
    }
    
    private var token: String {
        UserDefaults.standard.string(forKey: "token") ?? ""
    }
    
    // ================= FETCH USER PROFILE =================
    func fetchUserProfile() async {
        guard !token.isEmpty else { return }
        isLoadingProfile = true
        defer { isLoadingProfile = false }
        
        guard let url = URL(string: "\(apiBaseURL)/Users/profile") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return }
            
            let profileWrapper = try JSONDecoder().decode(UserProfileWrapper.self, from: data)
            
            self.userId = profileWrapper.user.userId
            self.username = profileWrapper.user.name
            self.email = profileWrapper.user.email
            self.mobile = profileWrapper.user.phoneNo
        } catch {
            print("⚠️ Failed tracking application profile: \(error.localizedDescription)")
        }
    }
    
    // ================= REMOVE PRODUCT FROM CHECKOUT =================
    func removeProduct(cartItemId: Int) async {
        isRemovingItemId = cartItemId
        defer { isRemovingItemId = nil }
        
        guard let url = URL(string: "\(apiBaseURL)/Cart/\(cartItemId)/DeleteCart") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                self.checkoutItems.removeAll(where: { $0.cartitemId == cartItemId })
            } else {
                triggerAlert(msg: "Failed to remove item from list.")
            }
        } catch {
            triggerAlert(msg: "Network failure handling item removal.")
        }
    }
    
    // ================= PLACE ORDER (WITH LIVE INSPECTION) =================
    func placeOrderPipeline() async {
        guard !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            triggerAlert(msg: "Please enter your shipping destination address.")
            return
        }
        guard let validUserId = userId else {
            triggerAlert(msg: "Identity verification error: Profile data not fully loaded.")
            return
        }
        
        isPlacingOrder = true
        defer { isPlacingOrder = false }
        
        guard let orderURL = URL(string: "\(apiBaseURL)/Order/CreateOrder") else { return }
        
        var orderRequest = URLRequest(url: orderURL)
        orderRequest.httpMethod = "POST"
        orderRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        orderRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let orderPayload = CreateOrderRequest(UserId: validUserId, PhoneNo: mobile, Address: address)
        
        do {
            orderRequest.httpBody = try JSONEncoder().encode(orderPayload)
            let (orderData, orderResponse) = try await URLSession.shared.data(for: orderRequest)
            
            if let httpOrderResponse = orderResponse as? HTTPURLResponse {
                print("🌐 [Network Debug] Order Endpoint Status Code: \(httpOrderResponse.statusCode)")
                
                // 🔍 INTERCEPT RESPONSES OUTSIDE THE SUCCESS RANGE
                if !(200...299).contains(httpOrderResponse.statusCode) {
                    if let serverRawError = String(data: orderData, encoding: .utf8) {
                        print("❌ [Backend Rejection Reason]: \(serverRawError)")
                    }
                    triggerAlert(msg: "Server rejected order configuration pipeline (Status: \(httpOrderResponse.statusCode)). See Xcode console logs.")
                    return
                }
            }
            
            let decodedOrder = try JSONDecoder().decode(OrderResponse.self, from: orderData)
            let orderId = decodedOrder.resolvedOrderId
            self.generatedOrderId = orderId
            
            if selectedPaymentMethod == "cod" {
                await processCODPaymentRoute(orderId: orderId)
            } else {
                triggerAlert(msg: "Online payments require Native SDK components. Please run Cash on Delivery (COD).")
            }
            
        } catch {
            print("⚠️ Encoding/Decoding parsing fault: \(error)")
            triggerAlert(msg: "System connection processing variance error.")
        }
    }
    
    // ================= PROCESS COD PAYMENT TRANSACTION =================
    private func processCODPaymentRoute(orderId: Int) async {
        guard let paymentURL = URL(string: "\(apiBaseURL)/Payment/CreatePayment") else { return }
        
        var paymentRequest = URLRequest(url: paymentURL)
        paymentRequest.httpMethod = "POST"
        paymentRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        paymentRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let paymentPayload = CreatePaymentRequest(
            orderId: orderId,
            paymentMethod: "COD",
            transactionId: "N/A",
            amount: grandTotal,
            paymentStatus: "Pending"
        )
        
        do {
            paymentRequest.httpBody = try JSONEncoder().encode(paymentPayload)
            let (payData, payResponse) = try await URLSession.shared.data(for: paymentRequest)
            
            if let httpPaymentResponse = payResponse as? HTTPURLResponse {
                print("🌐 [Network Debug] Payment Endpoint Status Code: \(httpPaymentResponse.statusCode)")
                
                if !(200...299).contains(httpPaymentResponse.statusCode) {
                    if let serverPayError = String(data: payData, encoding: .utf8) {
                        print("❌ [Payment Rejection Reason]: \(serverPayError)")
                    }
                    triggerAlert(msg: "Order created, but payment processing matrix failed.")
                    return
                }
            }
            
            await sendOrderConfirmationEmail(orderId: orderId)
            self.orderCompletedSuccessfully = true
            
        } catch {
            triggerAlert(msg: "Payment server integration runtime link fault.")
        }
    }
    
    // ================= EMAIL INTERACTION =================
    private func sendOrderConfirmationEmail(orderId: Int) async {
        guard let url = URL(string: "\(apiBaseURL)/Users/SendOrderConfirmationEmail") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let payload: [String: Any] = ["orderId": orderId, "email": email]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpRes = response as? HTTPURLResponse {
                print("📧 Automated email response status: \(httpRes.statusCode)")
            }
        } catch {
            print("⚠️ Automated mailing engine trace failure: \(error.localizedDescription)")
        }
    }
    
    private func triggerAlert(msg: String) {
        self.alertMessage = msg
        self.showAlert = true
    }
}
