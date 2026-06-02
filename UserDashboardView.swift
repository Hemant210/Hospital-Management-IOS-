import SwiftUI

struct UserDashboardView: View {
    @StateObject private var viewModel = UserDashboardViewModel()
    @State private var homePath: [DashboardRoute] = []
    @State private var toastMessage: String? = nil
    
    // Shared reference passed to look up badge counts on insertions
    @ObservedObject var cartViewModel: CartViewModel
    
    let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
    
    var body: some View {
        NavigationStack(path: $homePath) {
            ZStack {
                VStack(spacing: 0) {
                    if viewModel.isLoading {
                        ProgressView("Fetching Collection Grid...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(viewModel.filteredProducts) { item in
                                    NativeProductCard(
                                        item: item,
                                        isWishlisted: viewModel.wishlistProductIds.contains(item.productId),
                                        isProcessingCart: viewModel.processingProductIds.contains(item.productId),
                                        onWishlistToggle: {
                                            Task {
                                                let msg = await viewModel.toggleWishlistAction(productId: item.productId)
                                                triggerToast(msg)
                                            }
                                        },
                                        onAddToCartToggle: {
                                            Task {
                                                let result = await viewModel.addProductToCart(productId: item.productId)
                                                triggerToast(result.message)
                                                // Updates Badge count across parent layout views immediately
                                                await cartViewModel.fetchCart()
                                            }
                                        }
                                    )
                                    .onTapGesture {
                                        homePath.append(.productDetail(product: item))
                                    }
                                }
                            }
                            .padding(.horizontal)
                            .padding(.top, 12)
                        }
                    }
                }
                
                if let toast = toastMessage {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.85))
                            .clipShape(Capsule())
                            .padding(.bottom, 30)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    .animation(.spring(), value: toastMessage)
                }
            }
            .navigationTitle("Tick Tock Trends")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await viewModel.fetchProductsFromAPI()
                await viewModel.fetchUserWishlistIds() // Syncs startup heart configurations
            }
            .refreshable {
                await viewModel.fetchProductsFromAPI()
                await viewModel.fetchUserWishlistIds()
            }
            .navigationDestination(for: DashboardRoute.self) { route in
                switch route {
                case .productDetail(let product):
                    DetailWorkspaceDestinationView(product: product)
                }
            }
        }
    }
    
    private func triggerToast(_ msg: String) {
        toastMessage = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if toastMessage == msg { toastMessage = nil }
        }
    }
}

// ==========================================
// SUB-VIEW: INDEPENDENT CARD MODULE
// ==========================================
struct NativeProductCard: View {
    let item: DashboardProduct
    let isWishlisted: Bool
    let isProcessingCart: Bool
    var onWishlistToggle: () -> Void
    var onAddToCartToggle: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: "http://172.22.10.176:5299\(item.imageUrl ?? "")")) { phase in
                    switch phase {
                    case .success(let img):
                        img
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 120)
                    default:
                        ZStack {
                            Color(.systemGray6)
                            Image(systemName: "clock").foregroundColor(.secondary)
                        }
                        .frame(height: 120)
                    }
                }
                .frame(maxWidth: .infinity)
                .cornerRadius(10)
                .clipped()
                
                Button(action: { onWishlistToggle() }) {
                    Image(systemName: isWishlisted ? "heart.fill" : "heart")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(isWishlisted ? .red : Color(red: 40/255, green: 62/255, blue: 150/255))
                        .padding(8)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                        .shadow(radius: 2)
                }
                .buttonStyle(PlainButtonStyle())
                .padding(6)
            }
            
            Text(item.name ?? "Premium Model Watch")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.primary)
                .lineLimit(1)
            
            HStack(spacing: 4) {
                Circle()
                    .fill(item.isOutOfStock ? Color.red : Color.green)
                    .frame(width: 6, height: 6)
                Text(item.isOutOfStock ? "Sold Out" : "In Stock")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(item.isOutOfStock ? .red : .green)
            }
            
            HStack {
                Text("₹\(Int(item.price).toLocaleString())")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button(action: { onAddToCartToggle() }) {
                    if isProcessingCart {
                        ProgressView().scaleEffect(0.7)
                    } else {
                        Image(systemName: item.isOutOfStock ? "xmark.circle" : "cart.badge.plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(item.isOutOfStock ? Color.gray : Color(red: 40/255, green: 62/255, blue: 150/255))
                            .clipShape(Circle())
                    }
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(item.isOutOfStock || isProcessingCart)
            }
            .padding(.top, 2)
        }
        .padding(8)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
        .contentShape(Rectangle())
    }
}

// ==========================================
// SUB-VIEW: WATCH SPECIFICATION DETAILS
// ==========================================
struct DetailWorkspaceDestinationView: View {
    let product: DashboardProduct
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                AsyncImage(url: URL(string: "http://172.22.10.176:5299\(product.imageUrl ?? "")")) { phase in
                    if let image = phase.image {
                        image.resizable().aspectRatio(contentMode: .fit)
                    } else {
                        Color(.systemGray5)
                    }
                }
                .frame(maxHeight: 300)
                .frame(maxWidth: .infinity)
                .background(Color.white)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text(product.name ?? "Exclusive Watch Edition")
                        .font(.system(size: 24, weight: .bold))
                    
                    if let brand = product.brand {
                        Text("Brand: \(brand)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Text("₹\(Int(product.price).toLocaleString())")
                        .font(.system(size: 22, weight: .black))
                        .foregroundColor(Color(red: 40/255, green: 62/255, blue: 150/255))
                    
                    Divider()
                    
                    Text("Product Overview & Specifications")
                        .font(.headline)
                    Text("Experience luxury engineering loops with this exceptional \(product.category ?? "Classic") catalog timepiece built with modern architecture design parameters to elevate your collection standard layout options.")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .lineSpacing(4)
                }
                .padding()
            }
        }
        .navigationTitle(product.name ?? "Details")
        .navigationBarTitleDisplayMode(.inline)
    }
}
