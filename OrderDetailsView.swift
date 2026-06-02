import SwiftUI

// ==========================================
// DATA ARCHITECTURE LAYER (Details Envelope Alignment)
// ==========================================

struct OrderDetailsResponseEnvelope: Codable {
    let success: Bool
    let message: String
    let order: DetailedOrderData
}

struct DetailedOrderData: Codable {
    let orderId: Int
    let orderDate: String
    let status: String
    let totalAmount: Double
    let address: String?
    let phone: Double?
    let userId: Int
    let name: String?
    let email: String?
    let orderItems: [DetailsOrderItem]?
    let payments: [DetailsPaymentItem]?
    
    // Sub-Expression 1: Pre-formatted display text for total order amount
    var formattedTotalAmount: String {
        String(format: "$%.2f", totalAmount)
    }
}

struct DetailsOrderItem: Codable, Identifiable {
    var id: UUID { UUID() }
    let quantity: Int
    let product: DetailsOrderProduct?
    
    // Sub-Expression 2: Isolate optional checking safely
    var unitPrice: Double {
        product?.price ?? 0.0
    }
    
    // Sub-Expression 3: Isolate math tracking
    var totalLineItemPrice: Double {
        Double(quantity) * unitPrice
    }
    
    // Sub-Expression 4: Pre-formatted text for item quantity description
    var quantityDescription: String {
        let formattedUnitPrice = String(format: "$%.2f", unitPrice)
        return "Qty: \(quantity) × \(formattedUnitPrice)"
    }
    
    // Sub-Expression 5: Pre-formatted text for total line item calculation
    var formattedTotalLinePrice: String {
        String(format: "$%.2f", totalLineItemPrice)
    }
    
    enum CodingKeys: String, CodingKey {
        case quantity
        case product
    }
}

struct DetailsOrderProduct: Codable {
    let name: String?
    let price: Double
}

struct DetailsPaymentItem: Codable, Identifiable {
    var id: UUID { UUID() }
    let paymentMethod: String
    let transactionId: String?
    let amount: Double
    let paymentStatus: String?
    let paymentDate: String?
    
    enum CodingKeys: String, CodingKey {
        case paymentMethod
        case transactionId
        case amount
        case paymentStatus
        case paymentDate
    }
}

// ==========================================
// MAIN ORDER DETAILS VIEW SCREEN
// ==========================================
struct OrderDetailsView: View {
    let apiBaseURL: String
    let token: String
    let orderId: Int
    
    @State private var detailedOrder: DetailedOrderData? = nil
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    
    let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    
    var body: some View {
        ZStack {
            Color(.systemGray6).edgesIgnoringSafeArea(.all)
            
            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Fetching breakdown...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else if let error = errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.system(size: 42))
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            } else if let details = detailedOrder {
                ScrollView {
                    VStack(spacing: 16) {
                        // Header Summary Card
                        VStack(spacing: 8) {
                            HStack {
                                Text("Order Reference Details")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(details.status.uppercased())
                                    .font(.system(size: 11, weight: .bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(brandColor.opacity(0.1))
                                    .foregroundColor(brandColor)
                                    .cornerRadius(6)
                            }
                            
                            HStack {
                                Text("#\(details.orderId)")
                                    .font(.system(size: 24, weight: .black))
                                Spacer()
                                Text(details.formattedTotalAmount)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(brandColor)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(14)
                        
                        // Line Items Breakout Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("ITEMS PURCHASED")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.secondary)
                                .padding(.leading, 4)
                            
                            if let items = details.orderItems, !items.isEmpty {
                                ForEach(items) { item in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(item.product?.name ?? "Merchandise Item")
                                                .font(.system(size: 14, weight: .bold))
                                            
                                            Text(item.quantityDescription)
                                                .font(.system(size: 12))
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        
                                        Text(item.formattedTotalLinePrice)
                                            .font(.system(size: 14, weight: .bold))
                                    }
                                    .padding(.vertical, 4)
                                    
                                    Divider()
                                }
                            } else {
                                // ✅ FIXED: Separated the italic modifier cleanly onto its own line
                                Text("  items found.")
                                    .font(.system(size: 13))
                                    .italic()
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(14)
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Receipt Details")
        .task {
            await fetchOrderDetails()
        }
    }
    
    private func fetchOrderDetails() async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        let cleanBase = apiBaseURL.hasSuffix("/api") ? apiBaseURL.replacingOccurrences(of: "/api", with: "") : apiBaseURL
        let urlString = "\(cleanBase)/api/Order/OrderDetails/\(orderId)"
        print("🌐 Requesting Details URL: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            await MainActor.run {
                self.errorMessage = "Malformed routing URL path string."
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
                let decodedEnvelope = try JSONDecoder().decode(OrderDetailsResponseEnvelope.self, from: data)
                
                await MainActor.run {
                    self.detailedOrder = decodedEnvelope.order
                    self.isLoading = false
                }
            } else {
                await MainActor.run {
                    self.errorMessage = "Status validation error missing entity context: \(httpResponse.statusCode)"
                    isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                print("⚠️ Details Trace Failure: \(error)")
                self.errorMessage = "Failed parsing comprehensive details payload context."
                isLoading = false
            }
        }
    }
}
