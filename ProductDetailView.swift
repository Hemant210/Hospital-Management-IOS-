import SwiftUI

struct ProductDetailView: View {
    let product: WishlistProduct
    @ObservedObject var viewModel: WishlistViewModel
    @State private var isAddedToCart = false
    
    // Core Brand Theme Palette
    private let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                
                // --- PREMIUM FULL-WIDTH IMAGE HERO ---
                ZStack(alignment: .topTrailing) {
                    AsyncImage(url: URL(string: "http://172.22.10.176:5299\(product.imageUrl)")) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        default:
                            Color(.secondarySystemBackground)
                                .overlay(
                                    Image(systemName: "photo")
                                        .font(.system(size: 36, weight: .light))
                                        .foregroundColor(.secondary)
                                )
                        }
                    }
                    .frame(width: UIScreen.main.bounds.width, height: 400)
                    .clipped()
                }
                
                // --- STRUCTURAL INFORMATION CONTENT BLOCK ---
                VStack(alignment: .leading, spacing: 24) {
                    
                    // Title and Price Block Layout
                    VStack(alignment: .leading, spacing: 12) {
                        Text(product.name)
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("₹\(String(format: "%.2f", product.price))")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(brandColor)
                            
                            Text("Tax Included")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color(.systemGray6))
                                .cornerRadius(6)
                        }
                    }
                    
                    Divider()
                    
                    // Detailed Content Block Layout
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Product Description")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.primary)
                            .textCase(.uppercase)
                            .tracking(1.0)
                        
                        Text(product.description ?? "This premium style is crafted with top-tier materials to guarantee long-lasting durability and exceptional comfort throughout your day.")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundColor(.secondary)
                            .lineSpacing(6)
                    }
                }
                .padding(.top, 24)
                .padding(.horizontal, 24)
            }
            .padding(.bottom, 120) // Clean scrolling spacer padding to clear bottom utility shelf
        }
        .edgesIgnoringSafeArea(.top)
        .navigationBarTitleDisplayMode(.inline)
        
        // --- FLOATING TRANSLUCENT BOTTOM INTERACTION CONTROL PANEL ---
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                Divider()
                
                Button(action: {
                    Task {
                        await viewModel.addItemToCart(product: product)
                        let impactMed = UIImpactFeedbackGenerator(style: .medium)
                        impactMed.impactOccurred() // Native feedback interaction trigger
                        
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            isAddedToCart = true
                        }
                    }
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: isAddedToCart ? "bag.fill.badge.checkmark" : "bag.fill")
                            .font(.system(size: 17, weight: .bold))
                        Text(isAddedToCart ? "Added to Bag" : "Add to Bag")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(isAddedToCart ? Color.green : brandColor)
                    .cornerRadius(14)
                    .shadow(color: (isAddedToCart ? Color.green : brandColor).opacity(0.25), radius: 10, x: 0, y: 6)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .scaleEffect(isAddedToCart ? 1.02 : 1.0)
                }
            }
            .background(.ultraThinMaterial)
        }
    }
}
