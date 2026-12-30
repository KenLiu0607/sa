# SA 需求、Demo 與文件製作

把原始需求整理成共同規格，再製作可互動 Demo Html與系統分析（SA）PDF。

## 完整流程

```text
requirements/ 原始需求
        ↓
需求整理表：規格、欄位來源、假資料、待確認事項
        ↓
Demo：套用 layout.html，實作並驗證互動與檢核
        ↓
SA PDF：沿用 Demo 實際畫面，編排欄位與操作規格
```

| 階段 | 使用技能 | 產出與交接 |
|---|---|---|
| 需求整理 | [sa-requirement-structuring](.agents/skills/sa-requirement-structuring/SKILL.md) | 五部分 Markdown，作為 Demo 與 SA 的共同依據 |
| Demo | [sa-demo](.agents/skills/sa-demo/SKILL.md) | 可操作的靜態網頁，依規格驗證資料行為及檢核 |
| SA | [sa-specification](.agents/skills/sa-specification/SKILL.md) | PDF，畫面取用已驗證 Demo，正文說明功能、來源及操作 |

只要求需求整理、Demo 或 SA 時，完成必要的共同規格後，僅製作指定成果。只要求 SA 且沒有 Demo，可依同一版型製作靜態畫面，不強制先做互動程式。已有成果會核對後沿用，不另建重複版本。

## 如何開始

1. 將原始需求放進 `requirements/`，例如 `requirements/erp/`。
2. 有資料表或系統規則時一併提供。專案的 [table_layout.md](references/table_layout.md) 是採購演練用示範結構，不是真實 ERP 或已確認的正式設計。
3. 告訴 AI Agent 需求位置及要交付的成果。例如：

```text
請依 requirements/erp/採購單維護作業需求_20261228.md，產出需求整理表、互動 Demo 與 SA PDF。
```

## 版型與資料如何保持一致

- **規格與假資料**：維護在需求整理表。有查詢結果就準備數筆合理差異的資料；編輯頁指定其中同一筆，補齊完整欄位。
- **網頁版面**：以 [layout.html](.agents/skills/sa-demo/layout.html) 為起點，替換各功能的欄位、資料與適用行為。
- **SA 畫面**：從 Demo 的固定展示情境取得，可縮放或分頁呈現，PDF 另依 [template.md](.agents/skills/sa-specification/template.md) 與 [rules.md](.agents/skills/sa-specification/rules.md) 編排文件。

## 專案目錄

```text
專案根目錄/
├── requirements/       # 原始需求，可依系統分子目錄
├── references/         # 共用 Table Layout 等來源資料
├── output/
│   ├── doc/            # 需求整理表、SA PDF
│   └── demo/           # 單功能入口 index.html，多功能可分子目錄
├── .agents/skills/
│   ├── sa-requirement-structuring/
│   ├── sa-demo/        # SKILL.md、layout.html
│   └── sa-specification/
├── AGENTS.md           # AI 協作流程與驗證要求
└── README.md
```

## 查看與驗收

- AI 協作及文件檢查規則見 [AGENTS.md](AGENTS.md)。
- Demo 從 `output/demo/index.html` 入口開啟。
- SA PDF 從 `output/doc/` 開啟。
- 共用版型可直接雙擊 `layout.html`，以右上角選單查看查詢、編輯及訊息樣式；其中資料與行為只是範例。
