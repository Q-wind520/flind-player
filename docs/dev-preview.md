# Web 开发预览（dev-only）

> **状态**：开发工具，不是面向用户的 Web 版。架构决策 D11（Web 推迟到 v2）仍然有效：
> B 站 CDN 需要 `Referer`、`api.bilibili.com` 无 CORS，浏览器里跑不通真实在线播放。
> 本文档描述的是“把真实 Flutter UI 跑在浏览器里做布局/交互检查”的本地工具。

## 用途

- 在任意视口尺寸（360–1920）下检查自适应布局，不受桌面窗口和屏幕尺寸限制。
- 用 seeded 的示例曲库、歌单、下载与播放统计检查真实页面，而不是空态。
- 用 Flutter 自带 widget inspector 点选控件，复制“类型 + key + 创建链”，方便向开发者或 AI 描述位置。
- 该入口不被 `lib/main.dart` 引用；桌面、移动和未来的 Web 发布构建都不包含它。

## 启动

```bash
flutter pub get
flutter run -d web-server --web-port 8080 --web-hostname 127.0.0.1 \
  --no-web-resources-cdn -t lib/dev/preview/main.dart
```

首次编译需要 1–3 分钟；出现 `lib/dev/preview/main.dart is being served at ...` 后再打开页面。
`--no-web-resources-cdn` 让 CanvasKit 从本地 Flutter SDK 提供，避免 `fonts.gstatic.com`
或 `www.gstatic.com` 不可达时白屏。

打开：

- **视口壳（推荐）**：<http://127.0.0.1:8080/preview.html>
- 裸应用：<http://127.0.0.1:8080/>

浏览器：Firefox 或 Chromium 均可。没有安装 Chrome 也能用，`web-server` 不需要浏览器设备。

## 视口壳

`web/preview.html` + `web/preview/preview.css` + `web/preview/preview.js`：

- 预设 360×800、390×844、768×1024、1024×768、1280×800、1440×900、1920×1080。
- 自定义宽高，范围 240–3840 × 240–2160。
- **Fit** 开启时按舞台大小等比缩放（1920×1080 也能在 1440 屏上看全）；
  关闭时 100% 显示并滚动。
- `Reload app` 重载 iframe；`1`–`7` 快捷键切换预设。
- 最近一次尺寸/Fit 存在 `localStorage`，刷新视口壳后保留。

## Widget 定位

1. 点击应用左下角的 **DEV** 胶囊，展开 `Preview tools`。
2. 打开 `Inspect widgets`。
3. 用 Flutter inspector 的“选择控件”按钮点一个 widget。
4. 关闭选择模式（inspector 自带的退出按钮），回到 **DEV** 面板；此时会显示
   `WidgetType  key=...` 和创建链，点 **Copy** 复制。

选择模式开启时 inspector 会拦截所有点击（包括 DEV 面板本身），这是 Flutter 自带行为；
先退出选择模式再复制/重置。

Web 上不保证有源码文件/行号，面板会降级为类型名 + key + 创建链；类型名足够 `grep`。

## 数据与重置

- 数据库名：`flind_preview`，由 drift 的 WASM 版 SQLite 打开，存在浏览器 OPFS 或 IndexedDB。
- 首次启动种入 26 首示例曲目、收藏、3 个自建歌单、35 条播放会话、6 个下载任务、8 条缓存行；
  第二次启动会跳过种子，保留你上一次的操作。
- **DEV → Reset preview data**：关闭并删除 `flind_preview`，然后重新加载页面，回到种子数据。
- 换端口（例如从 8080 到 8081）是另一个 origin，也会得到一份全新的数据库。
- 缓存位置显示虚拟路径 `/preview/cache`；离线缓存行的删除/清理会删除数据库行，文件删除在浏览器里是
  no-op（不会报错）。
- 「全部」曲库通过预览专用的 `supportsUnifiedLibraryProvider` 打开；Me 里的本地文件夹管理仍然隐藏。

## 哪些是真实、哪些是假

| 部分 | 预览中的行为 |
| --- | --- |
| 页面、主题、语言、自适应断点 | 真实 |
| drift 曲库 / 收藏 / 歌单 / 排序 / 设置 / 播放统计 / 下载列表 / 离线缓存行 | 真实（同一个 `AppDatabase` schema v11） |
| 播放 | 无声模拟：进度、播放/暂停、seek、上一首/下一首、循环、随机都由定时器驱动 |
| 在线搜索 | 假 `MusicSource`：只在 fixture 曲目中搜索；`resolveStream` 明确不可用 |
| 歌词 | fixture LRC（仅第一首） |
| 登录 / 本地扫描 | 浏览器不支持；与真实 Web 行为一致 |
| 下载任务控制（入队/取消/清空） | 不模拟；下载页展示种子任务 |
| 离线缓存行删除 | 删除数据库行；文件删除在浏览器里是 no-op |
| 曲库顶部“B 站收藏夹 / 网易云曲库”卡片 | 保留入口，展示真实网络请求的空态/错误态 |

## 已知限制

- **CJK 字体**：Flutter Web 会按需从 `fonts.gstatic.com` 拉 Noto 字体。若网络不可达，
  部分中文会显示为方框（布局仍正常）。这是 Web 字体回退的限制，不是数据问题。
- **没有 OPFS**：dev server 默认不发 COOP/COEP，浏览器缺 `sharedArrayBuffers`，drift 会回退到
  `sharedIndexedDb` 或内存实现；都可用，只是持久化实现不同。
- **热重载**：`r`/`R` 走 Flutter 的 Web 热重载；若 iframe 没刷新，点视口壳的 `Reload app`。
- **无音频**：播放器不会出声；要真出声需要换回 `just_audio_web` 并准备同源音频资源。
- **下载任务按钮**：下载页的入队/取消/清空仍会走到真实的下载管理器，在浏览器里不会成功；
  离线缓存行的删除走预览 store，可以正常移除数据库行。
- **调试面板本身也会被 inspector 选中**：选择模式下先退出再操作面板。

## 资源版本

`web/sqlite3.wasm` 和 `web/drift_worker.js` 必须与 `pubspec.lock` 中的 drift 版本匹配。
当前是 **drift 2.35.0**：

```bash
curl -L -o web/sqlite3.wasm \
  https://github.com/simolus3/drift/releases/download/drift-2.35.0/sqlite3.wasm
curl -L -o web/drift_worker.js \
  https://github.com/simolus3/drift/releases/download/drift-2.35.0/drift_worker.js
```

升级 drift 时同步替换这两个文件；只换一个会出现 worker/schema 版本不匹配。

示例封面在 `web/preview/covers/01.jpg` … `06.jpg`，是 dev-only 的小尺寸渐变图；
换成真实封面时保持同源路径即可。
