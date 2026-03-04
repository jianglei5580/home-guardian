/**
 * ============================================
 *  Home Guardian - ESP32-CAM 主程序
 *  家庭智能监控系统 - 摄像头固件
 * ============================================
 * 
 * 功能：
 * 1. 摄像头采集 JPEG 图像
 * 2. 本地 Web 服务器（浏览器直接看画面）
 * 3. 定时上传帧到后端服务器
 * 4. 运动检测（有动静时加速上传）
 * 5. 心跳上报（设备状态监控）
 * 
 * 使用方法：
 * 1. 修改 config.h 中的 WiFi 和服务器信息
 * 2. 用 PlatformIO 编译上传
 * 3. 串口查看 IP 地址
 * 4. 浏览器打开 IP 即可看到画面
 */

#include <Arduino.h>
#include "config.h"
#include "camera.h"
#include "motion.h"
#include "network.h"
#include "web_server.h"

// 定时器
unsigned long lastUploadTime = 0;
unsigned long lastHeartbeatTime = 0;
unsigned long uploadInterval = 1000 / FPS_TARGET;  // 正常上传间隔
unsigned long motionUploadInterval = 200;           // 运动时加速上传(5fps)

// 统计
unsigned long frameCount = 0;
unsigned long uploadCount = 0;
unsigned long motionCount = 0;

void setup() {
    Serial.begin(115200);
    Serial.println("\n\n=============================");
    Serial.println("  Home Guardian ESP32-CAM");
    Serial.println("=============================\n");
    
    // 初始化闪光灯引脚
    if (FLASH_ENABLED) {
        pinMode(FLASH_PIN, OUTPUT);
        digitalWrite(FLASH_PIN, LOW);
    }
    
    // 初始化摄像头
    Serial.println("[BOOT] Initializing camera...");
    if (!initCamera()) {
        Serial.println("[BOOT] Camera init failed! Restarting in 5s...");
        delay(5000);
        ESP.restart();
    }
    
    // 连接WiFi
    Serial.println("[BOOT] Connecting WiFi...");
    if (!connectWiFi()) {
        Serial.println("[BOOT] WiFi failed! Restarting in 5s...");
        delay(5000);
        ESP.restart();
    }
    
    // 初始化运动检测
    Serial.println("[BOOT] Initializing motion detection...");
    initMotionDetect();
    
    // 启动本地Web服务器
    Serial.println("[BOOT] Starting web server...");
    setupWebServer();
    
    Serial.println("\n[BOOT] ✅ All systems ready!");
    Serial.printf("[BOOT] 📷 Camera: %s\n", CAMERA_ID);
    Serial.printf("[BOOT] 🌐 Web UI: http://%s\n", WiFi.localIP().toString().c_str());
    Serial.printf("[BOOT] 📡 Server: %s:%d\n", SERVER_HOST, SERVER_PORT);
    Serial.printf("[BOOT] 🎯 Upload FPS: %d\n", FPS_TARGET);
    Serial.printf("[BOOT] 🔍 Motion detect: %s\n", MOTION_DETECT_ENABLED ? "ON" : "OFF");
    Serial.println("=============================\n");
}

void loop() {
    unsigned long now = millis();
    
    // 处理Web服务器请求
    handleWebClient();
    
    // 定时上传帧到服务器
    unsigned long currentInterval = uploadInterval;
    
    if (now - lastUploadTime >= currentInterval) {
        camera_fb_t *fb = captureFrame();
        if (fb) {
            frameCount++;
            
            // 运动检测
            bool motion = detectMotion(fb);
            if (motion) {
                motionCount++;
                currentInterval = motionUploadInterval;  // 有运动就加速
                Serial.printf("[MAIN] 🚨 Motion #%lu detected!\n", motionCount);
            }
            
            // 上传到服务器
            if (uploadFrame(fb, motion)) {
                uploadCount++;
            }
            
            releaseFrame(fb);
            lastUploadTime = now;
        }
    }
    
    // 定时心跳
    if (now - lastHeartbeatTime >= HEARTBEAT_INTERVAL_MS) {
        if (sendHeartbeat()) {
            Serial.printf("[MAIN] 💓 Heartbeat OK | Frames: %lu | Uploads: %lu | Motions: %lu\n",
                         frameCount, uploadCount, motionCount);
        }
        lastHeartbeatTime = now;
    }
    
    // 让出CPU时间
    delay(10);
}
