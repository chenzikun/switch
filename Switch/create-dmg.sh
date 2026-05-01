#!/bin/bash

# DMG打包脚本
# 将Switch.app打包成DMG安装文件

echo "📦 开始创建DMG安装包..."

# 检查.app文件是否存在
if [ ! -d "../dist/Switch.app" ]; then
    echo "❌ 错误: 未找到 dist/Switch.app（请先构建应用）"
    echo "请先运行 ./build-app.sh 构建应用程序"
    exit 1
fi

# 设置变量
APP_NAME="Switch"
DMG_NAME="快捷键管理器-v1.0"
mkdir -p "../dist"
TEMP_DIR="../dist/dmg_temp"
DMG_FILE="../dist/${DMG_NAME}.dmg"

# 清理之前的临时文件
rm -rf "$TEMP_DIR"
rm -f "$DMG_FILE"

# 创建临时目录
mkdir -p "$TEMP_DIR"

echo "📁 准备DMG内容..."

# 复制应用程序到临时目录
cp -r "../dist/Switch.app" "$TEMP_DIR/"

# 创建Applications快捷方式
ln -sf /Applications "$TEMP_DIR/Applications"

# 创建自定义背景图片（如果需要）
mkdir -p "$TEMP_DIR/.background"

# 创建README文件
cat > "$TEMP_DIR/使用说明.txt" << 'EOF'
快捷键管理器 v1.0

安装说明:
1. 将 Switch.app 拖拽到 Applications 文件夹
2. 首次运行时，系统会要求授予辅助功能权限
3. 在 系统偏好设置 > 安全性与隐私 > 辅助功能 中授权
4. 重新启动应用程序，菜单栏会出现键盘图标

功能特性:
• 菜单栏常驻应用
• 弹出式设置界面
• 应用程序快捷键管理
• 键盘按键可视化配置
• 支持登录启动

技术支持:
如遇问题，请查看项目文档或提交issue。

© 2024 快捷键管理器
EOF

echo "🔨 创建DMG文件..."

# 创建DMG
hdiutil create -volname "$DMG_NAME" \
    -srcfolder "$TEMP_DIR" \
    -ov -format UDZO \
    "$DMG_FILE"

if [ $? -eq 0 ]; then
    echo "✅ DMG创建成功！"
    echo "📦 文件位置: $(cd .. && pwd)/dist/$DMG_NAME.dmg"
    echo "📊 文件大小: $(du -h "$DMG_FILE" | cut -f1)"
    
    # 清理临时文件
    rm -rf "$TEMP_DIR"
    
    echo ""
    echo "🚀 验证DMG文件:"
    echo "  1. 双击打开: open '$DMG_FILE'"
    echo "  2. 查看内容并测试安装"
    echo "  3. 将应用拖拽到Applications文件夹"
    
    # 询问是否打开DMG
    read -p "是否现在打开DMG文件？(y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "📂 打开DMG文件..."
        open "$DMG_FILE"
    fi
else
    echo "❌ DMG创建失败"
    rm -rf "$TEMP_DIR"
    exit 1
fi
