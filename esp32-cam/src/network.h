/**
 * Home Guardian - 网络通信模块
 * 负责WiFi连接、图片上传、MJPEG推流、心跳
 */

#ifndef NETWORK_H
#define NETWORK_H

#include <WiFi.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include "config.h"
#include "esp_camera.h"

static WiFiClient streamClient;

bool connectWiFi() {
    Serial.printf("[NET] Connecting to %s", WIFI_SSID);
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
    WiFi.setSleep(false);  // 禁用WiFi省电，保持低延迟
    
    int retries = 0;
    while (WiFi.status() != WL_CONNECTED && retries < 30) {
        delay(500);
        Serial.print(".");
        retries++;
    }
    
    if (WiFi.status() == WL_CONNECTED) {
        Serial.printf("\n[NET] Connected! IP: %s\n", WiFi.localIP().toString().c_str());
        return true;
    } else {
        Serial.println("\n[NET] Connection failed!");
        return false;
    }
}

bool ensureWiFi() {
    if (WiFi.status() == WL_CONNECTED) return true;
    Serial.println("[NET] WiFi lost, reconnecting...");
    return connectWiFi();
}

/**
 * 上传一帧JPEG图片到服务器
 */
bool uploadFrame(camera_fb_t *fb, bool motionDetected) {
    if (!ensureWiFi()) return false;
    
    HTTPClient http;
    String url = String("http://") + SERVER_HOST + ":" + SERVER_PORT + UPLOAD_PATH;
    
    http.begin(url);
    http.addHeader("Content-Type", "image/jpeg");
    http.addHeader("X-Camera-Id", CAMERA_ID);
    http.addHeader("X-Timestamp", String(millis()));
    http.addHeader("X-Motion", motionDetected ? "true" : "false");
    http.addHeader("X-Frame-Size", String(fb->len));
    http.setTimeout(5000);
    
    int httpCode = http.POST(fb->buf, fb->len);
    http.end();
    
    if (httpCode == 200) {
        return true;
    } else {
        Serial.printf("[NET] Upload failed, HTTP %d\n", httpCode);
        return false;
    }
}

/**
 * 发送心跳包
 */
bool sendHeartbeat() {
    if (!ensureWiFi()) return false;
    
    HTTPClient http;
    String url = String("http://") + SERVER_HOST + ":" + SERVER_PORT + "/api/v1/camera/heartbeat";
    
    StaticJsonDocument<256> doc;
    doc["camera_id"] = CAMERA_ID;
    doc["uptime_ms"] = millis();
    doc["wifi_rssi"] = WiFi.RSSI();
    doc["free_heap"] = ESP.getFreeHeap();
    doc["psram_free"] = ESP.getFreePsram();
    
    String json;
    serializeJson(doc, json);
    
    http.begin(url);
    http.addHeader("Content-Type", "application/json");
    http.setTimeout(3000);
    
    int httpCode = http.POST(json);
    http.end();
    
    return httpCode == 200;
}

#endif
