//
//  AboutView.swift
//  Switch
//
//  Created by zicorn on 2025/6/25.
//

import SwiftUI

struct AboutView: View {
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            // 应用图标
            Image(systemName: "keyboard")
                .font(.system(size: 80))
                .foregroundColor(.blue)
                .padding(.top, 30)
            
            // 应用名称和版本
            Text("Switch")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Version 1.0.0")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 描述信息
            Text("macOS全局快捷键管理工具")
                .font(.headline)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 10)
            
            Text("允许用户为常用应用程序设置全局快捷键，实现快速启动和切换")
                .font(.body)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .foregroundColor(.secondary)
            
            // 版权信息
            Text("© 2023 Switch Team")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 20)
        }
        .frame(width: 400, height: 400)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

#Preview {
    return AboutView(onClose: {})
}
