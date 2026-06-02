import SwiftUI

struct ThankYouView: View {
    let orderId: Int
    let customerName: String
    let shippingAddress: String
    let amountPaid: Double
    let paymentMethod: String
    
    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 80))
                .foregroundColor(.green)
            
            VStack(spacing: 8) {
                Text("Order Placed Successfully!")
                    .font(.title2)
                    .bold()
                Text("Transaction Tracking Reference Identifier ID: #\(orderId)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Divider().padding(.horizontal, 40)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Summary Overview").font(.headline).padding(.bottom, 4)
                
                LabeledContent("Customer", value: customerName)
                LabeledContent("Payment Mode", value: paymentMethod)
                LabeledContent("Total Paid", value: "₹\(String(format: "%.2f", amountPaid))")
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Destination Dispatch").font(.caption).foregroundColor(.secondary)
                    Text(shippingAddress).font(.body).bold()
                }
                .padding(.top, 4)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            .padding(.horizontal, 24)
            
            Spacer()
            
            Button(action: {
                // Drops view backwards to top coordinator view node paths cleanly
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let rootVC = windowScene.windows.first?.rootViewController {
                    rootVC.dismiss(animated: true, completion: nil)
                }
            }) {
                Text("Return to Shopping Ecosystem")
                    .font(.subheadline).bold()
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(red: 40/255, green: 62/255, blue: 150/255))
                    .cornerRadius(10)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .navigationBarBackButtonHidden(true) // Intercepts structural escape paths to secure completed payment validation layouts
    }
}
