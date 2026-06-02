import SwiftUI

struct HomeLandingTabView: View {
    @StateObject private var viewModel = UserDashboardViewModel()
    @State private var currentBannerIndex = 0
    var onShopNowPressed: () -> Void
    @ObservedObject var cartViewModel: CartViewModel
    
    let timer = Timer.publish(every: 3.5, on: .main, in: .common).autoconnect()
    
    // Core Brand Theme Palette
    private let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    private let backgroundNeutral = Color(.systemGroupedBackground)
    
    let bannerImages = [
        "https://images.unsplash.com/photo-1547996160-81dfa63595aa?auto=format&fit=crop&w=800&q=80",
        "https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=800&q=80",
        "https://images.unsplash.com/photo-1614162692292-7ac56d7f7f1e?auto=format&fit=crop&w=800&q=80"
    ]
    
    let bannerTitles = [
        "Crafted Elegance",
        "Precision Smartwear",
        "Timeless Classics"
    ]
    
    let categories = [
        (name: "Luxury", icon: "crown.fill", color: Color.orange),
        (name: "Sport", icon: "figure.run", color: Color.green),
        (name: "Smart", icon: "applewatch", color: Color.blue),
        (name: "Classic", icon: "clock.fill", color: Color.purple)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 28) {
                    
                    // --- 1. HERO CAROUSEL MODULE ---
                    VStack(spacing: 12) {
                        TabView(selection: $currentBannerIndex) {
                            ForEach(0..<bannerImages.count, id: \.self) { index in
                                ZStack(alignment: .bottomLeading) {
                                    GeometryReader { geo in
                                        AsyncImage(url: URL(string: bannerImages[index])) { phase in
                                            if let img = phase.image {
                                                img.resizable().aspectRatio(contentMode: .fill)
                                            } else {
                                                Color(.secondarySystemBackground)
                                            }
                                        }
                                        .frame(width: geo.size.width, height: geo.size.height)
                                    }
                                    
                                    // Smooth Gradient Shading Mask
                                    LinearGradient(
                                        gradient: Gradient(colors: [.black.opacity(0.75), .black.opacity(0.2), .clear]),
                                        startPoint: .bottom,
                                        endPoint: .top
                                    )
                                    
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("NEW ARRIVALS")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.orange)
                                            .tracking(2)
                                        
                                        Text(bannerTitles[index])
                                            .font(.system(size: 24, weight: .bold, design: .rounded))
                                            .foregroundColor(.white)
                                            .padding(.bottom, 4)
                                        
                                        Button(action: { onShopNowPressed() }) {
                                            Text("Explore Collection")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(.black)
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 8)
                                                .background(Color.white)
                                                .cornerRadius(8)
                                        }
                                    }
                                    .padding(20)
                                }
                                .tag(index)
                            }
                        }
                        .frame(height: 210)
                        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never)) // Hiding native dots for custom design
                        .cornerRadius(16)
                        
                        // Custom Pill-Style Page Indicators
                        HStack(spacing: 6) {
                            ForEach(0..<bannerImages.count, id: \.self) { index in
                                Capsule()
                                    .fill(currentBannerIndex == index ? brandColor : brandColor.opacity(0.2))
                                    .frame(width: currentBannerIndex == index ? 18 : 6, height: 6)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentBannerIndex)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .onReceive(timer) { _ in
                        if !viewModel.isLoading {
                            withAnimation {
                                currentBannerIndex = (currentBannerIndex + 1) % bannerImages.count
                            }
                        }
                    }
                    
                    // --- 2. INTERACTIVE CATEGORIES GRID ---
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Browse Categories")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 16)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(categories, id: \.name) { cat in
                                    Button(action: { onShopNowPressed() }) {
                                        HStack(spacing: 10) {
                                            ZStack {
                                                Circle()
                                                    .fill(cat.color.opacity(0.12))
                                                    .frame(width: 40, height: 40)
                                                
                                                Image(systemName: cat.icon)
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundColor(cat.color)
                                            }
                                            
                                            Text(cat.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(.primary)
                                        }
                                        .padding(.vertical, 10)
                                        .padding(.leading, 10)
                                        .padding(.trailing, 16)
                                        .background(Color(.systemBackground))
                                        .cornerRadius(12)
                                        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    
                    // --- 3. FEATURED MODELS SIDE SCROLLER ---
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Featured Models")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            Button(action: { onShopNowPressed() }) {
                                HStack(spacing: 4) {
                                    Text("See All")
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(brandColor)
                            }
                        }
                        .padding(.horizontal, 16)
                        
                        if viewModel.isLoading {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: brandColor))
                                Spacer()
                            }
                            .frame(height: 180)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(viewModel.products.prefix(4)) { item in
                                        NativeProductCard(
                                            item: item,
                                            isWishlisted: viewModel.wishlistProductIds.contains(item.productId),
                                            isProcessingCart: viewModel.processingProductIds.contains(item.productId),
                                            onWishlistToggle: {
                                                Task { _ = await viewModel.toggleWishlistAction(productId: item.productId) }
                                            },
                                            onAddToCartToggle: {
                                                Task {
                                                    _ = await viewModel.addProductToCart(productId: item.productId)
                                                    await cartViewModel.fetchCart()
                                                }
                                            }
                                        )
                                        .frame(width: 165)
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                    }
                    
                    // --- 4. VALUE PROMOTION BANNER ---
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Premium Warranty Included")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text("Get up to 2 years premium coverage on selected luxury mechanical movements.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.8))
                                .lineSpacing(2)
                        }
                        
                        Spacer()
                        
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.15))
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 24))
                                .foregroundColor(.orange)
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(
                                gradient: Gradient(colors: [brandColor, brandColor.opacity(0.85)]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                    )
                    .shadow(color: brandColor.opacity(0.15), radius: 10, x: 0, y: 6)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Tick Tock Trends")
            .navigationBarTitleDisplayMode(.inline)
            .background(backgroundNeutral.edgesIgnoringSafeArea(.all))
            .task {
                await viewModel.fetchProductsFromAPI()
                await viewModel.fetchUserWishlistIds()
            }
        }
    }
}
