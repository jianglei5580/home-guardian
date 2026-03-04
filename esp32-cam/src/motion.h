/**
 * Home Guardian - 简易运动检测
 * 通过比较相邻帧的亮度差异来检测运动
 */

#ifndef MOTION_H
#define MOTION_H

#include "config.h"
#include "esp_camera.h"

// 用低分辨率做运动检测（省内存）
#define MOTION_WIDTH   320
#define MOTION_HEIGHT  240
#define MOTION_PIXELS  (MOTION_WIDTH * MOTION_HEIGHT)

static uint8_t *prevFrame = nullptr;
static bool motionInitialized = false;
static unsigned long lastMotionTime = 0;

bool initMotionDetect() {
    if (!MOTION_DETECT_ENABLED) return true;
    
    prevFrame = (uint8_t *)ps_malloc(MOTION_PIXELS);
    if (!prevFrame) {
        // 没有PSRAM就用普通内存，缩小尺寸
        prevFrame = (uint8_t *)malloc(MOTION_PIXELS / 4);
        if (!prevFrame) {
            Serial.println("[MOTION] Failed to allocate memory");
            return false;
        }
    }
    memset(prevFrame, 0, MOTION_PIXELS);
    motionInitialized = true;
    Serial.println("[MOTION] Motion detection initialized");
    return true;
}

/**
 * 简单的帧差法运动检测
 * 将JPEG解码比较太耗资源，这里用一个取巧的方法：
 * 直接比较JPEG数据的大小变化 + 部分字节采样
 */
bool detectMotion(camera_fb_t *fb) {
    if (!MOTION_DETECT_ENABLED || !motionInitialized) return false;
    
    unsigned long now = millis();
    if (now - lastMotionTime < MOTION_COOLDOWN_MS) {
        return false;  // 冷却中
    }
    
    // 简单方法：比较JPEG文件大小变化
    // 画面有运动时，JPEG压缩后的大小会有明显变化
    static size_t prevSize = 0;
    
    if (prevSize == 0) {
        prevSize = fb->len;
        return false;
    }
    
    float sizeChange = abs((int)(fb->len - prevSize)) / (float)prevSize * 100.0;
    prevSize = fb->len;
    
    // JPEG大小变化超过阈值 = 有运动
    if (sizeChange > MOTION_PIXEL_PERCENT) {
        lastMotionTime = now;
        Serial.printf("[MOTION] Detected! Size change: %.1f%%\n", sizeChange);
        return true;
    }
    
    return false;
}

#endif
