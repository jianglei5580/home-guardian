/**
 * Home Guardian - ESP32-CAM 配置文件
 * 修改下面的参数适配你的环境
 */

#ifndef CONFIG_H
#define CONFIG_H

// ===== WiFi 配置 =====
#define WIFI_SSID     "你的WiFi名"
#define WIFI_PASSWORD "你的WiFi密码"

// ===== 服务器配置 =====
#define SERVER_HOST   "192.168.1.100"  // 后端服务器IP
#define SERVER_PORT   8000
#define UPLOAD_PATH   "/api/v1/camera/upload"
#define STREAM_PATH   "/api/v1/camera/stream"

// ===== 摄像头配置 =====
#define CAMERA_ID     "cam_living_room"  // 摄像头标识，每个摄像头改个不同的名
#define FRAME_SIZE    FRAMESIZE_VGA      // 分辨率: QVGA(320x240), VGA(640x480), SVGA(800x600), XGA(1024x768)
#define JPEG_QUALITY  12                 // JPEG质量 10-63，数字越小质量越高
#define FPS_TARGET    2                  // 目标帧率（上传到服务器的）

// ===== 运动检测 =====
#define MOTION_DETECT_ENABLED  true
#define MOTION_THRESHOLD       20    // 像素差异阈值
#define MOTION_PIXEL_PERCENT   10    // 变化像素百分比触发阈值
#define MOTION_COOLDOWN_MS     5000  // 触发后冷却时间

// ===== 心跳 =====
#define HEARTBEAT_INTERVAL_MS  30000  // 30秒发一次心跳

// ===== LED闪光灯 =====
#define FLASH_PIN     4
#define FLASH_ENABLED false  // 是否开启补光灯

#endif
