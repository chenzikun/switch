import SwiftUI

struct ContentView: View {
    @StateObject private var userSettings = UserSettings.shared
    @State private var showingSettings = false
    @State private var showingFilePicker = false
    
    var body: some View {
        VStack {
            Text("Switch")
                .font(.largeTitle)
                .padding()
            
            Text("应用快速切换工具")
                .font(.subheadline)
                .padding(.bottom)
            
            List {
                ForEach(userSettings.applications) { app in
                    HStack {
                        Text(app.name)
                        Spacer()
                        Text(app.shortcut ?? "未设置")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(minHeight: 200)
            
            HStack {
                Button("添加应用") {
                    showingFilePicker = true
                }
                
                Spacer()
                
                Button("设置") {
                    showingSettings = true
                }
            }
            .padding()
        }
        .padding()
        .frame(width: 400, height: 500)
        .sheet(isPresented: $showingSettings) {
            SettingsView(onBack: {
                showingSettings = false
            })
        }
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.application],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    addApplication(from: url)
                }
            case .failure(let error):
                print("文件选择失败: \(error)")
            }
        }
    }
    
    private func addApplication(from url: URL) {
        // 请求访问权限
        guard url.startAccessingSecurityScopedResource() else {
            print("无法访问文件: \(url)")
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        // 获取图标但不单独存储，因为HotKeyApp会自动获取
        _ = NSWorkspace.shared.icon(forFile: url.path)
        
        let app = HotkeyApp(
            name: url.deletingPathExtension().lastPathComponent,
            path: url.path,
            shortcut: nil
        )
        
        withAnimation {
            userSettings.applications.append(app)
        }
    }
}

#Preview {
    ContentView()
}
