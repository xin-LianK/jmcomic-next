# JMcomic Next iOS 端

这里是基于 Android `jmcomic-next` 项目二次开发的原生 iOS 端。

## 当前范围

- SwiftUI 原生 iOS 应用骨架。
- 面向触控阅读体验重新设计的霓虹控制台风格 UI。
- 复用 Android 端核心 API 行为：
  - token headers；
  - AES 加密 `data` 响应解密；
  - 首页推荐；
  - 搜索；
  - 漫画详情；
  - 从 `chapter_view_template` 提取阅读页图片 URL。

WorkManager 下载、Room 缓存、PDF 导出等 Android 专属能力暂未在第一版 iOS 端中移植。

## 生成 Xcode 工程

在 macOS 上安装 XcodeGen：

```bash
brew install xcodegen
```

生成并打开工程：

```bash
cd ios
xcodegen generate
open JMComicNext.xcodeproj
```

iOS 端启用了 App Transport Security 例外，因为 Android 端也允许明文流量，并且用户可以在设置中切换 API 域名。
