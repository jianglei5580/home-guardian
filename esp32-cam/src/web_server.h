/**
 * Home Guardian - 本地Web服务器
 * 提供MJPEG实时流 + 简单配置页面
 * 可以直接在浏览器打开 http://<ESP32-IP> 查看画面
 */

#ifndef WEB_SERVER_H
#define WEB_SERVER_H

#include <WebServer.h>
#include "esp_camera.h"
#include "config.h"

static WebServer webServer(80);

// MJPEG流的分隔符
#define PART_BOUNDARY "123456789000000000000987654321"
static const char *STREAM_CONTENT_TYPE = "multipart/x-mixed-replace;boundary=" PART_BOUNDARY;
static const char *STREAM_BOUNDARY = "\r\n--" PART_BOUNDARY "\r\n";
static const char *STREAM_PART = "Content-Type: image/jpeg\r\nContent-Length: %u\r\n\r\n";

/**
 * 首页 - 显示实时画面
 */
void handleRoot() {
    String html = R"(
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Home Guardian - )" + String(CAMERA_ID) + R"(</title>
    <style>
        body { margin:0; background:#111; color:#fff; font-family:system-ui; text-align:center; }
        h2 { padding:10px; margin:0; background:#222; }
        img { max-width:100%; height:auto; margin-top:10px; }
        .info { padding:10px; font-size:14px; color:#888; }
    </style>
</head>
<body>
    <h2>🏠 )" + String(CAMERA_ID) + R"(</h2>
    <img src="/stream" />
    <div class="info">
        WiFi: )" + String(WiFi.RSSI()) + R"( dBm | 
        Heap: )" + String(ESP.getFreeHeap() / 1024) + R"( KB |
        PSRAM: )" + String(ESP.getFreePsram() / 1024) + R"( KB
    </div>
</body>
</html>
)";
    webServer.send(200, "text/html", html);
}

/**
 * MJPEG实时流
 */
void handleStream() {
    WiFiClient client = webServer.client();
    
    String response = "HTTP/1.1 200 OK\r\n";
    response += "Content-Type: " + String(STREAM_CONTENT_TYPE) + "\r\n";
    response += "Access-Control-Allow-Origin: *\r\n";
    response += "\r\n";
    client.print(response);
    
    while (client.connected()) {
        camera_fb_t *fb = esp_camera_fb_get();
        if (!fb) {
            Serial.println("[STREAM] Capture failed");
            break;
        }
        
        char partBuf[64];
        snprintf(partBuf, 64, STREAM_PART, fb->len);
        
        client.print(STREAM_BOUNDARY);
        client.print(partBuf);
        client.write(fb->buf, fb->len);
        
        esp_camera_fb_return(fb);
        
        // 控制帧率
        delay(1000 / FPS_TARGET);
    }
}

/**
 * 单帧截图
 */
void handleCapture() {
    camera_fb_t *fb = esp_camera_fb_get();
    if (!fb) {
        webServer.send(500, "text/plain", "Capture failed");
        return;
    }
    
    webServer.sendHeader("Content-Disposition", "inline; filename=capture.jpg");
    webServer.sendHeader("Access-Control-Allow-Origin", "*");
    webServer.send_P(200, "image/jpeg", (const char *)fb->buf, fb->len);
    
    esp_camera_fb_return(fb);
}

/**
 * 状态API
 */
void handleStatus() {
    String json = "{";
    json += "\"camera_id\":\"" + String(CAMERA_ID) + "\",";
    json += "\"wifi_rssi\":" + String(WiFi.RSSI()) + ",";
    json += "\"ip\":\"" + WiFi.localIP().toString() + "\",";
    json += "\"uptime_ms\":" + String(millis()) + ",";
    json += "\"free_heap\":" + String(ESP.getFreeHeap()) + ",";
    json += "\"psram_free\":" + String(ESP.getFreePsram()) + ",";
    json += "\"flash_enabled\":" + String(FLASH_ENABLED ? "true" : "false");
    json += "}";
    
    webServer.sendHeader("Access-Control-Allow-Origin", "*");
    webServer.send(200, "application/json", json);
}

void setupWebServer() {
    webServer.on("/", handleRoot);
    webServer.on("/stream", handleStream);
    webServer.on("/capture", handleCapture);
    webServer.on("/status", handleStatus);
    webServer.begin();
    Serial.printf("[WEB] Server started at http://%s\n", WiFi.localIP().toString().c_str());
}

void handleWebClient() {
    webServer.handleClient();
}

#endif
