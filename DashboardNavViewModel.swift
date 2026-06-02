import Foundation
import SwiftUI

@MainActor
class DashboardNavViewModel: ObservableObject {
    @Published var cartCount: Int = 0
    @Published var isLoggedOut: Bool = false
    
    private let cartAPIURL = "http://localhost:5299/api/Cart/GetCart"
    
    func fetchCartBadgeCount() async {
        guard let userId = UserDefaults.standard.string(forKey: "UserId") else { return }
        guard let url = URL(string: "\(cartAPIURL)?userId=\(userId)") else { return }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return }
            
          
        } catch {
            print("⚠️ API Cart Fetch Fallback: \(error.localizedDescription)")
        }
    }
    
    func performSessionLogout() {
        UserDefaults.standard.removeObject(forKey: "token")
        UserDefaults.standard.removeObject(forKey: "UserId")
        withAnimation {
            self.isLoggedOut = true
        }
    }
}
