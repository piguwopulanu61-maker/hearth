# PROJECT OVERVIEW: Hearth

## 專案簡介 (Project Description)
Hearth 是一個基於 Flutter 開發的高階「角色扮演前端 (Roleplay Client)」，對標 SillyTavern 等系統。它主要解決了大型語言模型（LLM）API 裸聊體驗不佳的問題，透過提供角色卡、自定義提示詞引擎、記憶管理等功能，打造沉浸式的對話體驗。

目前專案支援對接三大 LLM 供應商的 API 格式：**Anthropic**、**OpenAI** 和 **Google (Gemini)**。

## 目前開發狀態 (Current Status)
**已完成 Phase 1 (骨架與 RP 基礎) 開發。**
已具備的核心功能包括：
1. **API 連接與設定**：支援多目標 API 供應商，支援串流 (Streaming)。
2. **API 方案管理 (Profiles)**：可儲存與切換不同的 API 綁定、模型、路徑和 Key。
3. **生成參數控制 (Generation Params)**：溫度 (Temperature)、Top P、Token 限制，以及針對 OpenAI 格式的懲罰參數設定。
4. **角色卡系統 (Character Cards)**：支援創建包含自定義系統提示詞、開場白、頭像的人格設定卡，並自動在此角色下發起對話。
5. **Author's Note (隱藏備註)**：支援在對話歷史的特定深度（例如倒數第 2 條之前）動態插入隱藏的提示詞指令，用來微調 AI 的寫作風格而不會被覆蓋。
6. **對話管理**：基礎的發送、重新生成、編輯、刪除消息，以及基礎記憶 (Memory Bank) 管理。

## 專案目錄結構 (Directory Structure)
專案核心代碼集中在 `lib/` 目錄：
```text
lib/
├── main.dart                       # 程式進入點，初始化 Hive 儲存、主題切換和路由
├── models/                         # 數據模型定義 (Data Models)
│   ├── api_profile.dart            # API 方案
│   ├── character_card.dart         # 角色卡
│   ├── memory.dart                 # 長期記憶
│   ├── message.dart                # 對話訊息
│   └── session.dart                # 聊天室會話
├── screens/                        # UI 頁面 (Screens)
│   ├── chat_screen.dart            # 主聊天視窗
│   ├── settings_screen.dart        # 總設定頁 (包含 API 設定入口)
│   ├── api_profiles_screen.dart    # API 方案管理清單與編輯
│   ├── character_list_screen.dart  # 角色卡清單與編輯
│   ├── authors_note_screen.dart    # Author's Note 設定頁
│   ├── generation_params_screen.dart # 生成參數調節滑桿頁
│   ├── memory_screen.dart          # 記憶庫視圖
│   └── session_list_screen.dart    # 歷史會話抽屜清單
├── services/                       # 核心業務邏輯與 API (Services)
│   ├── chat_service.dart           # 與各大 LLM 的 API 通訊、提示詞與上下文拼接邏輯
│   └── storage_service.dart        # 本地儲存封裝 (Hive 處理一般資料, SecureStorage 處理 API Keys)
└── widgets/                        # 可重用元件 (Widgets)
    ├── chat_input.dart             # 聊天輸入框與附件上傳
    └── message_bubble.dart         # 對話氣泡 (支援 Markdown 解析, 角色頭像覆蓋)
```

## 如何本地運行 (How to Run)
1. **環境需求**：請確保已安裝 [Flutter SDK](https://flutter.dev/docs/get-started/install) 且 `flutter doctor` 無異常。本專案可編譯為 Android APK。
2. **安裝依賴**：在專案根目錄執行 `flutter pub get`。
3. **運行**：連接 Android 設備或模擬器，執行指令：`flutter run`。
4. **編譯 APK**：執行指令：`flutter build apk --debug`。
5. **環境變量/金鑰**：所有 API Key 皆由使用者在 App Settings UI 當中輸入，並安全存儲在裝置的 SecureStorage 內。因此本地代碼完全不包含環境變數或硬編碼金鑰。

## 接下來的核心 TODOs (Next Steps)
接下來將進入 **Phase 2 - 提示詞引擎 (Prompt Engine)** 的開發：
1. **Prompt Presets (預設提示詞格式)**：讓用戶能視覺化自定義提示詞的拼接順序，例如決定「角色性格」、「歷史紀錄」、「作者備註」在發給 API 時的先後排版順序。
2. **World Book (世界書 / Lorebook)**：建立關鍵字字典。當使用者的對話中出現特定關鍵詞時，自動將該詞彙的背後設定隱藏插入到提示詞中，實現無縫的龐大世界觀扮演。
3. **Prompt Manager (提示詞管理器)**：更進階的拼接視窗，讓進階用戶檢查實際發送給 API 的最終文本。
