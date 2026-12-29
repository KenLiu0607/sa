# sa

將使用者需求整理成系統分析（SA）文件，最終以 PDF 交付。

## 專案目錄

```text
專案根目錄/
├── requirements/erp/    # 原始需求
├── references/         # 共用參考資料與範例 Table Layout
├── sa-document/        # SA PDF 與需求整理表
├── .agents/skills/     # 需求整理與 SA 製作技能
├── AGENTS.md           # AI 專案協作規範
└── README.md
```

## 如何使用

1. 在 Codex 開啟專案，將需求檔放入 `requirements/erp/`。
2. 告訴 Codex 要處理的需求，例如：

```text
請將 requirements/erp/採購單維護作業需求_20261228.md
製作成 SA，結果放在 sa-document/。
```

AI 會整理需求、列出待確認問題，再依範例製作 SA PDF。

本次演練可搭配 [table_layout.md](references/table_layout.md)，內含供應商、請購單與採購單的示範結構，並非真實 ERP 資料庫。

## 結果會放在哪裡

成果放在專案根目錄下的 `sa-document/`：

- [ERP_SA_v1.0.pdf](sa-document/ERP_SA_v1.0.pdf)：SA PDF 初稿。
- [ERP_20261228_需求整理.md](sa-document/ERP_20261228_需求整理.md)：需求來源追蹤及待確認問題。
