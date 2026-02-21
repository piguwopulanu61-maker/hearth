# RUNBOOK: Hearth 開發與除錯手冊

這份文件記錄了 Hearth 專案的核心技術決策與常見錯誤的除錯指南。未來接手本專案的 AI 可直接參考此文件快速定位邏輯。

## 核心技術棧
- **框架**：Flutter (Dart)
- **狀態管理**：`provider` (在 `main.dart` 中註冊了 `ChatService`, `StorageService`, `ThemeNotifier`)
- **本地儲存**：
  - `hive_flutter`：儲存設定、角色卡、會話記錄等非敏感文檔（快取速度快）。
  - `flutter_secure_storage`：專門用來加密儲存各提供商與 API 方案的 API Keys。
- **網路請求**：`http` 工具庫，並手動解析 Server-Sent Events (SSE) 以實現打字機 Streaming。
- **UI 元件**：Material Design 3，有大量客製化顏色的設定。Markdown 渲染由 `flutter_markdown` 及自訂的 `CodeBlockBuilder` 完成。

## 核心運作邏輯解析

### 1. 提示詞與上下文拼接 (Context Assembling)
所有發往 API 的要求都由 `chat_service.dart` 中的 `_executeChatTurn` 控制。
目前的拼接順序：
1. **系統提示詞 (System Prompt)**：預設讀取 `StorageService` 的系統提示，**如果當前有啟用角色卡，會被強行覆蓋為角色卡的系統提示詞**。
2. **歷史對話 (Context Limit)**：截取最後 N 條對話歷史。
3. **Author's Note (動態插入)**：如果你啟用了 Author's Note，它不放在系統提示詞裡，而是偽裝成一條 `[Author's Note: XXX]` 的歷史訊息，插入到截取後對話歷史的指定深度。
4. 然後分別發送到 `_executeOpenAI`, `_executeAnthropic`, 或 `_executeGoogle`。

### 2. 生成參數的實施陷阱
請特別注意，並非所有 API 都能吞下標準的 OpenAI generation params。
- **Anthropic (包含諸多透過 OpenAI 格式轉接的 OpenRouter 模型)**：往往**不支援 `top_k`, `frequency_penalty`, `presence_penalty`**。
- **解決方案**：在 `chat_service.dart` 中，我們已經將這些參數實作為**條件插入（Conditional Injection）**。只有當使用者明確將懲罰係數調離 `0.0` 或將 `top_p` 調離 `1.0` 時，才會將這些欄位加進 JSON Body，避免觸發 API 的 `400 Bad Request` 或是 `500 Internal Server Error`。

## 常見問題與除錯指南 (Troubleshooting)

### Q1: API 總是報錯 `400 Bad Request` 或 `API 串流錯誤`
- **可能原因**：使用了不支援的生成參數、或者是提供了過大的 Base64 圖片超出代理商限制。
- **如何排查**：
  1. 檢查 `chat_service.dart` 的 `_streamRequest`（串流解析邏輯）。所有的報錯都會印在終端機並拋出 Exception。
  2. 檢查 `chat_screen.dart` 的錯誤橫幅（Error Banner），點擊橫幅會彈出完整錯誤訊息。

### Q2: 關掉重開 App，對話記錄或設定消失了
- **可能原因**：Hive Box 資料模型升級造成解析錯誤。
- **如何排查**：查看終端機，檢查 `storage_service.dart` 中的 `fromJson` 解析是否有 `Null` 崩潰問題。如果是新增欄位，請務必在 `fromJson` 中賦予預設值 `json['newField'] ?? defaultValue`。

### Q3: 角色卡頭像沒有出現在聊天氣泡中
- **可能原因**：`MessageBubble._buildAvatar`（位於 `message_bubble.dart`）回退到了預設的頭像或全局使用的模型大頭貼。
- **現有解法**：該程式碼中已包含邏輯，若判斷為 AI 發言，會優先向 `StorageService` 獲取當前活動角色 (`getActiveCharacter()`) 的 `avatarPath`。如果頭像依然出不來，檢查檔案路徑儲存是否遺失（因為這是存在快取資料夾的本機檔案）。

## 發布與測試
- 測試完成後發行：`flutter build apk --release`
- 請不要把任何 Token 放進 repository。
