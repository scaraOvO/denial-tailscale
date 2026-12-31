# DenTail

适用于 Denial Mobile、平板和 Linux 桌面的非官方 Tailscale 图形客户端。界面使用中文和 Qt Quick，连接由本机官方 `tailscaled` 服务管理。与 Tailscale Inc. 和 Denial 官方无隶属关系。

<p>
<img src="docs/login.png" width="30%" alt="窄屏登录页">
<img src="docs/phone.png" width="30%" alt="手机连接页">
<img src="docs/narrow.png" width="30%" alt="设备搜索页">
</p>

![桌面双栏设备视图](docs/desktop.png)

以上截图由离线布局测试生成，设备和账号均为示例。另见 [平板设置](docs/tablet.png) 和 [横屏传输](docs/landscape.png)。

## 安装

在 Debian 13 上按 [Tailscale 官方说明](https://pkgs.tailscale.com/stable/#debian-trixie) 添加签名软件源并安装 Tailscale。从 [Releases](https://github.com/scaraOvO/denial-tailscale/releases/latest) 下载 deb 和校验文件，在下载目录执行

```sh
sha256sum -c SHA256SUMS
sudo apt install ./dentail_1.1.0-1_all.deb
sudo systemctl enable --now tailscaled
dentail
```

使用普通账号运行 DenTail。需要桌面浏览器、可用的 Polkit 认证代理以及 TUN 支持。首次点击登录后，在 Tailscale 网页完成授权。登录地址仅供本人使用，不要分享。退出界面不会关闭 VPN。软件包不捆绑 Tailscale 本体。

## 功能

- 网络状态、本机地址、连接和断开、浏览器登录、切换已有账号、添加账号与退出。
- 搜索设备、只看在线设备、复制 IP 和 MagicDNS 名称、Tailscale Ping 和网络诊断。
- 选择出口节点，控制本地网络访问、DNS、传入连接和子网路由。
- 用 Taildrop 向同一账号的在线设备发送单个文件。手动接收到 `~/Downloads/Taildrop`，同名自动改名。实际可用性取决于设备和网络策略。
- 不透明背景，跟随 Denial 浅色或深色模式，固定青绿色。窄屏底栏、宽屏侧栏和宽度达到 980 逻辑像素的设备双栏。

## Denial Mobile 控制中心（可选）

在 Denial 0.7.14 上使用同版本的 denial-plugin-manager。在桌面用户的终端中运行 `denial-plugins status`。仅首次使用且没有插件选择时先运行 `denial-plugins defaults`，以保留默认桌面组件。

```sh
denial-plugins prepare
mkdir -p ~/.local/share/dentail
cp -R /usr/share/dentail/plugin ~/.local/share/dentail/
denial-plugins add "$HOME/.local/share/dentail/plugin"
denial-plugins apply
```

插件每约 5 秒读取一次本机连接状态。连接时状态栏显示钥匙，断开后隐藏。下拉控制中心，点击钥匙即可切换连接，系统可能要求授权。未登录时会打开 DenTail。关闭应用后插件仍能工作。

卸载应用前先运行 `denial-plugins remove dentail_controls` 和 `denial-plugins apply`。

## 权限和限制

- 使用本机 CLI，不记录密码、认证密钥或登录链接。仅显示本机有权读取的状态。权限不足时，控制操作可通过系统 pkexec 请求确认；文件读写与网络检测不会使用管理员权限。
- 如文件传输被拒绝，请检查 [Taildrop 条件](https://tailscale.com/docs/features/taildrop) 和本地用户权限。客户端不会自动授予 operator 权限。
- 功能依赖 [官方 CLI](https://tailscale.com/docs/reference/tailscale-cli) 的 JSON 输出。偏好读取使用 debug prefs，接口可能变更。默认软件渲染，可通过 QT_QUICK_BACKEND 覆盖。
- 在 Debian 13 ARM64、Denial Mobile、Qt 6.8 和 Tailscale 1.106.6 上测试启动及未登录状态。窗口尺寸测试使用离屏渲染。已通过真实设备验证 DERP 中继 Ping。尚未验证切换账号、路由与文件收发。仅面向 Linux，不提供 Android 或 iOS 安装包。

## 构建和测试

在 Debian 13 上安装 build.sh 的 Depends 所列运行依赖，以及 python3-pyside6.qtsvg、python3-pyside6.qttest 和 dpkg。使用仓库根目录执行

```sh
./build.sh
python3 -m unittest discover -s tests
python3 tests/layout.py
python3 tests/login.py
python3 main.py
```

卸载界面可使用 `sudo apt remove dentail`。这不会清除 Tailscale 登录状态。如希望退出网络，请先从应用中退出账号。

图标来自 [Lucide](https://lucide.dev/)，见 [图标许可](icons/LICENSE)。
