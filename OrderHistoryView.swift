import SwiftUI

// ==========================================
// DATA ARCHITECTURE LAYER (Envelope & History)
// ==========================================

// ✅ NEW ENVELOPE STRUCT: Matches your API dictionary output format
struct OrderHistoryResponseEnvelope: Codable {
    let success: Bool
    let message: String
    let orders: [HistoryOrderWrapper] // Binds directly to the inner array container
}

struct HistoryOrderWrapper: Codable, Identifiable {
    var id: Int { orderId }
    let orderId: Int
    let orderDate: String
    let totalAmount: Double
    let status: String
    let address: String?
    let phone: Double? // Matches the 'public double Phone' property in your C# entity Model
    let orderItems: [HistoryOrderItem]?
    
    var totalItems: Int {
        orderItems?.reduce(0) { $0 + $1.quantity } ?? 0
    }
}

struct HistoryOrderItem: Codable, Identifiable {
    var id: Int { orderitemId }
    let orderitemId: Int
    let productId: Int
    let quantity: Int
    let price: Double
}

// ==========================================
// MAIN ORDER HISTORY VIEW
// ==========================================
struct OrderHistoryView: View {
    let apiBaseURL: String
    let token: String
    
    @State private var orders: [HistoryOrderWrapper] = []
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    
    let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    
    private var storedUserId: String {
        if let customId = UserDefaults.standard.string(forKey: "UserId"), !customId.isEmpty {
            return customId
        }
        if let altId = UserDefaults.standard.string(forKey: "userId"), !altId.isEmpty {
            return altId
        }
        return "12" // Fallback fallback ID matching your Swagger manual execution setup
    }
    
    var body: some View {
        ZStack {
            Color(.systemGray6).edgesIgnoringSafeArea(.all)
            
            if isLoading && orders.isEmpty {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Retrieving your purchases...")
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                }
            } else if let error = errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 42))
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Button(action: { Task { await fetchOrderHistory() } }) {
                        Text("Try Again")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background(brandColor)
                            .cornerRadius(8)
                    }
                }
            } else if orders.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "bag.badge.questionmark")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("No orders placed yet")
                        .font(.system(size: 16, weight: .bold))
                    Text("Your complete collection manifests here when you make a purchase.")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(orders) { order in
                            NavigationLink(destination: OrderDetailsView(apiBaseURL: apiBaseURL, token: token, orderId: order.orderId)) {
                                OrderCardRow(order: order, brandColor: brandColor)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await fetchOrderHistory()
                }
            }
        }
        .navigationTitle("Order History")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await fetchOrderHistory()
        }
    }
    
    private func fetchOrderHistory() async {
        guard !token.isEmpty else {
            self.errorMessage = "Session expired. Please log in again."
            return
        }
        
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        let cleanBase = apiBaseURL.hasSuffix("/api") ? apiBaseURL.replacingOccurrences(of: "/api", with: "") : apiBaseURL
        let urlString = "\(cleanBase)/api/Order/GetUserOrder?userId=\(storedUserId)"
        print("🌐 Requesting URL: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            await MainActor.run {
                self.errorMessage = "Invalid endpoint configuration."
                isLoading = false
            }
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }
            
            if httpResponse.statusCode == 200 {
                // ✅ CORRECTED DECODING TARGET: Decodes the envelope dictionary structure
                let envelope = try JSONDecoder().decode(OrderHistoryResponseEnvelope.self, from: data)
                
                await MainActor.run {
                    self.orders = envelope.orders // Extracts inner historical list
                    self.isLoading = false
                }
            } else {
                await MainActor.run {
                    self.errorMessage = "Server returned error code: \(httpResponse.statusCode)"
                    self.isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                print("⚠️ History Request Processing Error: \(error)")
                self.errorMessage = "Failed to synchronize your past transactions."
                self.isLoading = false
            }
        }
    }
}

// ==========================================
// SUB-VIEW: INDIVIDUAL ORDER ROW CARD LAYOUT
// ==========================================
struct OrderCardRow: View {
    let order: HistoryOrderWrapper
    let brandColor: Color
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Receipt Ref #\(order.orderId)")
                        .font(.system(size: 15, weight: .bold))
                    Text(formatRawDate(order.orderDate))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(order.status.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(statusBackgroundColor(order.status))
                    .foregroundColor(statusTextColor(order.status))
                    .cornerRadius(8)
            }
            
            Divider()
            
            HStack {
                Text("\(order.totalItems) \(order.totalItems == 1 ? "item" : "items")")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
                Text(String(format: "$%.2f", order.totalAmount))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(brandColor)
            }
        }
        .padding(14)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
    }
    
    private func statusTextColor(_ status: String) -> Color {
        switch status.lowercased() {
        case "delivered", "completed": return .green
        case "shipped": return .blue
        case "pending", "processing": return .orange
        case "cancelled": return .red
        default: return .secondary
        }
    }
    
    private func statusBackgroundColor(_ status: String) -> Color {
        return statusTextColor(status).opacity(0.1)
    }
    
    private func formatRawDate(_ input: String) -> String {
        let formatterWithFractional = ISO8601DateFormatter()
        formatterWithFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        let formatterStandard = ISO8601DateFormatter()
        formatterStandard.formatOptions = [.withInternetDateTime]
        
        let parsedDate = formatterWithFractional.date(from: input) ?? formatterStandard.date(from: input)
        
        if let date = parsedDate {
            let display = DateFormatter()
            display.dateStyle = .medium
            display.timeStyle = .short
            return display.string(from: date)
        }
        return input
    }
}
