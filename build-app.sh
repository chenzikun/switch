#!/bin/bash

# macOS应用程序构建脚本
# 构建独立的.app文件用于验证和测试

echo "🚀 开始构建 HotkeyMacOS.app 文件..."

# 检查Xcode是否可用
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ 错误: 需要安装完整版Xcode才能构建应用程序"
    echo "请从App Store安装Xcode，然后重试"
    exit 1
fi

# 清理之前的构建
echo "🧹 清理之前的构建..."
rm -rf build/

# 创建构建目录
mkdir -p build

# 构建应用程序
echo "🔨 构建应用程序..."
xcodebuild \
    -project HotkeyMacOS.xcodeproj \
    -scheme HotkeyMacOS \
    -configuration Release \
    -derivedDataPath build \
    build

if [ $? -eq 0 ]; then
    echo "✅ 构建成功！"
    
    # 查找生成的.app文件
    APP_PATH=$(find build -name "HotkeyMacOS.app" -type d | head -1)
    
    if [ -n "$APP_PATH" ]; then
        echo "📦 应用程序位置: $APP_PATH"
        
        # 复制到当前目录
        cp -r "$APP_PATH" ./HotkeyMacOS.app
        echo "📁 已复制到当前目录: ./HotkeyMacOS.app"
        
        # 显示应用程序信息
        echo ""
        echo "📋 应用程序信息:"
        echo "  大小: $(du -h ./HotkeyMacOS.app | cut -f1)"
        echo "  路径: $(pwd)/HotkeyMacOS.app"
        
        # 验证应用程序
        echo ""
        echo "🧪 验证应用程序..."
        if [ -f "./HotkeyMacOS.app/Contents/MacOS/HotkeyMacOS" ]; then
            echo "  ✅ 可执行文件存在"
        else
            echo "  ❌ 可执行文件缺失"
        fi
        
        if [ -f "./HotkeyMacOS.app/Contents/Info.plist" ]; then
            echo "  ✅ Info.plist 存在"
            VERSION=$(defaults read "$(pwd)/HotkeyMacOS.app/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null)
            if [ -n "$VERSION" ]; then
                echo "  📊 版本: $VERSION"
            fi
        else
            echo "  ❌ Info.plist 缺失"
        fi
        
        echo ""
        echo "🚀 验证方法:"
        echo "  1. 双击运行: open ./HotkeyMacOS.app"
        echo "  2. 命令行运行: ./HotkeyMacOS.app/Contents/MacOS/HotkeyMacOS"
        echo "  3. 查看菜单栏是否出现键盘图标"
        
        # 询问是否立即运行
        read -p "是否现在运行应用程序？(y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            echo "🚀 启动应用程序..."
            open ./HotkeyMacOS.app
            echo "👀 请检查菜单栏右侧是否出现键盘图标"
        fi
        
    else
        echo "❌ 未找到生成的.app文件"
        exit 1
    fi
else
    echo "❌ 构建失败"
    exit 1
fi 