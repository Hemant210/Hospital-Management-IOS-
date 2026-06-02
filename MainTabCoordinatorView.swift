import SwiftUI

struct MainTabCoordinatorView: View {
    // Nested enum manages all 5 high-end tabs perfectly
    enum DashboardTab {
        case home
        case shop
        case wishlist
        case cart
        case profile
        
        var title: String {
            switch self {
            case .home: return "Home"
            case .shop: return "Shop"
            case .wishlist: return "Wishlist"
            case .cart: return "Cart"
            case .profile: return "Profile"
            }
        }
        
        var icon: String {
            switch self {
            case .home: return "house.fill"
            case .shop: return "square.grid.2x2.fill"
            case .wishlist: return "heart.fill"
            case .cart: return "cart.fill"
            case .profile: return "person.fill"
            }
        }
    }

    @AppStorage("isUserLoggedIn") private var isUserLoggedIn: Bool = true
    @State private var selectedTab: DashboardTab = .home
    @StateObject private var cartVM = CartViewModel()
    
    private var cartBadgeCount: Int {
        cartVM.cartItems.reduce(0) { $0 + $1.quantity }
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            
            // Track 1: Premium Landing Screen
            HomeLandingTabView(onShopNowPressed: { selectedTab = .shop }, cartViewModel: cartVM)
                .tabItem { Label(DashboardTab.home.title, systemImage: DashboardTab.home.icon) }
                .tag(DashboardTab.home)
            
            // Track 2: Dedicated Product Collection Grid
            ShopTabView(cartViewModel: cartVM)
                .tabItem { Label(DashboardTab.shop.title, systemImage: DashboardTab.shop.icon) }
                .tag(DashboardTab.shop)
                
            // Track 3: Saved Wishlist Gallery Module
            WishlistTabView()
                .tabItem { Label(DashboardTab.wishlist.title, systemImage: DashboardTab.wishlist.icon) }
                .tag(DashboardTab.wishlist)
            
            // Track 4: Shopping Bag Cart Canvas
            NavigationStack {
                Group {
                    if cartVM.isLoading && cartVM.cartItems.isEmpty {
                        ProgressView("Syncing Storage Items...")
                    } else if cartVM.cartItems.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "cart")
                                .font(.system(size: 60))
                                .foregroundColor(.secondary)
                            Text("Your cart is empty")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                    } else {
                        List {
                            ForEach(cartVM.cartItems) { item in
                                HStack(spacing: 12) {
                                    AsyncImage(url: URL(string: "http://172.22.10.176:5299\(item.imageUrl)")) { img in
                                        img.resizable().aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Color(.systemGray5)
                                    }
                                    .frame(width: 75, height: 75)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.productName).font(.subheadline).bold()
                                        
                                        let safeItemPrice = item.price.isNaN || item.price.isInfinite ? 0.0 : item.price
                                        Text("₹\(String(format: "%.2f", safeItemPrice))")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        
                                        HStack(spacing: 16) {
                                            Button(action: {
                                                Task { await cartVM.updateQuantity(cartItemId: item.cartitemId, newQty: item.quantity - 1) }
                                            }) {
                                                Image(systemName: "minus.circle").foregroundColor(.secondary)
                                            }
                                            .disabled(item.quantity <= 1)
                                            
                                            Text("\(item.quantity)").font(.subheadline).bold()
                                            
                                            Button(action: {
                                                Task { await cartVM.updateQuantity(cartItemId: item.cartitemId, newQty: item.quantity + 1) }
                                            }) {
                                                Image(systemName: "plus.circle").foregroundColor(.secondary)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        .padding(.top, 4)
                                    }
                                    
                                    Spacer()
                                    
                                    let rowPrice = item.price.isNaN || item.price.isInfinite ? 0.0 : item.price
                                    let safeQuantity = item.quantity <= 0 ? 1 : item.quantity
                                    let finalCalculatedSubtotal = rowPrice * Double(safeQuantity)
                                    
                                    Text("₹\(String(format: "%.2f", finalCalculatedSubtotal))")
                                        .font(.subheadline)
                                        .bold()
                                }
                                .padding(.vertical, 4)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        Task { await cartVM.removeItem(cartItemId: item.cartitemId) }
                                    } label: {
                                        Label("Remove", systemImage: "trash")
                                    }
                                }
                            }
                            
                            Section {
                                HStack {
                                    Text("Total Price :").bold()
                                    Spacer()
                                    
                                    let safeTotalPrice = cartVM.totalPrice.isNaN || cartVM.totalPrice.isInfinite ? 0.0 : cartVM.totalPrice
                                    Text("₹\(String(format: "%.2f", safeTotalPrice))")
                                        .font(.headline)
                                        .foregroundColor(Color(red: 40/255, green: 62/255, blue: 150/255))
                                        .bold()
                                }
                                
                                NavigationLink(destination: CheckoutView(initialCartItems: cartVM.cartItems)) {
                                    Text("Proceed to Checkout")
                                        .font(.subheadline).bold()
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                }
                                .listRowBackground(Color(red: 40/255, green: 62/255, blue: 150/255))
                            }
                        }
                        .listStyle(.insetGrouped)
                    }
                }
                .navigationTitle("Your Cart")
                .refreshable { await cartVM.fetchCart() }
                .alert(isPresented: $cartVM.showNotification) {
                    Alert(title: Text("Notice"), message: Text(cartVM.alertMessage), dismissButton: .default(Text("OK")))
                }
            }
            .tabItem { Label(DashboardTab.cart.title, systemImage: DashboardTab.cart.icon) }
            .tag(DashboardTab.cart)
            .badge(cartBadgeCount > 0 ? cartBadgeCount : 0)
            
            // Track 5: Profile System Settings
            ProfileSettingsView(isUserLoggedIn: $isUserLoggedIn)
                .tabItem { Label(DashboardTab.profile.title, systemImage: DashboardTab.profile.icon) }
                .tag(DashboardTab.profile)
        }
        .accentColor(Color(red: 40/255, green: 62/255, blue: 150/255))
        .task { await cartVM.fetchCart() }
    }
}
