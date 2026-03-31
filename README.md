# 墨文 (MoWen) - 安卓文档阅读与编辑 APP

一款支持 **Markdown、Word (.docx)、PPT (.pptx)** 文件阅读与编辑的安卓应用，界面简洁、设计精美、完全中文化。

---

## 功能特性

### Markdown 编辑器
- 实时预览（编辑 / 预览 / 分栏三种模式）
- 丰富的格式工具栏（标题、加粗、斜体、列表、代码块、表格等）
- 撤销 / 重做历史记录
- 字数统计
- 自动保存提示

### Word 文档查看器
- 解析 .docx 文件，还原标题层级与段落格式
- 支持加粗、斜体、下划线等文字样式
- 文档大纲导航
- 可调整字体大小

### PPT 演示文稿查看器
- 逐页展示幻灯片内容（含标题与正文）
- 左侧缩略图导航栏
- 演讲备注显示
- 翻页动画

### 通用
- 最近打开文件（按类型筛选）
- 文件搜索
- 支持直接从文件管理器打开关联文件
- Material Design 3 主题，自适应深色/浅色模式

---

## 开发环境要求

| 工具 | 版本要求 |
|------|----------|
| Flutter SDK | ≥ 3.16.0 |
| Dart | ≥ 3.2.0 |
| Android Studio | Hedgehog 或更新 |
| Android SDK | API 23 (Android 6.0) ~ API 34 |
| JDK | 17 |

---

## 快速开始

### 1. 安装 Flutter SDK

访问 [flutter.dev](https://flutter.dev/docs/get-started/install/windows) 按照官方步骤安装。

验证安装：
```bash
flutter doctor
```

### 2. 克隆/打开项目

将 `MoWen/` 文件夹放到任意位置，用 Android Studio 打开，或在终端执行：

```bash
cd MoWen
```

### 3. 安装依赖

```bash
flutter pub get
```

### 4. 连接设备

- 打开安卓手机的「开发者选项」→「USB 调试」
- 或启动 Android Studio 内置的模拟器

验证设备：
```bash
flutter devices
```

### 5. 运行（调试模式）

```bash
flutter run
```

### 6. 打包 APK

```bash
# 生成 release APK（需要签名证书，调试用 debug 即可）
flutter build apk --debug

# 生成体积更小的 split APK（按 ABI 分割）
flutter build apk --split-per-abi
```

生成的 APK 位于：
```
MoWen/build/app/outputs/flutter-apk/app-debug.apk
```

将该文件传到手机安装即可。

---

## 项目结构

```
MoWen/
├── pubspec.yaml                    # 依赖配置
├── lib/
│   ├── main.dart                   # 入口 + 底部导航
│   ├── theme/
│   │   └── app_theme.dart          # 设计系统（颜色、字体、组件主题）
│   ├── models/
│   │   └── file_item.dart          # 文件数据模型
│   ├── services/
│   │   ├── recent_files_service.dart   # 最近文件状态管理
│   │   └── file_parser_service.dart    # docx/pptx XML 解析
│   ├── screens/
│   │   ├── home_screen.dart            # 首页（最近文件 + 快速入口）
│   │   ├── markdown_editor_screen.dart # Markdown 编辑器
│   │   ├── word_viewer_screen.dart     # Word 查看器
│   │   └── ppt_viewer_screen.dart      # PPT 查看器
│   └── widgets/
│       └── file_card.dart              # 文件卡片 / 列表项 / 空状态
└── android/
    ├── app/
    │   ├── build.gradle
    │   └── src/main/
    │       ├── AndroidManifest.xml     # 权限 + 文件关联
    │       ├── kotlin/com/mowen/app/
    │       │   └── MainActivity.kt
    │       └── res/
    │           ├── values/styles.xml
    │           └── xml/file_paths.xml
    └── build.gradle
```

---

## 关键依赖说明

| 包名 | 用途 |
|------|------|
| `flutter_markdown` | Markdown 渲染引擎 |
| `file_picker` | 系统文件选择器 |
| `archive` | 解压 .docx/.pptx（ZIP 格式） |
| `xml` | 解析 Word/PPT 的 XML 内容 |
| `provider` | 状态管理 |
| `shared_preferences` | 持久化最近文件记录 |
| `google_fonts` | Noto Sans SC 中文字体 |
| `permission_handler` | 运行时存储权限申请 |

---

## 常见问题

**Q: 运行时报 `flutter pub get` 错误**
A: 检查网络连接，可配置 Flutter 中国镜像：
```bash
export PUB_HOSTED_URL=https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
flutter pub get
```

**Q: 安卓真机安装 APK 提示「未知来源」**
A: 手机设置 → 安全 → 允许安装未知来源应用。

**Q: Word 文档格式显示不完整**
A: 本应用采用 XML 解析方式，支持基础格式（标题、段落、粗体、斜体）。含复杂嵌入图片或自定义样式的文档可能部分显示。

---

## 后续可扩展功能

- PDF 阅读支持（使用 `syncfusion_flutter_pdfviewer`）
- 云同步（WebDAV / 坚果云）
- Markdown 导出为 HTML / PDF
- Word 文档编辑（需借助 `dart_docx` 等方案）
- 全文搜索

---

*墨文 v1.0.0 · 以文字为墨，以思想为笔*
