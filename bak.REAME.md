页面1：
    icon bar menu:
        - 关于， 进入about页面
        - 设置， 进入设置页面

    1. about页面：
        - 软件icon
        - 软件名称
        - 版本
        - 开发这说明
        - copywright
    
    2. 设置页面，有两个按钮对应， 点击进入两个子页面， 默认是页面是默认配置页面
        2.1 默认配置     
           1. 按钮：登录启动
           2. 按钮: 在icon bar显示
           3. 激活Dock软件快捷按钮: 排列位置等同于键盘的左下角，有shift, z, x;fn, control，option, command 但是 z,x, fn是置白的，不可用；
           交互：可以激活的高亮白显示，点击的按钮置灰，其他可点击的按钮置为默认的高白状态

            
        2.2 手动添加
           1. 列表： 有4个栏，分别对应的是软件icon，软件名称，软件快捷键，减按钮
           2. 增按钮
           交互：
           1. 激活列表的某一列可以设置快捷键，
           2. + 按钮，进入 Finder的 Application进入选择按钮，默认快捷键为空


## UI说明

Page 1: Main Interface
    Icon Bar Menu:
        - About [关于] → Navigates to About page [进入关于页面]
        - Settings [设置] → Navigates to Settings page [进入设置页面]

    1. About Page [关于页面]:
        - Application Icon [软件图标]
        - Application Name [软件名称]
        - Version Number [版本号]
        - Developer Information [开发者说明]
        - Copyright Notice [版权信息]
    
    2. Settings Page [设置页面] (Two sub-pages with Default Configuration as default view):
        2.1 Default Configuration [默认配置]
           1. Toggle: Launch at Login [登录启动]
           2. Toggle: Show in Menu Bar [在图标栏显示]
           3. Dock Quick Actions Panel [Dock软件快捷按钮]:
               - Layout: Position matches keyboard's bottom-left corner layout
               - Visible buttons: Shift, Z, X, Fn, Control, Option, Command
               - Disabled buttons: Z, X, Fn are grayed out (inactive)
               - Interaction Logic [交互逻辑]:
                   - Active buttons appear white/highlighted
                   - Clicked button grays out (becomes inactive)
                   - Other clickable buttons return to default white/highlighted state

        2.2 Manual Configuration [手动添加]
           1. Application List [应用程序列表] (4 columns):
               - Column 1: App Icon [软件图标]
               - Column 2: App Name [软件名称]
               - Column 3: Shortcut [快捷键]
               - Column 4: Remove Button [-] [删除按钮]
           2. Add Button [+] [添加按钮]
           Interaction Logic [交互逻辑]:
               1. Click any row to set/change shortcut [点击任一行设置快捷键]
               2. Click [+] opens Finder at /Applications for app selection [点击+按钮打开Finder的应用程序目录]
               3. New entries have no shortcut by default [新条目默认无快捷键]