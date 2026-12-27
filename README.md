# sa

以 AI 協作建立、修訂與檢核繁體中文系統分析（SA）規格書的專案，集中保存撰寫規範、文件範本、畫面排版參考及常用 prompt。

目前內容為文件與 skill，沒有應用程式啟動指令，也沒有自動化測試套件。

GitHub 儲存庫：[KenLiu0607/sa](https://github.com/KenLiu0607/sa)（私人儲存庫，需具備存取權限）。本機資料夾保留為 `sa-document`。

## 檔案與目錄

```text
sa-document/                 # 目前本機資料夾，專案名稱為 sa
├── README.md                # 專案介紹與使用方式
├── AGENTS.md                # AI 協作規範
├── PROJECT_INITIALIZATION.md # 「初始專案」作業流程
├── SKILL.md                 # SA 文件製作 skill 及執行流程
├── rules.md                 # SA 撰寫與檢核規範
├── template.md              # SA 文件範本
├── example.pdf              # 船務訂艙案例的畫面與排版參考
└── .agents/
    ├── prompts/             # 建立與檢核 SA 的常用 prompt
    └── skills/              # 專案內的 skill 入口
```

## 開始使用

1. 在支援本機檔案的 AI 工具中開啟此專案，請 AI 先讀取 [AGENTS.md](AGENTS.md) 與 [SKILL.md](SKILL.md)。
2. 開啟 [prompt 使用說明](.agents/prompts/README.md)，選擇「建立 SA」或「檢核 SA」，將內容貼入對話，並補上需求、既有文件路徑或畫面。
3. 確認 AI 列出的待確認事項，再檢查產出的 SA。未指定格式時，優先產出可編輯的 Markdown；需要 PDF 時，須另外確認排版成果。

建立文件前必須讀取 [rules.md](rules.md) 與 [template.md](template.md)。[example.pdf](example.pdf) 僅供畫面與排版參考，案例的表名、作者及業務規則不能直接套用為新需求。

## AI 協作入口

| 入口 | 用途 |
|---|---|
| [AGENTS.md](AGENTS.md) | 回覆語言、SQL 格式、工作範圍與驗證要求 |
| [SKILL.md](SKILL.md) | SA 文件製作流程及限制 |
| [.agents/skills/sa-document/SKILL.md](.agents/skills/sa-document/SKILL.md) | 引用根目錄規範的專案 skill 入口 |
| [.agents/prompts/](.agents/prompts/README.md) | 可直接複製的工作 prompt |
| [PROJECT_INITIALIZATION.md](PROJECT_INITIALIZATION.md) | 日後執行「初始專案」的步驟 |

## 驗證方式

文件完成後依 [rules.md](rules.md) 的「文件檢核規範」逐項核對，確認畫面、欄位、資料來源、按鈕邏輯與修改歷程一致。未知資訊須與已確認需求分開；修訂文件須保留歷史紀錄，只更新本次影響範圍。

專案文件異動可使用下列 Git 指令檢查：

```powershell
git status --short
git diff --check
git diff
```

輸出 PDF 時，還要開啟檔案檢查文字、表格、換頁及畫面是否清楚，有無溢出或裁切。
