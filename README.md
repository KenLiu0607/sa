# sa

以 AI 協作整理需求、建立、修訂與檢核繁體中文系統分析（SA）規格書的專案，將需求整理、製作流程、撰寫規範、文件範本及畫面排版參考集中在專案 skill 中。

目前內容為文件與 skill，沒有應用程式啟動指令，也沒有自動化測試套件。

GitHub 儲存庫：[KenLiu0607/sa](https://github.com/KenLiu0607/sa)（私人儲存庫，需具備存取權限）。本機資料夾保留為 `sa-document`。

## 檔案與目錄

```text
sa-document/                         # 目前本機資料夾，專案名稱為 sa
├── README.md                        # 專案介紹與使用方式
├── AGENTS.md                        # 專案範圍與技能入口
├── .gitignore                       # Git 排除規則
├── erp/
│   ├── requirements/                # ERP 原始需求
│   └── SA/                          # SA、需求整理表及畫面圖片
└── .agents/
    └── skills/
        ├── sa-requirement-structuring/
        │   ├── SKILL.md             # 需求拆解、來源追蹤與待確認事項
        │   └── template.md          # Markdown 需求整理範本
        └── sa-specification/
            ├── SKILL.md             # SA 文件製作流程及限制
            ├── rules.md             # SA 撰寫與檢核規範
            ├── template.md          # SA 文件範本
            └── example.pdf          # 船務訂艙案例的畫面與排版參考
```

## ERP 文件

| 文件 | 用途 |
|---|---|
| [採購單維護作業原始需求](erp/requirements/採購單維護作業需求_20261228.md) | 使用者提出的需求來源 |
| [採購單維護作業 SA v1.0](erp/SA/採購單維護作業_SA_v1.0.md) | 含查詢與編輯畫面的九章 SA 初稿 |
| [採購單維護作業需求整理](erp/SA/採購單維護作業需求_20261228_需求整理.md) | 需求追蹤、來源及待確認事項 |

## 開始使用

1. 在 Codex 中開啟此專案，依 [AGENTS.md](AGENTS.md) 使用對應技能。提供原始需求、既有文件路徑或畫面，以及期望的輸出位置。
2. 直接交代「請先整理這份需求」時，使用 `$sa-requirement-structuring`，產出 Markdown 需求整理表與待確認清單；原始需求保留不動，不預設另建 JSON。
3. 交代「請依照以下需求製作 SA 文件」時，使用 `$sa-specification`。未整理的需求先經需求整理；已有最新需求表則核對原文後沿用。依已明確內容製作初稿，將尚待確認的規則分開列出，確認後定稿。

需求整理表會保留穩定的 `REQ` 編號、需求類型、整理後需求、來源定位、確認狀態與 SA 對應章節。「原文明確」表示原文清楚陳述；「已確認」須有後續確認依據；有歧義或缺漏則列為「待確認」。只要求需求整理時，不直接產出正式 SA。

簡單的措辭或排版修正不強制重建需求表。SA 未指定格式時，優先產出可編輯的 Markdown；需要 PDF 時，再檢查排版成果。

製作流程、規範及範本皆由 skill 集中管理。建立文件前必須讀取 [rules.md](.agents/skills/sa-specification/rules.md) 與 [template.md](.agents/skills/sa-specification/template.md)。[example.pdf](.agents/skills/sa-specification/example.pdf) 僅供畫面與排版參考，案例的表名、作者及業務規則不能直接套用為新需求。

## AI 協作入口

| 入口 | 用途 |
|---|---|
| [AGENTS.md](AGENTS.md) | 專案範圍與技能入口 |
| [.agents/skills/sa-requirement-structuring/SKILL.md](.agents/skills/sa-requirement-structuring/SKILL.md) | 原始需求拆解、需求追蹤與待確認清單 |
| [.agents/skills/sa-specification/SKILL.md](.agents/skills/sa-specification/SKILL.md) | 完整的 SA 文件製作流程及限制 |

## 驗證方式

需求整理後，核對每項需求的來源、條件及限制是否保留，編號是否唯一且穩定，待確認事項是否明確，以及每項需求是否有對應的 SA 章節。後續製作 SA 時，再逐項核對需求是否涵蓋，避免將待確認內容當成定案。

文件完成後依 [rules.md](.agents/skills/sa-specification/rules.md) 的「文件檢核規範」逐項核對，確認畫面、欄位、資料來源、按鈕邏輯與修改歷程一致。未知資訊須與已確認需求分開；修訂文件須保留歷史紀錄，只更新本次影響範圍。

專案文件異動可使用下列 Git 指令檢查：

```powershell
git status --short
git diff --check
git diff
```

輸出 PDF 時，還要開啟檔案檢查文字、表格、換頁及畫面是否清楚，有無溢出或裁切。
