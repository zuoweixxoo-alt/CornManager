# 玉米管家 CornManager

鲜食玉米批发自用 App（iOS 17+，SwiftUI + SwiftData）。自己签名、装在自己手机上用，不用上架应用商店，数据只存在本机。

## 功能一览

- **首页仪表盘**：今日销售额、今日销量（斤）、应收账款、库存总量、今日到车数、今日净收入；近 7 天销售柱状图；快捷入口（开单 / 进货 / 收款）；最近订单。
- **销售开单**：选客户、选商品、斤数、单价（默认带出可改）、自动算金额；付款方式现结 / 赊账 / 部分付款；保存后自动扣库存，赊账部分计入客户欠款。订单可按全部 / 未结清 / 已结清筛选。
- **客户管理**：批发档口客户（名称、联系人、电话、档口号、备注），每人欠款余额一目了然；客户详情看订单与还款往来。
- **收款 / 还款**：登记还款后按订单日期从早到晚自动冲抵欠款，多还的部分记为预存。
- **商品管理**：玉米规格（名称、默认售价 元/斤、库存斤数），增删改。
- **进货**：商品、斤数、进价、供应商、日期，保存后自动加库存。
- **车辆到货**：登记每车到货（日期、车牌、司机、来源地/供应商、装载商品与斤数、运费）；统计今日到车数、今日到货斤数、本月运费；常用车辆（车牌+司机）保存后下次快速选择；到货详情可「一键生成进货入库」。
- **收支账本**：收入（销售收款 / 其他收入）与支出（进货款、运费、人工、摊位费、水电、包装、其他）流水；今日 / 本月收入、支出、净额汇总；本月支出分类图；可按月翻看流水。
  - 自动记账：开单现结与部分付款的已付部分、客户还款 → 自动记收入；进货付款（可勾选是否已付）、车辆运费 → 自动记支出。赊账部分不计收入，还款时才记，不会和欠款重复计算。手动登记只用于人工、摊位费等其他收支。
- **损耗登记**：商品、斤数、原因，自动扣库存。
- **报表**：本月销售额、销量、进货额、毛利估算（按全部进货平均进价估算，仅供参考）、本月收支汇总、本月车辆与损耗、欠款客户排行。
- **设置**：公司名称（显示在首页）、清空示例数据、版本信息。
- 首次启动带示例数据（商品、客户、订单、车辆、收支）方便看效果，在「更多 → 设置」里可一键清空。

## 如何装到自己手机上

### 方法一：Xcode 直接安装（推荐，需要一台 Mac）

1. 在 Mac 上安装 Xcode（App Store 免费下载）。
2. 解压本工程，双击打开 `CornManager.xcodeproj`。
3. 左侧选中工程 → `CornManager` Target → **Signing & Capabilities**：
   - 勾选 **Automatically manage signing**；
   - **Team** 选择你自己的 Apple ID（没有的话点 Add Account 登录你的 Apple ID 即可，免费账号也能用）；
   - 如果提示 Bundle Identifier 已被占用，把 `com.weizuo.cornmanager` 改成你自己的，如 `com.你的名字.cornmanager`。
4. 用数据线连接 iPhone，在 Xcode 顶部设备列表里选中你的手机。
5. 点左上角 ▶ 运行，App 就会装到手机上。
6. 首次打开若提示「未受信任的开发者」，到手机 **设置 → 通用 → VPN 与设备管理** 里信任你的开发者账号。

**签名有效期**：
- 免费 Apple ID 签名：App **7 天**后过期打不开，需要连电脑用 Xcode 重新运行一次（数据不会丢）。同一免费账号同时最多装 3 个自签 App。
- 付费 Apple Developer 账号（99 美元/年）：签名有效期 **1 年**，到期前重新装一次即可。

### 方法二：AltStore 自签（不需要每次连 Xcode）

1. 在电脑上安装 AltServer，在 iPhone 上安装 AltStore（官网 altstore.io 有教程）。
2. 需要一个 `.ipa` 文件：用 Xcode 打开工程，菜单 **Product → Archive**，导出时选择 Development 方式即可得到 ipa；或在 Xcode 里先装到手机验证无误后，再用 AltStore 续签管理。
3. 把 ipa 通过 AltStore 安装到手机，AltStore 会在同一 Wi-Fi 下自动续签，避免 7 天过期。

> 注意：无论哪种方式，签名都用你自己的 Apple 账号完成，工程里 `DEVELOPMENT_TEAM` 已留空，在 Xcode 里选你自己的 Team 即可。

## 工程结构

```
CornManager/
├── CornManager.xcodeproj        # Xcode 工程
├── README.md
└── CornManager/
    ├── CornManagerApp.swift     # App 入口 + Tab 框架
    ├── Models/
    │   ├── Models.swift         # SwiftData 数据模型
    │   └── SeedData.swift       # 示例数据预置与清空
    ├── Theme/
    │   └── Theme.swift          # 玉米主题配色 + 格式化工具
    ├── Views/
    │   ├── DashboardView.swift  # 首页仪表盘
    │   ├── OrdersView.swift     # 订单列表/详情/开单
    │   ├── CustomersView.swift  # 客户/还款
    │   ├── ProductsView.swift   # 商品管理
    │   ├── PurchasesView.swift  # 进货/损耗
    │   ├── VehiclesView.swift   # 车辆到货/常用车辆
    │   ├── LedgerView.swift     # 收支账本
    │   ├── ReportsView.swift    # 报表
    │   ├── MoreView.swift       # 更多/设置
    │   └── Components.swift     # 通用卡片组件
    └── Assets.xcassets          # App 图标与主题色
```

技术：SwiftUI + SwiftData（iOS 17+），Swift Charts 图表，数据全部存本机。

## 后期可扩展方向

- 员工多人使用：接 iCloud 同步（SwiftData + CloudKit）或自建后端，员工各自手机共享数据。
- 客户专属价、价格历史、按客户统计销量。
- 送货单 / 对账单生成图片或 PDF，微信发给客户对账。
- 库存低量预警、损耗率分析、按供应商统计进货。
- 数据导出 Excel、备份与恢复。
- 扫码开单、打印小票。

## 备注

- 本工程在非 Mac 环境编写，未经 Xcode 实际编译验证；如打开后有报错，把报错截图发给开发者即可快速修复。
- 删除商品/客户不会删除历史订单（订单保留名称快照）。
- 卸载 App 会删除本机数据，重要账目请定期截图或后续加导出功能备份。

## 云端打包 IPA（没有 Mac 时用这个）

工程已配好 GitHub Actions 自动打包（`.github/workflows/build-ipa.yml`），云端 Mac 会编译出未签名 IPA，你再用自己的 Apple ID 自签安装。

### 第一步：把工程传到 GitHub
1. 打开 github.com，登录后点右上角 + → New repository，名字随便（如 `corn-manager`），选 Private，创建。
2. 把本文件夹里的全部文件上传到仓库根目录（网页上 Add file → Upload files，拖进去即可；注意 `.github` 文件夹也要传，网页拖拽有时会漏隐藏文件夹，漏了就用 Add file → Create new file，文件名填 `.github/workflows/build-ipa.yml`，把内容粘贴进去）。
   - 仓库根目录应直接能看到 `CornManager.xcodeproj`、`CornManager` 文件夹和 `.github` 文件夹。

### 第二步：触发打包并下载
1. 进入仓库的 Actions 页，选 “Build unsigned IPA”，点 Run workflow。
2. 等几分钟变绿，点进这次运行，在底部 Artifacts 下载 `CornManager-unsigned-ipa`，解压得到 `CornManager-unsigned.ipa`。
3. 如果变红失败，点进去看报错截图，发给 Muse 修。

### 第三步：自签安装到 iPhone
- 推荐 AltStore（altstore.io）：电脑装 AltServer，手机装 AltStore，用你的 Apple ID 登录后把 IPA 装进去。免费 Apple ID 签的 App 7 天过期，AltStore 在同一 Wi-Fi 下会自动续签。
- 也可以用 Sideloadly（sideloadly.io），电脑连手机，拖 IPA 进去输 Apple ID 即可，同样 7 天过期需重签。
- 付费开发者账号（99 美元/年）签名有效期 1 年。

注意：IPA 本身未签名，不能直接点开安装，必须经过上面任一自签工具。

<!-- 白天重试打包 2026-12-20 -->
