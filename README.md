# BalanceBook · 余额记账

一个极简的 iOS 记账 App：**按日期记录各银行/资金账户的余额，自动汇总总金额**。

## 功能

- 🗓️ 日期切换（左右箭头 / 日历选择），每天一份余额快照
- 🏦 多账户管理：账户增删、改名、自定义颜色，录入各账户余额
- 💰 自动汇总：录入页与总览页实时合计（`分` 存储，无浮点误差）
- 📜 历史记录：按日期倒序回看，点选跳转，可删除
- 📦 纯本地存储：JSON 落盘（Documents 目录），无网络、无隐私上传

## 目录结构

```
BalanceBook/
├── BalanceBook/                # 源码
│   ├── BalanceBookApp.swift    # 入口
│   ├── Models/                 # Account / BalanceEntry / Money / Store
│   └── Views/                  # HomeView / EntrySheet / AccountsManagerView / HistoryView
├── BalanceBook.xcodeproj/      # Xcode 工程（手写 project.pbxproj）
├── build_github.sh             # 本地/CI 构建脚本
├── exportOptions.plist         # 导出配置
└── .github/workflows/build.yml # GitHub Actions（产出 .ipa）
```

## 在 Mac 上本地运行

1. `open BalanceBook.xcodeproj`
2. 选择模拟器或真机，直接 Run。
3. 真机免费调试需在 Signing & Capabilities 里勾选你的 Apple ID（Team），Bundle ID 已设为 `com.liehuu.balancebook`，如冲突请自行改。

## 打 IPA（供侧载）

CI 已配置好（`.github/workflows/build.yml`），push 到 GitHub 后自动产出**未签名** `BalanceBook.ipa`（`CODE_SIGNING_ALLOWED=NO`）：

- **LiveContainer 场景**：未签名 .ipa 可直接传到 iPhone 的 LiveContainer 里运行。
- **SideStore / AltStore 侧载**：需用 `zsign` 重签。参考：

```bash
zsign -k 你的.p12 -m 描述文件.mobileprovision -p 密码 \
      -b com.liehuu.balancebook -o BalanceBook_signed.ipa BalanceBook.ipa
```

## 金额处理说明

金额统一以 `Int64`（单位：分）存储与计算，展示时才做 `分→元` 的格式化，规避浮点精度问题；支持千分位与 `¥` 符号显示。

## 待办 / 可扩展

- [x] 密码锁 / Face ID
- [ ] 导入导出 CSV
- [ ] 账户余额趋势图
- [ ] iCloud 同步
