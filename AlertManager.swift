import SwiftUI

// Struct to hold dynamic alert data from any screen or API response
struct CustomAlertData {
    let title: String
    let message: String
    var isError: Bool = false
    var action: (() -> Void)? = nil
}

class AlertManager: ObservableObject {
    @Published var currentAlert: CustomAlertData? = nil
    @Published var showAlert: Bool = false
    
    // Call this function from any screen to present the alert instantly
    func present(title: String, message: String, isError: Bool = false, onConfirm: (() -> Void)? = nil) {
        DispatchQueue.main.async {
            self.currentAlert = CustomAlertData(title: title, message: message, isError: isError, action: onConfirm)
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                self.showAlert = true
            }
        }
    }
    
    func dismiss() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            self.showAlert = false
        }
        // Run custom screen callback redirects after dismissal completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.currentAlert?.action?()
            self.currentAlert = nil
        }
    }
}
