# 🏠 Home Guardian - AI 家庭智能监控系统

基于 ESP32-CAM + Claude Vision API 的智能家庭监控系统，支持 iOS 和 Android。

## 架构

```
ESP32-CAM (摄像头) → Python后端 (FastAPI) → Claude AI (视觉分析)
                           ↕
                    Flutter App (iOS/Android)
```

## 目录结构

```
home-guardian/
├── esp32-cam/          # ESP32-CAM 固件 (Arduino/PlatformIO)
│   ├── platformio.ini
│   └── src/
│       ├── config.h        # WiFi/服务器配置
│       ├── camera.h        # 摄像头初始化
│       ├── motion.h        # 运动检测
│       ├── network.h       # 网络通信
│       ├── web_server.h    # 本地Web界面
│       └── main.cpp        # 主程序
│
├── backend/            # Python 后端
│   ├── requirements.txt
│   ├── .env.example
│   └── app/
│       ├── config.py       # 配置
│       ├── database.py     # 数据库模型
│       ├── ai_analyzer.py  # Claude AI 分析
│       └── main.py         # FastAPI 主程序
│
└── app/                # Flutter App
    ├── pubspec.yaml
    └── lib/
        ├── config.dart
        ├── models.dart
        ├── api_service.dart
        ├── main.dart
        ├── providers/
        │   └── app_state.dart
        └── screens/
            ├── home_screen.dart
            └── camera_detail_screen.dart
```

## 快速开始

### 1. ESP32-CAM 固件

```bash
# 安装 PlatformIO
pip install platformio

# 修改配置
cd esp32-cam
# 编辑 src/config.h，填入WiFi和服务器信息

# 编译上传
pio run -t upload

# 查看串口日志
pio device monitor
```

烧录成功后，串口会打印 IP 地址，浏览器打开即可看到实时画面。

### 2. 后端服务

```bash
cd backend

# 创建虚拟环境
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# 安装依赖
pip install -r requirements.txt

# 配置
cp .env.example .env
# 编辑 .env，填入 ANTHROPIC_API_KEY

# 启动
python -m app.main
# 或
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### 3. Flutter App

```bash
cd app

# 修改服务器地址
# 编辑 lib/config.dart

# 获取依赖
flutter pub get

# 运行
flutter run

# 构建
flutter build apk      # Android
flutter build ios       # iOS
```

## 核心功能

- 📷 **实时监控** - 多摄像头实时画面查看
- 🔍 **运动检测** - 自动检测画面变化
- 🧠 **AI 分析** - Claude Vision 智能分析画面内容
- 💬 **自然语言提问** - "今天家里来过谁？""猫在干嘛？"
- 🔔 **异常告警** - 陌生人、异常情况自动推送
- 📊 **历史回放** - 按时间线查看历史抓拍

## ESP32-CAM 接线

使用 AI-Thinker ESP32-CAM 开发板，USB 转 TTL 接线：

| ESP32-CAM | USB-TTL |
|-----------|---------|
| 5V        | 5V      |
| GND       | GND     |
| U0R       | TX      |
| U0T       | RX      |
| IO0 → GND | (烧录时接地，烧录完断开) |

## API 文档

启动后端后访问 `http://localhost:8000/docs` 查看完整 API 文档（Swagger UI）。

## License

MIT
