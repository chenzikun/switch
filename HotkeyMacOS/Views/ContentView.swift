import SwiftUI

struct ContentView: View {
    @State private var currentView: ViewType = .main
    
    enum ViewType {
        case main
        case about
        case settings
    }
    
    var body: some View {
        Group {
            switch currentView {
            case .main:
                MainView(
                    onAbout: { currentView = .about },
                    onSettings: { currentView = .settings }
                )
            case .about:
                AboutView(onBack: { currentView = .main })
            case .settings:
                SettingsView(onBack: { currentView = .main })
            }
        }
        .frame(width: 400, height: 600)
    }
}

struct MainView: View {
    let onAbout: () -> Void
    let onSettings: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            // 应用图标
            Image(systemName: "keyboard")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            // 标题
            Text(NSLocalizedString("main_title", comment: ""))
                .font(.largeTitle)
                .fontWeight(.bold)
            
            // 欢迎信息
            Text(NSLocalizedString("welcome_message", comment: ""))
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            Spacer()
            
            // 按钮组
            VStack(spacing: 16) {
                Button(NSLocalizedString("settings", comment: "")) {
                    onSettings()
                }
                .buttonStyle(.borderedProminent)
                .frame(width: 200)
                
                Button(NSLocalizedString("about", comment: "")) {
                    onAbout()
                }
                .buttonStyle(.bordered)
                .frame(width: 200)
            }
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
} 