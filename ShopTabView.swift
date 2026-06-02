import SwiftUI

struct ShopTabView: View {
    @StateObject private var viewModel = UserDashboardViewModel()
    @State private var homePath: [DashboardRoute] = []
    @State private var toastMessage: String? = nil
    @State private var searchText: String = ""
    
    // 1. FILTER STATE: Track the active category selection
    @State private var selectedCategory: String = "All"
    
    // Categories matching your product lineup
    let filterCategories = ["All", "Luxury", "Smart", "Sport", "Classic"]
    
    @ObservedObject var cartViewModel: CartViewModel
    
    let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
    
    // 2. DYNAMIC MUTLI-STAGE FILTERING: Combines Category selection and Search query
    var filteredSearchResults: [DashboardProduct] {
        let baseProducts = viewModel.filteredProducts
        
        // Stage A: Filter by Category first
        let categoryFiltered = baseProducts.filter { item in
            if selectedCategory == "All" { return true }
            return (item.category ?? "").localizedCaseInsensitiveContains(selectedCategory)
        }
        
        // Stage B: Filter by Search Query
        if searchText.isEmpty {
            return categoryFiltered
        } else {
            return categoryFiltered.filter { item in
                let nameMatch = (item.name ?? "").localizedCaseInsensitiveContains(searchText)
                let brandMatch = (item.brand ?? "").localizedCaseInsensitiveContains(searchText)
                return nameMatch || brandMatch
            }
        }
    }
    
    var body: some View {
        NavigationStack(path: $homePath) {
            ZStack {
                VStack(spacing: 0) {
                    
                    // 3. HORIZONTAL FILTER CHIPS PILLS BAR
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(filterCategories, id: \.self) { category in
                                Button(action: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        selectedCategory = category
                                    }
                                }) {
                                    Text(category)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(selectedCategory == category ? .white : .secondary)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(selectedCategory == category ? brandColor : Color(.systemGray5))
                                        )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 10)
                    }
                    .background(Color(.systemBackground))
                    
                    Divider()
                    
                    // Main Grid Content Loop Architecture
                    if viewModel.isLoading {
                        ProgressView("Fetching Collection Grid...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if filteredSearchResults.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "clock.badge.exclamationmark")
                                .font(.system(size: 50))
                                .foregroundColor(.secondary)
                            Text("No watches found under this collection criteria.")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(filteredSearchResults) { item in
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
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search watch models, brands...")
            .background(Color(.systemGray6).edgesIgnoringSafeArea(.all))
            .task {
                await viewModel.fetchProductsFromAPI()
                await viewModel.fetchUserWishlistIds()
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
