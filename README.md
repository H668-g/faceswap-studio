# FaceSwap Studio（开源 AI 换脸安卓 App）

[![Build and Release Android APK](https://github.com/H668-g/faceswap-studio/actions/workflows/build-apk.yml/badge.svg)](../../actions/workflows/build-apk.yml)
![Platform](https://img.shields.io/badge/Platform-Android%207.0%2B-00E5FF)
![Framework](https://img.shields.io/badge/Flutter-3.35.0%20%7C%20Material%203-7C4DFF)
![License](https://img.shields.io/badge/License-MIT-00E676)

**FaceSwap Studio** 是一款基于 **Flutter（Material 3 暗色极简科技风）** 构建的开源 AI 人脸融合安卓客户端。项目内置 **GitHub Actions 自动构建并发布 APK 到 GitHub Releases** 工作流，普通用户无需任何开发环境即可直接下载安装；同时采用**双引擎架构**，默认支持可配置的云端 FastAPI 后端模式，并预留了端侧 **ONNX Runtime** 离线推理接口。

---

## 一、功能特性

- **首页工作台**：支持从手机相册选择或调用相机拍摄/录制「源人脸（Source）」与「目标图/视频（Target）」。
- **推理参数设置**：
  - 换脸模式切换：**图片换脸 / 视频换脸**
  - **面部高清修复** 开关（向后端传递 `enhance_face`）
  - **后端 API 地址配置**（持久化保存到本地 `SharedPreferences`）
  - 一键测试后端 `/health` 连通性与延迟
- **结果预览页**：
  - 图片模式支持**左右滑动前后对比（Before / After）**、单图缩放查看
  - 视频模式支持结果与原视频切换播放、进度条拖拽与静音开关
  - 一键保存到系统相册（`FaceSwapStudio` 相册）及调用系统面板分享
- **完善权限与错误处理**：适配 Android 13+ 媒体权限及低版本存储权限，友好提示无网络、请求超时、未检测到人脸、格式不支持、本地模型未就绪等异常。
- **双模式引擎预留**：
  - **云端 API 模式（默认可用）**：通过 HTTP `multipart/form-data` 对接 FastAPI。
  - **本地 ONNX 模式（预留）**：提供模型目录扫描、文件清单与开发者接入说明。
- **合规免责声明**：首次启动强制弹窗确认，并在「关于」页面常驻展示。

---

## 二、普通用户：从 GitHub Releases 下载并安装 APK

无需电脑，直接用安卓手机完成安装：

1. 打开本仓库的 **[Releases 页面](../../releases)**。
2. 选择最新的正式版（如 `v1.0.0`），或最新的 `main` 分支测试版（`latest-main`）。
3. 展开 **Assets**，下载以 `.apk` 结尾的安装包（例如 `FaceSwapStudio-v1.0.0-android.apk`）。
   - *可选校验*：同时下载 `SHA256SUMS.txt` 可核对安装包完整性。
4. 在手机浏览器或文件管理器中点击下载好的 `.apk` 文件进行安装。
5. 若系统提示 **“为了安全起见，您的手机目前不允许安装来自此来源的未知应用”**：
   - 点击 **设置** → 开启 **允许来自此来源的应用** → 返回继续安装。
6. 打开 **FaceSwap Studio**，阅读并勾选同意**合规使用与免责声明**即可进入工作台。
7. 若使用自建后端服务，请进入底部 **设置** 页填写你的 FastAPI 地址并点击 **测试连接**。

> **系统要求**：Android 7.0（API 24）及以上。

---

## 三、项目目录结构

```text
.
├── .github/
│   └── workflows/
│       └── build-apk.yml          # 自动构建 Release APK 并发布到 GitHub Releases
├── app/                           # Flutter 安卓客户端工程
│   ├── pubspec.yaml               # 依赖与版本锁定（适配 Flutter 3.35.0）
│   ├── analysis_options.yaml      # Dart 静态检查规则
│   ├── android/                   # Android Gradle Kotlin DSL 与权限配置
│   │   ├── settings.gradle.kts    # AGP 8.7.3 / Kotlin 2.1.0 插件声明
│   │   ├── build.gradle.kts
│   │   ├── gradle.properties
│   │   ├── gradle/wrapper/
│   │   │   └── gradle-wrapper.properties  # Gradle 8.11.1
│   │   └── app/
│   │       ├── build.gradle.kts   # applicationId / minSdk 24 / 签名回退
│   │       ├── proguard-rules.pro
│   │       └── src/main/
│   │           ├── AndroidManifest.xml    # 网络/相机/相册/存储权限
│   │           ├── kotlin/com/faceswap/studio/MainActivity.kt
│   │           └── res/           # 暗色启动页与 5 套 mipmap 启动图标
│   └── lib/
│       ├── main.dart
│       ├── core/
│       │   ├── constants/app_constants.dart
│       │   ├── errors/swap_exception.dart
│       │   └── theme/app_theme.dart
│       ├── models/
│       │   ├── app_settings.dart
│       │   ├── media_asset.dart
│       │   └── swap_result.dart
│       ├── services/
│       │   ├── settings_service.dart      # SharedPreferences 读写
│       │   ├── swap_engine.dart           # 抽象双引擎接口
│       │   ├── cloud_swap_service.dart    # FastAPI HTTP 上传/下载/错误处理
│       │   ├── local_onnx_service.dart    # 本地 ONNX 推理预留与模型检测
│       │   └── media_service.dart         # 选图/拍照/相册保存/系统分享
│       ├── widgets/
│       │   ├── before_after_slider.dart   # 滑动对比组件
│       │   ├── compliance_dialog.dart     # 合规免责声明弹窗
│       │   ├── media_picker_card.dart     # 素材选择卡片
│       │   ├── status_banner.dart         # 状态提示条
│       │   └── video_preview_box.dart     # 视频播放预览组件
│       └── pages/
│           ├── home_shell.dart            # 底部导航容器
│           ├── workbench_page.dart        # 首页工作台
│           ├── result_page.dart           # 结果对比/保存/分享页
│           ├── settings_page.dart         # 参数与后端 API 配置页
│           └── about_page.dart            # 关于与合规声明页
├── backend/                       # FastAPI 参考后端（含联调 Demo 模式）
│   ├── main.py
│   └── requirements.txt
├── LICENSE                        # MIT 开源许可
├── .gitignore
└── README.md
```

---

## 四、开发者指南：本地调试与配置自己的后端 API

### 1. 环境准备

- **Flutter SDK**：`3.35.0`（stable）
- **Java JDK**：Temurin JDK `17`
- **Android SDK**：由 Android Studio 安装（API 24+）
- **Python**：`3.10+`（用于运行 FastAPI 后端）

### 2. 启动参考 FastAPI 后端

项目内置了一个开箱即用的 `backend/main.py`，默认启用 **`DEMO_MODE=true`**（联调预览模式，会在目标图上叠加源人脸角标和水印，方便你在不下载大模型的情况下 30 秒内跑通完整的 App 上传 → 推理 → 对比 → 保存 → 分享流程）：

```bash
cd backend
python -m venv .venv

# Windows
.venv\Scripts\activate
# macOS / Linux
source .venv/bin/activate

pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

启动后访问 `http://127.0.0.1:8000/health` 可验证服务状态。

### 3. 接入真实换脸模型（可选）

当你部署 GPU/CPU 推理环境时：
1. 取消注释 `backend/requirements.txt` 中的 `insightface`、`onnxruntime-gpu`、`opencv-python-headless`、`gfpgan` 并安装。
2. 在 `backend/main.py` 的 `_run_real_faceswap_pipeline()` 函数中接入 SCRFD + ArcFace + InSwapper + 可选 GFPGAN。
3. 启动时设置环境变量 `DEMO_MODE=false`：
   ```bash
   DEMO_MODE=false uvicorn main:app --host 0.0.0.0 --port 8000
   ```

### 4. 后端 API 接口协议

你的自定义后端只需兼容以下两个接口即可直接被 App 调用：

| 接口 | 方法 | 说明 |
| :--- | :--- | :--- |
| `/health` | `GET` | 健康检查，返回 HTTP 200 JSON（如 `{"status":"ok","version":"1.0.0","engine":"insightface","demo_mode":false}`） |
| `/api/v1/swap` | `POST` | `multipart/form-data`，字段：<br>- `source_image`: 源人脸图片文件<br>- `target_media`: 目标图片或视频文件<br>- `mode`: `"image"` 或 `"video"`<br>- `enhance_face`: `"true"` 或 `"false"` |

**成功响应（任选一种即可）：**
- **方式 A（推荐）**：直接返回 `image/png`、`image/jpeg` 或 `video/mp4` 二进制流。
- **方式 B**：返回 JSON：`{"result_url": "https://.../out.png"}` 或 `{"result_base64": "..."}`。

**错误响应 JSON（客户端会自动翻译为中文提示）：**
```json
{
  "error_code": "NO_FACE_DETECTED_SOURCE",
  "detail": "源人脸照片中未检测到清晰人脸"
}
```
支持的错误码：`NO_FACE_DETECTED_SOURCE`、`NO_FACE_DETECTED_TARGET`、`UNSUPPORTED_FORMAT`、`FILE_TOO_LARGE`、`SERVER_ERROR`。

### 5. 运行 Flutter 客户端

```bash
cd app
flutter pub get
flutter run
```

**在 App「设置」页填写后端地址的常见方式：**
- **Android 模拟器连接本机**：`http://10.0.2.2:8000`（默认已填）
- **真机与电脑同一 Wi-Fi**：填写电脑局域网 IP，例如 `http://192.168.1.20:8000`（注意放行电脑防火墙 8000 端口）
- **公网/云端部署**：强烈建议通过 Nginx / Cloudflare Tunnel 配置 **HTTPS**，例如 `https://api.your-domain.com`

---

## 五、端侧 ONNX 本地推理扩展指南（预留接口）

为保证发行版 APK 小巧（约 25MB），当前版本未打包 600MB+ 的模型权重，而是预留了 `app/lib/services/local_onnx_service.dart`：

1. 在 `app/pubspec.yaml` 中引入 `onnxruntime` 与 `image` 等图像处理依赖。
2. 准备 FP16 量化模型（详见 App 内「设置 → 端侧 ONNX 模型引导」）：
   - `det_10g.onnx`（SCRFD 人脸检测，约 17 MB）
   - `w600k_r50.onnx`（ArcFace 身份编码，约 174 MB）
   - `inswapper_128_fp16.onnx`（InSwapper 主模型，约 277 MB）
   - `gfpgan_1.4_fp16.onnx`（可选 GFPGAN 修复，约 175 MB）
3. 将模型文件放入 App 显示的 `<appDocumentsDir>/onnx_models/` 目录（或实现应用内模型下载器）。
4. 在 `LocalOnnxSwapService.swap()` 中使用 `OrtSession` 完成检测 → 对齐 → 编码 → 换脸 → 贴回融合流程。

---

## 六、GitHub Actions 自动构建与发版

工作流文件位于 `.github/workflows/build-apk.yml`，已配置 `permissions: contents: write`：

- **推送到 `main` 分支**：自动编译并更新 `latest-main` 预发布（Pre-release）APK。
- **推送版本标签（如 `v1.0.0`）**：自动编译并发布正式版 GitHub Release（标记为 Latest），同时上传 APK 与 `SHA256SUMS.txt`：
  ```bash
  git tag v1.0.0
  git push origin v1.0.0
  ```
- **手动触发**：可在 GitHub 仓库 `Actions` → `Build and Release Android APK` → `Run workflow` 手动触发。

> **关于签名**：在未配置 Release Keystore 时，工作流会回退使用 debug 签名生成可直接安装的 APK；如需正式上架或固定升级签名，可在 `app/android/key.properties` 与 CI Secret 中注入正式签名证书。

---

## 七、开源许可与免责声明

### 开源许可
本项目代码遵循 **[MIT License](./LICENSE)** 开源协议。若你在服务端或端侧接入第三方模型权重（如 InsightFace、GFPGAN 等），请另行遵守各模型的许可协议。

### 合规使用与免责声明
1. **本应用仅限娱乐、技术学习、影视创意与合法授权素材使用。**
2. 严禁用于冒充他人身份、诈骗、诽谤、侵犯肖像权/隐私权、色情低俗或任何违法违规用途。
3. 使用者需自行确保上传的源人脸与目标素材已获得相关当事人明确授权。
4. 开发者不对使用者因不当使用或违反当地法律法规所导致的任何后果承担法律责任。
