import SwiftUI

struct AboutView: View {
    let onBack: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // 应用图标
            Image(systemName: "keyboard")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            // 应用标题
            Text(NSLocalizedString("about_title", comment: ""))
                .font(.largeTitle)
                .fontWeight(.bold)
            
            // 版本信息
            VStack(spacing: 8) {
                Text("\(NSLocalizedString("version", comment: "")) 1.0.3")
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Text(NSLocalizedString("description", comment: ""))
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
            }
            
            Spacer()
            
            // 版权信息
            Text(NSLocalizedString("copyright", comment: ""))
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            // 返回按钮
            Button(NSLocalizedString("back_to_main", comment: "")) {
                onBack()
            }
            .buttonStyle(.borderedProminent)
            .padding(.bottom, 20)
        }
        .padding()
    }
}

#Preview {
    AboutView(onBack: {})
} 