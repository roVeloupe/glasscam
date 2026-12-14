# GlassCam

iOS 26 / Liquid Glass 的 360 智能摄像机客户端（个人实验项目）。

官方 App 广告与信息流太多，这个项目只保留三件事：**看设备、看实时、看云录像**。

## 现在能做什么

| 模块 | 状态 | 说明 |
|---|---|---|
| 登录 | ✅ | 内嵌官方网页完成 360 账号登录，抓取 `jia_web_sid` 会话，不接触密码 |
| 设备 | ✅ | 原生列表，解析 `myList` 的 `window.__ipcs_data` |
| 实时画面 | ⚠️ | 网页端 `/app/playV2` 返回 HTTP-FLV + playKey(AES)，原生解码接入中 |
| 云录像列表 | ✅（原生） | `q2.jia.360.cn/cloud/getEventList`，原生列表 + 日期筛选 |
| 云录像播放 | ⚠️ | `eventHls` 直接交给 AVPlayer；若为加密 HLS，需要后续移植 JPlayer 解密 |
| 广告/推送 | — | 不含 |

## 网页端接口（已还原）

| 用途 | 接口 |
|---|---|
| 网页登录 | `GET /web/login?from=mpc_ipcam_web&taskid=<ms>` |
| 设备页 | `GET https://my.jia.360.cn/web/myList`（HTML 内 `window.__ipcs_data`） |
| 开直播 | `GET /app/playV2?taskid=&from=mpc_ipcam_web&sn=&mode=0` → `relayStream`/`playKey` |
| 直播流 | `https://flv-live.jia.360.cn/live_jia_personal/<relayStream>.flv` |
| 云录像列表 | `POST https://q2.jia.360.cn/cloud/getEventList` |
| 云录像索引 | `POST https://q5.jia.360.cn/event/getIndex` |

## 技术栈

- SwiftUI，部署目标 iOS 26.0，全程 Liquid Glass（`glassEffect`、`GlassEffectContainer`、`.buttonStyle(.glassProminent)`）
- `WKWebView` 负责官方登录与实时画面，Cookie 注入 `HTTPCookieStorage` 供原生请求复用
- 云录像走 `URLSession` + Cookie，无签名依赖（`from=mpc_ipcam_and` + `parad` 明文 JSON）
- Keychain 未使用：会话保存在 WKWebView 的持久化 Cookie Store，退出登录时整体清除

## 构建

GitHub Actions 自动构建（`macos-26` + Xcode 26）：

```
Actions → Build → GlassCam-unsigned-ipa
```

本地构建需要 macOS + Xcode 26：

```bash
brew install xcodegen
xcodegen generate
open GlassCam.xcodeproj
```

## 安装

构建产物是**未签名 IPA**，需要自签后安装：

- Sideloadly / AltStore / TrollStore（视系统版本）
- 或用自己的开发者证书重签：`codesign -f -s "Apple Development: ..." Payload/GlassCam.app`

## 为什么实时画面不是原生

360 摄像机的实时流走 GodSees / TUTK P2P（`libIOTCAPIs`、`libRDTAPIs`、`libp2p`），握手依赖设备列表下发的 `ukey` / `playKey` 与 `/sdk` 返回的加密 `ccdata`。这套内核只有 Android `.so`，iOS 端要么重写整套 P2P 协议，要么复用官方 H5 播放器。当前选择后者，先保证可用。

## 路线图

1. 云录像加密 HLS 解密（移植 JPlayer 的 AES 逻辑）
2. 原生设备列表（需要还原 `botslab` 的 `sign`，当前未完成）
3. 事件告警与缩略图时间轴
4. 多账号切换

## 说明

仅用于个人账号与自有设备。接口来自公开客户端流量分析，可能随服务端调整失效。