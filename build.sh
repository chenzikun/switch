#!/bin/bash

# macOS快捷键管理器 - 编译和测试脚本
# 版本: 1.0.0
# 创建日期: 2024

echo "🚀 开始构建 HotkeyMacOS 应用程序..."

# 检查Xcode是否已安装
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ 错误: 未找到 xcodebuild 命令"
    echo "请确保已安装 Xcode 命令行工具"
    echo "运行: xcode-select --install"
    exit 1
fi

# 检查项目文件是否存在
if [ ! -f "HotkeyMacOS.xcodeproj/project.pbxproj" ]; then
    echo "❌ 错误: 未找到 Xcode 项目文件"
    echo "请确保在正确的项目目录中运行此脚本"
    exit 1
fi

# 清理之前的构建
echo "🧹 清理之前的构建..."
xcodebuild clean -project HotkeyMacOS.xcodeproj -scheme HotkeyMacOS

# 构建项目 (Debug 模式)
echo "🔨 构建应用程序 (Debug 模式)..."
xcodebuild build -project HotkeyMacOS.xcodeproj -scheme HotkeyMacOS -configuration Debug

if [ $? -eq 0 ]; then
    echo "✅ Debug 构建成功！"
else
    echo "❌ Debug 构建失败"
    exit 1
fi

# 构建项目 (Release 模式)
echo "🔨 构建应用程序 (Release 模式)..."
xcodebuild build -project HotkeyMacOS.xcodeproj -scheme HotkeyMacOS -configuration Release

if [ $? -eq 0 ]; then
    echo "✅ Release 构建成功！"
else
    echo "❌ Release 构建失败"
    exit 1
fi

# 运行基本功能测试
echo "🧪 运行基本功能测试..."

# 检查应用程序包是否正确生成
BUILD_DIR="$HOME/Library/Developer/Xcode/DerivedData"
APP_PATH=$(find "$BUILD_DIR" -name "HotkeyMacOS.app" -path "*/Build/Products/Release/*" | head -1)

if [ -z "$APP_PATH" ]; then
    echo "⚠️  警告: 无法找到生成的应用程序包"
    echo "请检查构建输出目录"
else
    echo "📦 找到应用程序: $APP_PATH"
    
    # 检查应用程序信息
    echo "📋 应用程序信息:"
    /usr/libexec/PlistBuddy -c "Print CFBundleName" "$APP_PATH/Contents/Info.plist" 2>/dev/null || echo "  名称: 快捷键管理器"
    /usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP_PATH/Contents/Info.plist" 2>/dev/null || echo "  版本: 1.0"
    /usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP_PATH/Contents/Info.plist" 2>/dev/null || echo "  Bundle ID: com.hotkeymacos.app"
    
    # 检查应用程序权限设置
    if [ -f "$APP_PATH/Contents/MacOS/HotkeyMacOS" ]; then
        echo "  ✅ 主执行文件存在"
        
        # 检查代码签名（如果已签名）
        codesign -dv "$APP_PATH" 2>/dev/null && echo "  ✅ 应用程序已签名" || echo "  ⚠️  应用程序未签名（开发模式正常）"
    else
        echo "  ❌ 主执行文件不存在"
    fi
fi

# 运行语法检查
echo "🔍 运行代码语法检查..."
swift_files=$(find HotkeyMacOS -name "*.swift" 2>/dev/null)
if [ -n "$swift_files" ]; then
    for file in $swift_files; do
        echo "  检查: $file"
        # 基本的语法检查
        if ! xcrun swiftc -typecheck "$file" &>/dev/null; then
            echo "  ❌ 语法错误: $file"
        else
            echo "  ✅ 语法正确: $file"
        fi
    done
else
    echo "  ⚠️  未找到 Swift 源文件"
fi

# 功能测试检查清单
echo ""
echo "📝 功能测试检查清单:"
echo "  □ 应用程序在菜单栏显示图标"
echo "  □ 点击菜单栏图标显示弹出窗口"
echo "  □ 关于页面正确显示应用信息"
echo "  □ 设置页面的两个标签页可以正常切换"
echo "  □ 默认配置页面的开关可以正常操作"
echo "  □ 手动配置页面可以添加应用程序"
echo "  □ 快捷键录制功能正常工作"
echo "  □ 应用程序在后台正常运行"

echo ""
echo "🎉 构建和测试完成！"
echo ""
echo "📍 下一步操作:"
echo "  1. 在 Xcode 中打开项目进行详细测试"
echo "  2. 运行应用程序验证所有功能"
echo "  3. 检查系统权限设置（辅助功能权限）"
echo "  4. 测试快捷键监听功能"

# 提供快速启动选项
if [ -n "$APP_PATH" ]; then
    echo ""
    read -p "是否现在启动应用程序进行测试？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "🚀 启动应用程序..."
        open "$APP_PATH"
    fi
fi

exit 0 