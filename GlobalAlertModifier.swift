import SwiftUI

struct GlobalAlertModifier: ViewModifier {
    @ObservedObject var alertManager: AlertManager
    let brandColor = Color(red: 40/255, green: 62/255, blue: 150/255)
    
    func body(content: Content) -> some View {
        ZStack {
            content
                .disabled(alertManager.showAlert) // Prevent interaction with screens underneath
            
            if alertManager.showAlert, let alertData = alertManager.currentAlert {
                ZStack {
                    // Dark Dim Backdrop
                    Color.black.opacity(0.4)
                        .edgesIgnoringSafeArea(.all)
                        .transition(.opacity)
                    
                    // Center Card Window
                    VStack(spacing: 22) {
                        ZStack {
                            Circle()
                                .fill(alertData.isError ? Color.red.opacity(0.1) : brandColor.opacity(0.1))
                                .frame(width: 60, height: 60)
                            
                            Image(systemName: alertData.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(alertData.isError ? .red : brandColor)
                        }
                        
                        VStack(spacing: 8) {
                            Text(alertData.title)
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text(alertData.message)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 10)
                        }
                        
                        Button(action: {
                            alertManager.dismiss()
                        }) {
                            Text("Continue")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(alertData.isError ? Color.red : brandColor)
                                .cornerRadius(12)
                        }
                    }
                    .padding(24)
                    .background(Color(.systemBackground))
                    .cornerRadius(24)
                    .shadow(color: Color.black.opacity(0.15), radius: 20, x: 0, y: 10)
                    .padding(.horizontal, 38)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
                .zIndex(999) // Force layout layer straight to top stack
            }
        }
    }
}

// Clean extension syntax helper
extension View {
    func useGlobalAlerts(managedBy manager: AlertManager) -> some View {
        self.modifier(GlobalAlertModifier(alertManager: manager))
    }
}
