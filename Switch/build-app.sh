#!/bin/bash

# macOS应用程序构建脚本
# 构建独立的.app文件用于验证和测试

echo "🚀 开始构建 Switch.app 文件..."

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
    -project Switch.xcodeproj \
    -scheme Switch \
    -configuration Release \
    -derivedDataPath build \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGN_STYLE=Manual \
    CODE_SIGN_ENTITLEMENTS="" \
    DEVELOPMENT_TEAM="" \
    build

if [ $? -eq 0 ]; then
    echo "✅ 构建成功！"
    
    # 查找生成的.app文件
    APP_PATH=$(find build -name "Switch.app" -type d | head -1)
    
    if [ -n "$APP_PATH" ]; then
        echo "📦 应用程序位置: $APP_PATH"
        
        # 复制到仓库 dist/（先删除旧的，避免嵌套）
        mkdir -p ../dist
        rm -rf ../dist/Switch.app
        cp -r "$APP_PATH" ../dist/Switch.app
        echo "📁 已复制到: ../dist/Switch.app"
        
        # 使用 ad-hoc 签名（不含沙盒限制），确保在 M 芯片 Mac 上可运行
        echo "✍️  重新签名应用（去除沙盒限制）..."
        codesign --force --sign - ../dist/Switch.app
        echo "✅ 签名完成"
        
        # 确保本地化文件被正确复制
        echo "🌐 检查本地化文件..."
        mkdir -p "../dist/Switch.app/Contents/Resources/en.lproj"
        mkdir -p "../dist/Switch.app/Contents/Resources/zh-Hans.lproj"
        cp -f "./Resources/en.lproj/Localizable.strings" "../dist/Switch.app/Contents/Resources/en.lproj/"
        cp -f "./Resources/zh-Hans.lproj/Localizable.strings" "../dist/Switch.app/Contents/Resources/zh-Hans.lproj/"
        
        # 复制SVG图标到应用资源目录
        echo "🖼️ 复制菜单栏图标..."
        mkdir -p "../dist/Switch.app/Contents/Resources/Icons"
        cp -f "../codes/resources/icons/switch-window.svg" "../dist/Switch.app/Contents/Resources/Icons/"
        
        # 创建配置文件告诉应用程序使用自定义图标
        echo "⚙️ 创建图标配置文件..."
        cat > "../dist/Switch.app/Contents/Resources/icon_config.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>MenuBarIconPath</key>
    <string>Icons/switch-window.svg</string>
    <key>UseCustomIcon</key>
    <true/>
</dict>
</plist>
EOF
        
        # 显示应用程序信息
        echo ""
        echo "📋 应用程序信息:"
        echo "  大小: $(du -h ../dist/Switch.app | cut -f1)"
        echo "  路径: $(cd .. && pwd)/dist/Switch.app"
        
        # 验证应用程序
        echo ""
        echo "🧪 验证应用程序..."
        if [ -f "../dist/Switch.app/Contents/MacOS/Switch" ]; then
            echo "  ✅ 可执行文件存在"
        else
            echo "  ❌ 可执行文件缺失"
        fi
        
        if [ -f "../dist/Switch.app/Contents/Info.plist" ]; then
            echo "  ✅ Info.plist 存在"
            VERSION=$(defaults read "$(cd .. && pwd)/dist/Switch.app/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null)
            if [ -n "$VERSION" ]; then
                echo "  📊 版本: $VERSION"
            fi
        else
            echo "  ❌ Info.plist 缺失"
        fi
        
        # 验证本地化文件
        if [ -f "../dist/Switch.app/Contents/Resources/en.lproj/Localizable.strings" ]; then
            echo "  ✅ 英文本地化文件存在"
        else
            echo "  ❌ 英文本地化文件缺失"
        fi
        
        if [ -f "../dist/Switch.app/Contents/Resources/zh-Hans.lproj/Localizable.strings" ]; then
            echo "  ✅ 中文本地化文件存在"
        else
            echo "  ❌ 中文本地化文件缺失"
        fi
        
        echo ""
        echo "🚀 验证方法:"
        echo "  1. 双击运行: open ../dist/Switch.app"
        echo "  2. 命令行运行: ../dist/Switch.app/Contents/MacOS/Switch"
        echo "  3. 查看菜单栏是否出现键盘图标"
        
        # 询问是否立即运行
        read -p "是否现在运行应用程序？(y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            echo "🚀 启动应用程序..."
            open ../dist/Switch.app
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
