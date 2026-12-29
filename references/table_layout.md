# ERP 共用 Table Layout（採購範例）

- 版本：v1.0。
- 性質：依 [採購單維護需求](../requirements/erp/採購單維護作業需求_20261228.md) 設計的示範資料結構，**不是實際 ERP 資料庫，也不是使用者已確認的正式設計**。
- 用途：供需求分析與結構化演練，讓不同功能使用同一份資料表說明。
- 資料庫語法與型態：以 SQL Server 為例；本檔只有說明，沒有建立或修改任何資料庫。
- 本檔的表名、欄位、型態、代碼、預設值與計算方式均為示範設定。結構化規格引用時，須保留「示範設計」及版本，不標成真實系統已核實或使用者原文明確。
- 改接真實系統前，須依實際建表 SQL、共用查詢與負責人確認結果更新。

## 目錄

1. [功能與資料來源](#business-sources)
2. [資料表總覽](#table-summary)
3. [SupplierM：供應商主檔](#supplier-master)
4. [RequisitionM：請購單主檔](#requisition-master)
5. [PurchaseOrderM：採購單主檔](#purchase-order-master)
6. [PurchaseOrderD：採購單明細檔](#purchase-order-details)
7. [SystemCodeD：系統代碼檔](#system-codes)
8. [關聯與結構限制](#relationships)
9. [金額與查詢檢視表](#amount-and-summary-view)
10. [本次畫面會用到哪些資料](#screen-data)
11. [仍須確認的業務問題](#pending-questions)

<a id="business-sources"></a>

## 1. 功能與資料來源

| 使用者說的功能 | 對應的示範資料 | 用途 |
|---|---|---|
| S.供應商資料 | SupplierM | 廠商代碼、名稱及啟用狀態 |
| R.請購單作業 | RequisitionM | 請購單號及審核狀態，供轉單前查核 |
| A.採購單建立 | PurchaseOrderM、PurchaseOrderD | 建立採購單表頭及明細，產生既有單據與金額 |
| 採購單維護作業 | PurchaseOrderM、SupplierM、vw_PurchaseOrderSummary | 查詢、編輯表頭及批次核准；本頁不修改明細 |
| 共用單據狀態 | SystemCodeD | 採購單與請購單的狀態代碼及名稱 |

本次範例選擇從既有採購單讀取資料，不因維護需求提到前置功能，就另增加建立採購單或請購轉單畫面。

<a id="table-summary"></a>

## 2. 資料表總覽

| 英文名稱 | 中文名稱 | 主鍵 | 說明 |
|---|---|---|---|
| SupplierM | 供應商主檔 | SupplierCode | 保存廠商名稱及啟用狀態 |
| RequisitionM | 請購單主檔 | RequisitionNo | 本例只保留轉單查核需要的表頭資料 |
| PurchaseOrderM | 採購單主檔 | PurchaseOrderNo | 保存表頭、供應商、日期、狀態及核准紀錄 |
| PurchaseOrderD | 採購單明細檔 | PurchaseOrderNo + LineNo | 保存品項、數量、單價及明細金額 |
| SystemCodeD | 系統代碼檔 | CodeType + CodeValue | 各代碼類別內的值、名稱及順序 |

`PK` 是主鍵；`FK` 是外鍵。複合鍵須使用列出的全部欄位，不可只用其中一個。`NULL` 表示資料庫可保存空值，與畫面是否必填分開判斷。「無」表示未設定資料庫預設值，不代表空字串或零。

欄位長度是本例的資料庫儲存容量，不直接當成查詢文字框或編輯畫面的輸入上限；畫面限制仍須依需求及確認結果記錄。

<a id="supplier-master"></a>

## 3. SupplierM：供應商主檔

| 英文欄位 | 中文名稱 | 型態／長度 | 允許 NULL | 預設值 | 鍵值／說明 |
|---|---|---|---|---|---|
| SupplierCode | 供應商代碼 | VARCHAR(20) | 否 | 無 | PK；採購單保存及關聯使用的值 |
| SupplierName | 供應商名稱 | NVARCHAR(100) | 否 | 無 | 畫面顯示名稱，不當成關聯鍵 |
| IsActive | 是否啟用 | BIT | 否 | 1 | 1＝啟用，0＝停用 |

供應商選項取 `IsActive = 1` 的資料，顯示 SupplierName，選取值為 SupplierCode。停用不刪除主檔，以保留既有單據的關聯；原廠商停用後能否維護或儲存，仍須確認業務規則。

<a id="requisition-master"></a>

## 4. RequisitionM：請購單主檔

| 英文欄位 | 中文名稱 | 型態／長度 | 允許 NULL | 預設值 | 鍵值／說明 |
|---|---|---|---|---|---|
| RequisitionNo | 請購單號 | VARCHAR(20) | 否 | 無 | PK |
| RequisitionDate | 請購日期 | DATE | 否 | 無 | 來源單據日期 |
| StatusCodeType | 狀態代碼類別 | VARCHAR(30) | 否 | 'PR_STATUS' | 與 StatusCode 組成 FK；本例限定 PR_STATUS |
| StatusCode | 請購狀態 | VARCHAR(20) | 否 | 'DRAFT' | 與 StatusCodeType 一起對應 SystemCodeD |

示範轉單前，以狀態 `APPROVED` 表示已核准。主外鍵只能保證單號及代碼存在，不能保證請購單已核准；轉單作業仍須檢查當時的單據狀態。本例沒有請購明細或請購轉單程式。

<a id="purchase-order-master"></a>

## 5. PurchaseOrderM：採購單主檔

| 英文欄位 | 中文名稱 | 型態／長度 | 允許 NULL | 預設值 | 鍵值／說明 |
|---|---|---|---|---|---|
| PurchaseOrderNo | 採購單號 | VARCHAR(20) | 否 | 無 | PK；列表點選、儲存及核准使用的單據識別值 |
| SupplierCode | 供應商代碼 | VARCHAR(20) | 否 | 無 | FK → SupplierM.SupplierCode |
| PurchaseDate | 採購日期 | DATE | 否 | 無 | 既有單據帶入原日期；沒有設定資料庫「今天」預設 |
| ExpectedDeliveryDate | 預計交貨日 | DATE | 是 | NULL | 預計交貨日期 |
| RequisitionNo | 來源請購單號 | VARCHAR(20) | 是 | NULL | FK → RequisitionM.RequisitionNo；本例單張採購單最多對應一張來源請購單 |
| StatusCodeType | 狀態代碼類別 | VARCHAR(30) | 否 | 'PO_STATUS' | 與 StatusCode 組成 FK；本例限定 PO_STATUS |
| StatusCode | 採購單狀態 | VARCHAR(20) | 否 | 'DRAFT' | 與 StatusCodeType 一起對應 SystemCodeD |
| CurrencyCode | 幣別 | CHAR(3) | 否 | 'TWD' | 本例限定 TWD（新台幣），不設匯率或外幣流程 |
| Remark | 備註 | NVARCHAR(500) | 是 | NULL | 示範儲存容量為 500；不代表畫面允許輸入 500 字，也不將需求的「約兩百字」當成已確認上限 |
| ApprovedBy | 核准人員 | NVARCHAR(50) | 是 | NULL | 保存執行核准的登入人員識別值；身分及權限服務不在本例表結構內 |
| ApprovedAt | 核准時間 | DATETIME2(0) | 是 | NULL | 由後端寫入；實際時區政策待確認 |

示範儲存欄位為 SupplierCode、PurchaseDate、ExpectedDeliveryDate、Remark。維護頁不讓使用者直接編輯單號、狀態、幣別或核准紀錄；批次核准由對應操作更新 StatusCode、ApprovedBy、ApprovedAt。

採購總金額不在本表重複保存，統一由第 9 節的查詢檢視表提供。這是本例選定的技術方式，不代表真實 ERP 一定採用同一種方式。

<a id="purchase-order-details"></a>

## 6. PurchaseOrderD：採購單明細檔

| 英文欄位 | 中文名稱 | 型態／長度 | 允許 NULL | 預設值 | 鍵值／說明 |
|---|---|---|---|---|---|
| PurchaseOrderNo | 採購單號 | VARCHAR(20) | 否 | 無 | PK 第 1 欄；FK → PurchaseOrderM.PurchaseOrderNo |
| LineNo | 明細序號 | INT | 否 | 無 | PK 第 2 欄；大於 0，同張單內不得重複 |
| ItemName | 品項名稱 | NVARCHAR(100) | 否 | 無 | 本例直接保存名稱，不另建立品項主檔 |
| Quantity | 數量 | DECIMAL(18,3) | 否 | 無 | 本例大於 0 |
| UnitPrice | 單價 | DECIMAL(18,4) | 否 | 無 | 本例大於或等於 0，新台幣元 |
| LineAmount | 明細金額 | DECIMAL(18,2) | 否 | 不適用（計算欄位） | 依第 9 節公式計算並保存，不由維護頁手動修改 |

數量與單價由 A.採購單建立維護。本次採購單維護頁只讀取金額，不修改品項、數量、單價或明細序號。

<a id="system-codes"></a>

## 7. SystemCodeD：系統代碼檔

| 英文欄位 | 中文名稱 | 型態／長度 | 允許 NULL | 預設值 | 鍵值／說明 |
|---|---|---|---|---|---|
| CodeType | 代碼類別 | VARCHAR(30) | 否 | 無 | PK 第 1 欄，例如 PO_STATUS、PR_STATUS |
| CodeValue | 代碼值 | VARCHAR(20) | 否 | 無 | PK 第 2 欄，需搭配 CodeType 才唯一 |
| CodeName | 顯示名稱 | NVARCHAR(50) | 否 | 無 | 下拉選項及狀態顯示文字 |
| SortOrder | 顯示順序 | INT | 否 | 0 | 由小到大，數值相同時再依 CodeValue 排序 |
| IsActive | 是否啟用 | BIT | 否 | 1 | 1＝可作為目前選項；0＝停用 |

### 本例的單據狀態

下列四筆狀態分別套用在 PO_STATUS 與 PR_STATUS 兩個類別，共八筆代碼；各類別的 CodeValue 不單獨當成唯一鍵。

| CodeType | CodeValue | CodeName | SortOrder | IsActive |
|---|---|---|---|---|
| PO_STATUS | DRAFT | 草稿 | 10 | 1 |
| PO_STATUS | PENDING | 待審核 | 20 | 1 |
| PO_STATUS | APPROVED | 已核准 | 30 | 1 |
| PO_STATUS | VOID | 已作廢 | 40 | 1 |
| PR_STATUS | DRAFT | 草稿 | 10 | 1 |
| PR_STATUS | PENDING | 待審核 | 20 | 1 |
| PR_STATUS | APPROVED | 已核准 | 30 | 1 |
| PR_STATUS | VOID | 已作廢 | 40 | 1 |

「全部」是畫面的不篩選選項，不保存成單據狀態。顯示既有單據時，依類別與代碼取得名稱，不因代碼停用就讓舊單據消失；新選項只取 IsActive = 1。

共用查詢可以直接依 CodeType 查本表；本例不假設已有特定 Stored Procedure 或 API 名稱。

<a id="relationships"></a>

## 8. 關聯與結構限制

| 來源 | 對應目標 | 關聯條件 | 關係 |
|---|---|---|---|
| PurchaseOrderM.SupplierCode | SupplierM.SupplierCode | 相等 | 一個供應商可有多張採購單 |
| PurchaseOrderD.PurchaseOrderNo | PurchaseOrderM.PurchaseOrderNo | 相等 | 一張採購單可有多筆明細 |
| PurchaseOrderM.RequisitionNo | RequisitionM.RequisitionNo | 有值時相等 | 本例一張採購單最多一張來源請購單；未限制同請購單被多少張採購單引用 |
| PurchaseOrderM.(StatusCodeType, StatusCode) | SystemCodeD.(CodeType, CodeValue) | 兩欄同時相等 | 採購狀態類別限定 PO_STATUS |
| RequisitionM.(StatusCodeType, StatusCode) | SystemCodeD.(CodeType, CodeValue) | 兩欄同時相等 | 請購狀態類別限定 PR_STATUS |

資料表的主鍵、外鍵及本例限定值均是建表時應實作的限制描述，尚未實際部署。供應商是否啟用、請購是否已核准、誰可以修改或核准，仍要由操作規則檢查，不能只靠外鍵判斷。

<a id="amount-and-summary-view"></a>

## 9. 金額與查詢檢視表

### 本例採用的金額規則

| 項目 | 示範設定 |
|---|---|
| 明細金額 | LineAmount = CAST(ROUND(Quantity × UnitPrice, 2) AS DECIMAL(18,2))；SQL Server ROUND 的中點採遠離零方向取整 |
| 計算欄位 | LineAmount 為計算後保存的欄位（建表時可使用 PERSISTED 計算欄位），不能由維護頁任意輸入 |
| 採購總金額 | 依 PurchaseOrderNo 加總每筆 LineAmount，型態 DECIMAL(38,2)，不先加總未取整的乘積 |
| 超出容量 | 明細金額無法放入 DECIMAL(18,2) 時，不能靜默截斷或改成零，須回報錯誤 |
| 沒有明細 | 查詢總額回傳 0.00；是否允許沒有明細的單據保存，由建立功能另定 |
| 稅額與折扣 | 本例不另外計算稅額、折扣、費用及匯率；真實業務若有，須調整正式計算規則 |
| 顯示 | 新台幣元，千分位及小數兩位；此為示範顯示方式，不作為新版需求已確認格式 |

### vw_PurchaseOrderSummary：採購單查詢檢視表

本例定義供 A.採購單建立與採購單維護共用的資料庫 View。它不是另一張保存資料的表，也不是已部署的介面。

| 提供欄位 | 來源／型態 | 說明 |
|---|---|---|
| PurchaseOrderNo、SupplierCode、PurchaseDate、ExpectedDeliveryDate、RequisitionNo | PurchaseOrderM 同名欄位 | 單據識別及表頭資料 |
| StatusCodeType、StatusCode、CurrencyCode、Remark、ApprovedBy、ApprovedAt | PurchaseOrderM 同名欄位 | 狀態、幣別與維護資料 |
| SupplierName | SupplierM.SupplierName／NVARCHAR(100) | 依 SupplierCode 關聯；停用廠商仍可顯示目前名稱，不在 View 過濾；未另存歷史名稱快照 |
| TotalAmount | PurchaseOrderD.LineAmount 加總／DECIMAL(38,2) | 先依單號加總明細，再與主檔關聯；無明細以 0.00 補值 |

View 以 PurchaseOrderM 為主體，依外鍵關聯 SupplierM，再 LEFT JOIN 已依單號加總的明細結果，避免多筆明細讓主檔重複。View 每張採購單回傳一筆，不預先過濾單據狀態；查詢條件由使用端套用。

<a id="screen-data"></a>

## 10. 本次畫面會用到哪些資料

| 畫面項目 | 選項／顯示／查詢來源 | 寫入來源 |
|---|---|---|
| 採購單號 | vw_PurchaseOrderSummary.PurchaseOrderNo；依需求作部分單號查詢 | 維護頁不修改 |
| 供應商 | 選項：SupplierM 的啟用廠商；選取 SupplierCode、顯示 SupplierName；查詢比對 View.SupplierCode | PurchaseOrderM.SupplierCode |
| 採購日期 | View.PurchaseDate；查詢區間是否必填及邊界仍待確認 | PurchaseOrderM.PurchaseDate |
| 單據狀態 | 選項：SystemCodeD 的 PO_STATUS 啟用代碼；以 View.StatusCode 比對，依類別與代碼取得中文名稱 | 維護頁不直接修改；核准操作寫 PurchaseOrderM.StatusCode |
| 採購總金額 | View.TotalAmount，與同筆單據的建立功能共用計算來源 | 維護頁不修改 |
| 預計交貨日 | View.ExpectedDeliveryDate | PurchaseOrderM.ExpectedDeliveryDate |
| 備註 | View.Remark | PurchaseOrderM.Remark |
| 核准人員及時間 | 執行操作的人員與後端時間 | PurchaseOrderM.ApprovedBy、ApprovedAt |
| 列表勾選框 | 瀏覽器畫面選取狀態 | 不保存成資料表欄位 |

以上是本例的資料對照，不自動決定操作權限、後端交易或畫面錯誤處理。

<a id="pending-questions"></a>

## 11. 仍須確認的業務問題

- 日期查詢是否必填、可查多久，以及起迄是否含當天。
- 批次核准是否確定最多 20 筆；部分失敗如何處理，以及後端重檢方式。
- 備註的畫面上限是否確定為 200 字，超長時如何提示；本例的儲存容量不能代替此決策。
- 已核准、已作廢是否禁止儲存，以及各角色的資料範圍與具體權限。
- 既有單據供應商停用後，顯示、換廠商與保存的處理方式。
- 維護頁「採購日期預設今天」的適用情境；既有單據仍應帶原日期。
- 精確提示文字、失敗時保留哪些資料、取消是否保留結果，以及儲存成功後的查詢條件。
- 真實單據是否允許多張請購合併、幣別與金額規則是否與本示範相同。

本範例提供可練習對照的技術資料，不將上述問題變成已確認的業務規則，也不宣稱涵蓋完整 ERP。
