# 爱回收多开（iPhone / iPad）

一个原生 SwiftUI 浏览器工具：为每个爱回收账号创建一个**相互隔离的账号空间**。每个空间有独立的 Cookie、缓存、localStorage、IndexedDB 等网页数据，可以同时保留多个账号的登录状态，不必反复退出再登录。

内置地址栏、账号切换、二维码扫描（实时相机、相册二维码图片），并针对 iPad 支持真正的同时多窗口。

![界面设计预览](docs/preview.png)

> 上图为设计预览，不是真机截图。本项目是独立浏览器工具，**并非爱回收官方应用**。请只管理你本人有权使用的账号，并遵守爱回收的平台规则。

## 功能

- **多个账号空间**：空间数量不限，可分别命名、配色、设置启动页面。
- **真正隔离的登录数据**：每个空间使用独立的持久化 `WKWebsiteDataStore`。不同空间之间的 Cookie、缓存和本地存储互不共用。
- **重启后仍保持登录**：空间使用稳定的 UUID，与 WebKit 持久化数据存储一一对应；关闭 App 再打开，登录状态仍在。
- **内置浏览器**：地址栏、前进后退、刷新、返回首页、加载进度与失败重试、JavaScript 弹窗支持、`target="_blank"` 链接兼容。
- **扫一扫**：浏览器底部中间的橙色扫码按钮。支持相机识别和从相册选择二维码图片。
  - 识别到 `http` / `https` 链接后，可选择“在当前账号窗口打开”或复制链接。
  - 识别到普通文本时只展示并允许复制，不会自动跳转。
- **iPad 多窗口**：在 iPad 上点选账号会在新窗口中打开；可用分屏、台前调度同时并排使用多个账号空间。
- **iPhone 账号切换**：点选账号进入全屏浏览器，点左上角“账号”返回空间列表，再打开另一个账号。
- **数据管理**：可只清除某个空间的网页数据（保留空间），或删除整个账号空间并清除其本地数据。

## 系统要求

- iPhone 或 iPad，**iOS / iPadOS 17.0 或更新版本**（持久化多账号数据存储从 iOS 17 开始提供）。
- 构建需要一台 Mac，安装 **Xcode 15 或更新版本**。
- 真机安装需要一个 Apple ID；免费个人团队（Personal Team）即可，签名有效期以 Apple 当前政策为准（通常为 7 天，到期后在 Xcode 重新运行一次即可续期）。
- 没有第三方依赖，不需要 CocoaPods、Swift Package 或 Node.js。

## 在 Mac 上安装（推荐）

1. 解压项目，双击打开 [`AihuishouMulti.xcodeproj`](AihuishouMulti.xcodeproj)。
2. 在 Xcode 左侧选择项目 `AihuishouMulti`，进入 **Signing & Capabilities**：
   - 勾选 **Automatically manage signing**。
   - **Team** 选择你的个人团队（Personal Team）或已加入的开发团队；还没有账号时先在 Xcode → Settings → Accounts 登录 Apple ID。
   - 将 **Bundle Identifier** 改成你自己的唯一标识，例如 `com.yourname.aihuishoumulti`。默认的 `com.example.aihuishoumulti` 只是占位符。
3. 用数据线连接 iPhone / iPad，并在 Xcode 顶部选择这台设备。首次真机运行可能需要在设备上：
   - 打开 **设置 → 隐私与安全性 → 开发者模式**，重启设备；
   - 若提示“未受信任的开发者”，到 **设置 → 通用 → VPN 与设备管理** 中信任你的开发者证书。
4. 按 `⌘R` 运行。首次点“扫一扫”时允许访问相机。

免费个人签名通常 7 天后失效，届时用 Xcode 对同一台设备再运行一次即可；账号空间的网页数据一般会保留。也可以只选择 iPhone / iPad 模拟器运行以查看界面，但模拟器没有真实相机，扫码会显示“未检测到可用相机”，可从相册选择二维码图片。

## 没有 Mac？用 GitHub Actions 云构建

工作流已经写好，见 [`.github/workflows/build-ios.yml`](.github/workflows/build-ios.yml)。将整个项目推送到你自己的 GitHub 仓库（私有仓库也可以）后：

1. 打开仓库的 **Actions** 页面，选择 **Build iOS app**。
2. 点击 **Run workflow**。
3. 等待任务结束，在任务页面下载构建产物 `AihuishouMulti-unsigned-ipa`，解压后得到 `AihuishouMulti-unsigned.ipa`。

工作流会在 `macos-15` 上先编译模拟器版本做编译验证，再构建未签名的真机 IPA。

**重要：未签名 IPA 不能直接安装。** 必须使用你自己的 Apple ID 通过 Xcode 或支持重签名的 sideload 工具重新签名后，才能装到设备上。GitHub 仅负责编译，不会取得你的 Apple ID 或签名证书。

也可以在 Mac 上手动生成同样的未签名 IPA：

```bash
bash scripts/build-unsigned-ipa.sh
# 产物：dist/AihuishouMulti-unsigned.ipa
```

## 使用说明

### 新建账号空间

首页点 **新建空间**（空列表时点“新建第一个账号空间”）：

- **账号名称**：最多 20 个字，不能重复；
- **启动页面**：默认是 `https://www.aihuishou.com/`，也可以填写自己收藏的爱回收页面或其他 `http(s)` 网址；
- **空间颜色**：只用于在列表中区分不同账号。

创建完成后会自动打开这个新空间。也可以之后再从首页点开。

### 独立的登录状态

- **iPhone**：点账号卡片后进入全屏浏览器。点左上角“账号”返回首页；此时登录状态保留，可直接打开另一个账号。
- **iPad**：点账号卡片会在一个独立的新窗口中打开。点左上角“关闭”或窗口关闭按钮即可关闭该窗口，首页仍然保留；再次点同一个账号会继续使用原来的登录状态。
- 每个账号窗口顶部都有一个带颜色圆点的账号名称标签，一眼能看出当前使用的是哪个空间。
- 编辑名称、颜色或启动页**不会**清除登录状态；回到首页也不会退出登录。

### 扫一扫（二维码）

1. 进入要使用的账号空间，点浏览器**底部正中间的橙色扫码按钮**。
2. 首次使用请允许相机权限；把二维码放入取景框即可自动识别。
3. 识别后：
   - 如果是 `http://` 或 `https://` 链接，点 **在当前账号窗口打开**，链接就会加载到当前账号空间；也可以复制链接或继续扫描；
   - 如果是微信/支付宝/自定义 App 的链接（不是 `http(s)`），会当作普通文本处理，不会在浏览器里执行；
   - 如果是普通文本，会展示内容并允许复制，不会自动打开。
4. 没有可用相机、相机权限被拒绝，或想识别截图里的二维码，可以点 **从相册选择二维码**（使用系统照片选择器，不需要授予整个相册权限）。
5. 如果拒绝了相机权限：到 **设置 → App → 爱回收多开 → 相机** 开启，或使用相册方式。

> “扫一扫”只负责识别二维码内容，不会自动登录账号，也不会替你扫官方 App 的登录确认码。若二维码本身是一个登录链接，打开后仍按网页提示完成登录。

### 地址栏与浏览器

- 点顶部地址栏输入网址，例如 `www.aihuishou.com` 或完整链接；没有写协议时会自动补 `https://`，仅接受 `http` / `https`。
- 地址栏右侧按钮可刷新或停止加载；底部有后退、前进、首页、在 Safari 中打开。
- 网页里的 `tel:`、`mailto:`、`weixin://`、支付类链接等非网页协议会交给系统或对应 App 处理。**这些外部 App 不受本应用隔离**。
- 点顶部账号标签可编辑当前空间；点右上角“…”可清除当前空间的网页数据或删除空间。
- “在 Safari 中打开”使用 Safari 自己的 Cookie，登录状态不会和当前空间共享。

### 清除与删除

- **清除此空间的网页数据**：清除当前空间的 Cookie、缓存、本地存储等，但保留空间和名称；只影响当前空间。
- **删除账号空间**：从列表移除空间，并清除它的本地网页数据；无法恢复，不影响其他空间。
- 卸载 App 也会删除保存在设备上的空间及网页数据。

## 隔离原理与边界

核心实现非常直接：

```swift
let profileID = UUID() // AccountProfile.id
let configuration = WKWebViewConfiguration()
configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: profileID)
let webView = WKWebView(frame: .zero, configuration: configuration)
```

- `AccountProfile.id` 在创建空间时生成，保存在 `UserDefaults`，之后不再改变。
- 每个空间对应的 `WKWebView` 使用自己的持久化数据存储。WebKit 将 Cookie、缓存、localStorage、IndexedDB 等按存储隔离，因此多个空间可以同时保持不同账号的登录状态。
- App 不读取、上传、代填或同步任何账号密码、Cookie 或网页内容；数据只保存在设备本机。
- iPhone 系统不允许多个 App 窗口同时显示，因此 iPhone 上是“多个独立账号空间 + 快速切换”；iPadOS 支持多窗口，所以 iPad 可以真正同时并排打开多个空间。
- 隔离的是浏览器数据，**不是设备指纹或网络环境**。所有空间仍共享同一台设备、同一公网 IP。本工具不修改 User-Agent、不注入脚本、不绕过验证码、风控或实名认证，也不保证网站一定允许多账号同时登录。

## 常见问题

**页面打不开或一直白屏？**

先切换网络、点地址栏右侧刷新；再点“首页”回到爱回收首页。可点“在 Safari 中打开”判断是网络问题还是网页兼容问题。

**扫码按钮在哪？**

进入任意账号空间后，浏览器底部工具栏正中间的大号橙色方块 QR 图标就是“扫一扫”。

**相机权限被拒绝后还能扫码吗？**

可以，在扫码页点“从相册选择二维码”；或到系统设置开启相机权限后重新打开扫码页。

**为什么没有相机的模拟器上打不开相机？**

模拟器没有真实相机。页面会显示“未检测到可用相机”，请改用相册二维码或直接在地址栏输入网址。

**关闭 App 后会退出登录吗？**

不会主动退出。每个空间的 Cookie 等数据保存在该空间的 WebKit 持久化存储中。请不要手动“清除此空间的网页数据”或删除空间。卸载 App 会丢失数据。

**两个空间里显示的是同一个账号？**

请确认不是复制了同一个空间，或是在网页里跳转到了外部 App/Safari。每个账号请使用不同的空间入口（列表里应该是不同名字和颜色的空间卡片）。同一个空间只保留一个账号的登录状态。

**Xcode 报 Bundle Identifier 或签名错误？**

先在 Signing & Capabilities 中选择自己的 Team，并把 Bundle Identifier 改成唯一值（例如加上自己的名字/域名）。免费个人团队签名不需要付费开发者账号。

**这里是否已经有可直接安装的 IPA 或 App Store 版本？**

没有。当前交付的是完整 Xcode 工程源码：iOS 应用必须在 Mac 上用 Xcode 编译和签名，上架 App Store 还需要付费开发者账号、App 审核和隐私合规配置。请按上面的步骤自行构建。详见下一节“验证状态”。

## 验证状态

本项目在 Windows 环境中制作，不能运行 Xcode 或 iOS SDK，因此**尚未在 Xcode 中实际编译，也没有在真机 / 模拟器上运行验证，未生成已签名 IPA**。

已经完成的静态检查：

- 用 OpenStep / pbxproj 解析器成功解析生成的 Xcode 工程，目标、构建阶段与配置文件数量正确；
- Swift 语法树解析通过（14 个源码文件，无语法错误）；
- Info.plist、隐私清单、资源目录与 App Icon 格式校验通过；
- 工程接线校验：14 个 Swift 文件全部进入 Sources，资源进入 Resources，Info.plist 未错误复制，scheme 指向正确目标；
- 检查脚本：[`tools/validate_project.py`](tools/validate_project.py)。

首次在 Mac 上编译时，若 Xcode 版本或 SDK 有小差异导致报错，请把 Xcode 的完整报错信息发给我，我可以继续修正。也欢迎在提交到 GitHub 前先运行：

```bash
python3 tools/validate_project.py
```

在 Mac 上首次打开后，可逐项对照 [`docs/TEST_CHECKLIST.md`](docs/TEST_CHECKLIST.md) 做编译、账号隔离、iPad 多窗口和扫码验收。

## 项目结构

```text
aihuishou-multi/
├── AihuishouMulti.xcodeproj/        # 可直接打开的 Xcode 工程
├── AihuishouMulti/
│   ├── App/AihuishouMultiApp.swift   # App 入口、账号窗口 WindowGroup
│   ├── Models/
│   │   ├── AccountProfile.swift      # 账号空间模型与配色
│   │   └── ProfileStore.swift        # 元数据持久化、删除时清理数据
│   ├── Browser/
│   │   ├── BrowserController.swift   # WKWebView、每空间数据存储、导航弹窗
│   │   └── BrowserView.swift         # 地址栏、工具栏、错误页与菜单
│   ├── Profiles/
│   │   ├── ProfileListView.swift     # 首页、多窗口入口
│   │   ├── AccountCardView.swift     # 账号卡片与新建入口
│   │   └── ProfileEditorView.swift   # 新建 / 编辑账号空间
│   ├── Scanner/
│   │   ├── QRScannerScreen.swift     # 扫码界面、权限提示、结果页
│   │   ├── QRScannerViewController.swift # AVFoundation 相机识别
│   │   ├── QRCodePayload.swift       # 二维码内容分类
│   │   └── QRCodeImageDecoder.swift  # 相册图片二维码识别
│   ├── Utilities/
│   │   ├── AppTheme.swift            # 颜色、背景、通用组件
│   │   └── URLInputParser.swift      # 仅允许 http(s) 的网址解析
│   └── Resources/
│       ├── Assets.xcassets/          # App Icon、品牌图形、强调色
│       ├── Info.plist                # 相机权限、多窗口场景、方向等
│       └── PrivacyInfo.xcprivacy     # App 隐私清单
├── scripts/build-unsigned-ipa.sh    # 无签名 IPA 构建脚本
├── tools/                            # 工程/图标生成与静态校验脚本
├── .github/workflows/build-ios.yml  # macOS 云编译
└── docs/preview.png                 # 设计预览
```

### 重新生成工程文件

`.xcodeproj` 内的文件列表是生成好的，可直接用 Xcode 打开。只有新增或删除 Swift 文件时，才需要重新生成：

```bash
python3 tools/generate_xcodeproj.py
```

图标由脚本使用 Pillow、NumPy 绘制，可重新生成：

```bash
python3 tools/generate_brand_assets.py
```

## 许可与声明

本项目仅为个人学习与自用提供技术实现，与爱回收及其关联公司无任何隶属或合作关系；“爱回收”等名称与商标归其权利人所有。请勿将本工具用于违反平台规则、骚扰、欺诈或其他违法用途。
