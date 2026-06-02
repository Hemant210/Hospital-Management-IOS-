import SwiftUI

struct WishlistTabView: View {
    @StateObject private var viewModel = WishlistViewModel()
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.wishlistItems.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Loading your saved styles...")
                            .foregroundColor(.secondary)
                            .font(.subheadline)
                    }
                } else if viewModel.wishlistItems.isEmpty {
                    // Premium Empty State View
                    VStack(spacing: 20) {
                        Image(systemName: "heart.broken.fill")
                            .font(.system(size: 70))
                            .foregroundColor(.gray.opacity(0.4))
                        
                        Text("Your wishlist is empty")
                            .font(.title3)
                            .bold()
                        
                        Text("Save your absolute favorite products here\nto review and secure them later.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                } else {
                    List {
                        ForEach(viewModel.wishlistItems) { item in
                            // Seamless row navigation value injection
                            NavigationLink(value: item.product) {
                                HStack(spacing: 14) {
                                    // Product Image Block
                                    AsyncImage(url: URL(string: "http://172.22.10.176:5299\(item.product.imageUrl)")) { phase in
                                        switch phase {
                                        case .success(let image):
                                            image.resizable()
                                                .aspectRatio(contentMode: .fill)
                                        default:
                                            Color(.systemGray5)
                                                .overlay(Image(systemName: "clock").foregroundColor(.gray))
                                        }
                                    }
                                    .frame(width: 80, height: 80)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .shadow(color: Color.black.opacity(0.05), radius: 4)
                                    
                                    // Descriptive Blocks
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.product.name)
                                            .font(.subheadline)
                                            .bold()
                                            .lineLimit(1)
                                        
                                        Text("₹\(String(format: "%.2f", item.product.price))")
                                            .font(.subheadline)
                                            .bold()
                                            .foregroundColor(Color(red: 40/255, green: 62/255, blue: 150/255))
                                        
                                        if let formattedDate = formatDate(item.wishlistDate) {
                                            Text("Saved: \(formattedDate)")
                                                .font(.system(size: 11))
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    
                                    Spacer()
                                    
                                    // Add to Cart Fast-Trigger Action Button
                                    Button(action: {
                                        Task { await viewModel.addItemToCart(product: item.product) }
                                    }) {
                                        Image(systemName: "cart.badge.plus")
                                            .font(.body)
                                            .bold()
                                            .foregroundColor(.white)
                                            .padding(10)
                                            .background(Color(red: 40/255, green: 62/255, blue: 150/255))
                                            .clipShape(Circle())
                                    }
                                    .buttonStyle(.plain) // Prevents Row Tap Collision
                                }
                                .padding(.vertical, 4)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await viewModel.removeFromWishlist(productId: item.product.productId) }
                                } label: {
                                    Label("Remove", systemImage: "heart.slash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Your Wishlist")
            // Routing destination listener catching product tapping events
            .navigationDestination(for: WishlistProduct.self) { product in
                ProductDetailView(product: product, viewModel: viewModel)
            }
            .refreshable {
                await viewModel.fetchWishlist()
            }
            .task {
                await viewModel.fetchWishlist()
            }
            .alert(isPresented: $viewModel.showAlert) {
                Alert(
                    title: Text("Notice Verification"),
                    message: Text(viewModel.alertMessage),
                    dismissButton: .default(Text("OK"))
                )
            }
        }
    }
    
    private func formatDate(_ dateString: String) -> String? {
        let inputFormatter = ISO8601DateFormatter()
        inputFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        if let date = inputFormatter.date(from: dateString) {
            let outputFormatter = DateFormatter()
            outputFormatter.dateStyle = .medium
            return outputFormatter.string(from: date)
        }
        return nil
    }
}
