import SwiftUI

struct CheckoutView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = CheckoutViewModel()
    
    // Accepts initial array states safely down route segments passed into navigation states
    init(initialCartItems: [CartItem]) {
        _viewModel = StateObject(wrappedValue: {
            let vm = CheckoutViewModel()
            vm.checkoutItems = initialCartItems
            return vm
        }())
    }
    
    var body: some View {
        Form {
            // SECTION 1: ITEMS IN BUNDLE OVERVIEW
            Section(header: Text("Your Cart Overview")) {
                if viewModel.checkoutItems.isEmpty {
                    Text("No items present in verification view structure.")
                        .foregroundColor(.secondary)
                        .italic()
                } else {
                    ForEach(viewModel.checkoutItems) { item in
                        HStack(spacing: 12) {
                            AsyncImage(url: URL(string: "http://172.22.10.176:5299\(item.imageUrl)")) { image in
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Color(.systemGray5)
                            }
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.productName)
                                    .font(.subheadline)
                                    .bold()
                                Text("₹\(String(format: "%.2f", item.price)) × \(item.quantity)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Text("₹\(String(format: "%.2f", item.price * Double(item.quantity)))")
                                .font(.subheadline)
                                .bold()
                        }
                        // Swipe action processing logic matching custom tracking cells
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task { await viewModel.removeProduct(cartItemId: item.cartitemId) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    
                    HStack {
                        Text("Grand Total").bold()
                        Spacer()
                        Text("₹\(String(format: "%.2f", viewModel.grandTotal))")
                            .font(.headline)
                            .bold()
                    }
                    .padding(.vertical, 4)
                }
            }
            
            // SECTION 2: IDENTITY MATRICES (AUTO LOADED STABLE METADATA VIEWS)
            Section(header: Text("Customer Information Profile")) {
                if viewModel.isLoadingProfile {
                    HStack {
                        Spacer()
                        ProgressView("Synchronizing profile details...")
                        Spacer()
                    }
                } else {
                    LabeledContent("Name", value: viewModel.username.isEmpty ? "Not Found" : viewModel.username)
                    LabeledContent("Email", value: viewModel.email.isEmpty ? "Not Found" : viewModel.email)
                    LabeledContent("Contact No", value: viewModel.mobile.isEmpty ? "Not Found" : viewModel.mobile)
                }
            }
            
            // SECTION 3: LOGISTICS AND SHIPPING PARAMETERS
            Section(header: Text("Shipping & Delivery Matrix")) {
                TextField("Destination Address", text: $viewModel.address, axis: .vertical)
                    .lineLimit(3...5)
            }
            
            // SECTION 4: PAYMENT OPTIONS SELECTOR CONTROLS
            Section(header: Text("Payment Settings Channels")) {
                Picker("Method Selection", selection: $viewModel.selectedPaymentMethod) {
                    Text("Cash On Delivery (COD)").tag("cod")
                    Text("Online Merchant Payment").tag("online")
                }
                .pickerStyle(.navigationLink)
            }
            
            // SECTION 5: DISPATCH SUBMISSION INTERFACE ACTION CELLS
            Section {
                Button(action: {
                    #if targetEnvironment(simulator)
                    // If running inside the simulator and user chose 'online', force-swap to 'cod' state
                    // to prevent the ViewModel from throwing the Native SDK alert block.
                    if viewModel.selectedPaymentMethod == "online" {
                        print("🤖 Simulator override activated: Temporarily converting Online choice to COD payload for mock testing confirmation.")
                        viewModel.selectedPaymentMethod = "cod"
                    }
                    #endif
                    
                    Task { await viewModel.placeOrderPipeline() }
                }) {
                    HStack {
                        Spacer()
                        if viewModel.isPlacingOrder {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Confirm & Pay ₹\(String(format: "%.2f", viewModel.grandTotal))")
                                .bold()
                        }
                        Spacer()
                    }
                }
                .disabled(viewModel.isPlacingOrder || viewModel.checkoutItems.isEmpty || viewModel.userId == nil)
                .foregroundColor(.white)
                .listRowBackground(viewModel.checkoutItems.isEmpty ? Color.gray : Color(red: 40/255, green: 62/255, blue: 150/255))
            }
        }
        .navigationTitle("Checkout Process")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.fetchUserProfile()
        }
        .alert(isPresented: $viewModel.showAlert) {
            Alert(title: Text("Notice Verification"), message: Text(viewModel.alertMessage), dismissButton: .default(Text("OK")))
        }
        .navigationDestination(isPresented: $viewModel.orderCompletedSuccessfully) {
            ThankYouView(
                orderId: viewModel.generatedOrderId,
                customerName: viewModel.username,
                shippingAddress: viewModel.address,
                amountPaid: viewModel.grandTotal,
                paymentMethod: viewModel.selectedPaymentMethod.uppercased()
            )
        }
    }
}
