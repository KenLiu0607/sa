/*=============================================================================
  範例名稱：多層級財務合併報表查詢（去識別化作品集範例）
  說明：
    1. 透過遞迴 CTE 動態建構「總表 → 事業部 → 區域 → 單一實體」樹狀組織層級。
    2. 依層級設定判斷資料來源（調整前／調整後／合併金額），並於同條件先加總再換匯。
    3. 支援明細科目、動態加總科目（起訖區間＋納入／排除清單）及特殊統計科目。
    4. 計算各層級之「本月金額」與「本年累計金額」（含跨年 12 月歸零處理）。
=============================================================================*/

BEGIN TRAN;

	USE [DemoFinanceDB];
	GO

	DECLARE
		@PeriodYM           varchar(6)    = '202401', -- 資料年月 (YYYYMM)
		@ReportType         nvarchar(100) = 'IS',     -- 報表類型 (IS: 損益表 / BS: 資產負債表)
		@AccountLayoutType  varchar(10)   = 'TYPE2',  -- 報表科目版型 (TYPE1 / TYPE2)
		@ReportCurrency     varchar(10)   = 'TWD',    -- 報表表達幣別
		@LayerKey           varchar(100)  = '1',      -- 查詢層級 Key
		@LayerTitle         nvarchar(max) = '',       -- 報表標題
		@UserId             varchar(100)  = '',       -- 查詢人員
		@LanguageCode       varchar(10)   = 'ZH-TW',  -- 語系代碼
		@SpecialAcctCode    varchar(15)   = '9999';   -- 特定統計科目範例代碼

	DECLARE
		@ConcatStr          varchar(2)    = '-', -- Title 連接符號
		@PrePeriodYM        varchar(6)    = CONVERT(CHAR(6), DATEADD(MONTH, -1, CAST(CONCAT(@PeriodYM, '01') AS DATE)), 112), -- 上個月
		@PrePrePeriodYM     varchar(6)    = CONVERT(CHAR(6), DATEADD(MONTH, -2, CAST(CONCAT(@PeriodYM, '01') AS DATE)), 112), -- 上上個月
		@LayerStr           varchar(100)  = '',
		@ReportId           int           = 0;

	-- 從 @LayerKey 取得報表主檔編號 @ReportId
	SET @LayerStr = IIF(CHARINDEX('-', @LayerKey) > 0, LEFT(@LayerKey, CHARINDEX('-', @LayerKey) - 1), @LayerKey);
	SET @ReportId = IIF(ISNUMERIC(@LayerStr) = 1, @LayerStr, @ReportId);

	DECLARE
		@PrePeriodIsYearEnd    varchar(1) = IIF(RIGHT(@PrePeriodYM, 2) = '12', 'Y', 'N'),    -- 上個月是否為年底
		@PrePrePeriodIsYearEnd varchar(1) = IIF(RIGHT(@PrePrePeriodYM, 2) = '12', 'Y', 'N'); -- 上上個月是否為年底

	-- 暫存表：報表層級樹狀結構
	DECLARE @TempTree TABLE
	(
		ParentKey      varchar(100),    -- 上層鍵值
		Layer          int,             -- 階層層級 (0:上層, 1:本層, 2:下層)
		LayerKey       varchar(100),    -- 階層鍵值
		LayerTitle     nvarchar(max),   -- 階層標題
		LayerName      nvarchar(max),   -- 階層名稱
		LayerSeq       varchar(10),     -- 階層排序序號
		LayerCurr      varchar(10),     -- 階層表達幣別
		LocalCurr      varchar(10),     -- 本層表達幣別
		IsSingleEntity bit,             -- 是否本身為單一實體
		NodeType       varchar(1),      -- 報表節點類型 (S:總表, C:事業部, D:區域)
		PRIMARY KEY (Layer, LayerKey)
	);

	-- 暫存表：報表各層級科目金額
	DECLARE @TempAcctAmt TABLE
	(
		AcctGroup      varchar(10),     -- 科目群組 (D:明細, S:加總, SP:特殊)
		Layer          int,             -- 階層層級
		LayerKey       varchar(100),    -- 階層鍵值
		AcctCode       varchar(15),     -- 會計科目代號
		PeriodYM       varchar(6),      -- 年月份 (YYYYMM)
		LayerAmt       decimal(25, 6),  -- 階層表達幣金額
		LocalAmt       decimal(25, 6),  -- 本層表達幣金額
		PRIMARY KEY (AcctGroup, Layer, LayerKey, AcctCode, PeriodYM)
	);

	-- 1. 建構組織層級樹狀結構（上層 / 本層 / 下層）
	;WITH tbBase AS -- 層級基礎結構
	(
		-- *總表*
		SELECT
			''                              AS ParentKey,
			CONCAT(RC.ReportId, '')         AS LayerKey,
			RC.ReportName                   AS LayerTitle,
			RC.ReportName                   AS LayerName,
			'000'                           AS LayerSeq,
			RC.Curr                         AS UseCurr,
			RC.Curr                         AS LayerCurr,
			CAST(0 AS bit)                  AS IsSingleEntity,
			'S'                             AS NodeType -- S:總表, C:事業部, D:區域
		FROM FIN.RptConfig AS RC WITH (NOLOCK)
		WHERE RC.ReportId = @ReportId

		UNION ALL

		-- *事業部及區域*
		SELECT
			IIF(RN.ParentOrgCode = '', CONCAT(RN.ReportId, ''), CONCAT(RN.ReportId, '-', RN.ParentOrgCode)) AS ParentKey,
			IIF(RN.ParentOrgCode = '', CONCAT(RN.ReportId, '-', RN.OrgCode), CONCAT(RN.ReportId, '-', RN.FullOrgCode)) AS LayerKey,
			RN.OrgName                                                              AS LayerTitle,
			IIF(RN.IsSingleEntity = 1, ENT.EntityShortName, RN.OrgName)             AS LayerName,
			RN.Seq                                                                  AS LayerSeq,
			IIF(RN.IsSingleEntity = 1, ENT.FunctionalCurr, RN.OrgCurr)              AS UseCurr,  -- 本身為單一實體時用實體幣別，否則用組織表達幣別
			RN.OrgCurr                                                              AS LayerCurr,
			RN.IsSingleEntity,
			RN.NodeType
		FROM FIN.RptOrgNode AS RN WITH (NOLOCK)
			LEFT JOIN FIN.RptOrgEntity AS RE WITH (NOLOCK)
				ON RE.ReportId = RN.ReportId
				AND RE.FullOrgCode = RN.FullOrgCode
				AND RN.IsSingleEntity = 1
			LEFT JOIN FIN.ufn_GetEntityByPeriod(@PeriodYM) AS ENT
				ON ENT.EntityId = RE.EntityId
		WHERE RN.ReportId = @ReportId

		UNION ALL

		-- *區域組成實體*
		SELECT
			CONCAT(RE.ReportId, '-', RE.FullOrgCode)                                AS ParentKey,
			CONCAT(RE.ReportId, '-', RE.FullOrgCode, '-', RE.EntityId)              AS LayerKey,
			ENT.EntityShortName                                                     AS LayerTitle,
			ENT.EntityShortName                                                     AS LayerName,
			CONCAT(ROW_NUMBER() OVER (ORDER BY RE.ReportId), '')                    AS LayerSeq,
			ENT.FunctionalCurr                                                      AS UseCurr,
			ENT.FunctionalCurr                                                      AS LayerCurr,
			CAST(1 AS bit)                                                          AS IsSingleEntity,
			''                                                                      AS NodeType
		FROM (
			SELECT *
			FROM FIN.RptOrgNode WITH (NOLOCK)
			WHERE NodeType = 'D' OR IsSingleEntity = 1
		) AS RN
			LEFT JOIN FIN.RptOrgEntity AS RE WITH (NOLOCK)
				ON RE.ReportId = RN.ReportId
				AND RE.FullOrgCode = RN.FullOrgCode
			LEFT JOIN FIN.ufn_GetEntityByPeriod(@PeriodYM) AS ENT
				ON ENT.EntityId = RE.EntityId
		WHERE RN.ReportId = @ReportId
	),
	tbGlobal AS -- 遞迴展開所有層級並組出完整報表 Title
	(
		SELECT
			M.ParentKey,
			1                               AS GlobalLayer,
			M.LayerKey,
			CONVERT(nvarchar(max), M.LayerTitle) AS LayerTitle,
			M.LayerName,
			M.LayerSeq,
			M.UseCurr,
			M.LayerCurr,
			M.IsSingleEntity,
			M.NodeType
		FROM tbBase AS M
		WHERE M.LayerKey = CONCAT(@ReportId, '')

		UNION ALL

		SELECT
			M.ParentKey,
			R.GlobalLayer + 1               AS GlobalLayer,
			M.LayerKey,
			CONCAT(R.LayerTitle, @ConcatStr, M.LayerTitle, '') AS LayerTitle,
			M.LayerName,
			M.LayerSeq,
			M.UseCurr,
			M.LayerCurr,
			M.IsSingleEntity,
			M.NodeType
		FROM tbBase AS M
			INNER JOIN tbGlobal AS R
				ON R.LayerKey = M.ParentKey
	),
	tbLocal AS -- 找出從本層開始往下一層的節點，並決定明細表達幣別
	(
		-- 第 1 層（本層）：階層表達幣 = 本層表達幣
		SELECT
			M.ParentKey,
			1                               AS Layer,
			M.LayerKey,
			M.LayerTitle,
			M.LayerName,
			M.LayerSeq,
			M.LayerCurr,
			M.LayerCurr                     AS LocalCurr,
			M.IsSingleEntity,
			M.NodeType
		FROM tbGlobal AS M
		WHERE M.LayerKey = @LayerKey

		UNION ALL

		-- 第 2 層（下層）：本身為單一實體時使用實體幣別，其餘使用本層表達幣別
		SELECT
			M.ParentKey,
			R.Layer + 1                     AS Layer,
			M.LayerKey,
			M.LayerTitle,
			M.LayerName,
			M.LayerSeq,
			IIF(M.IsSingleEntity = 1, M.UseCurr, R.LocalCurr) AS LayerCurr,
			R.LocalCurr,
			M.IsSingleEntity,
			M.NodeType
		FROM tbGlobal AS M
			INNER JOIN tbLocal AS R
				ON R.LayerKey = M.ParentKey
				AND R.Layer < 2
	),
	tbTree AS -- 組合報表所需層級（0:上層、1:本層、2:下層）
	(
		SELECT
			G.ParentKey,
			0                               AS Layer,
			G.LayerKey,
			G.LayerTitle,
			G.LayerName,
			G.LayerSeq,
			G.LayerCurr,
			M.LocalCurr,
			G.IsSingleEntity,
			G.NodeType
		FROM tbLocal AS M
			INNER JOIN tbGlobal AS G
				ON IIF(M.ParentKey = '', CONCAT(@ReportId, ''), M.ParentKey) = G.LayerKey
		WHERE M.Layer = 1

		UNION ALL

		SELECT M.*
		FROM tbLocal AS M
	)
	INSERT INTO @TempTree
	SELECT * FROM tbTree;

	-- 2. 對應各層級所屬實體、依規則匯率換算，並展開明細與加總科目金額
	;WITH tbEntityBase AS -- 實體金額來源 (S:調整前, E:調整後, M:合併金額)
	(
		SELECT
			A.*,
			ENT.OrgLevelCode,
			ENT.FunctionalCurr              AS EntityCurr,
			CASE
				WHEN A.IsConsolidated = 'N' AND A.IsCheck = 'N' THEN 'S' -- 調整前
				WHEN A.IsConsolidated = 'N' AND A.IsCheck = 'Y' THEN 'E' -- 調整後
				ELSE 'M'                                                 -- 合併金額
			END AS AmtKey
		FROM (
			SELECT
				M.*,
				COALESCE(CR1.EntityId, CR2.EntityId, RE.EntityId)       AS EntityId,
				COALESCE(CR1.IsConsolidated, CR2.IsConsolidated, 'N')   AS IsConsolidated,
				IIF(CR1.EntityId IS NOT NULL OR CR2.EntityId IS NOT NULL, 'Y', 'N') AS IsCheck
			FROM @TempTree AS M
				-- 本層：實體來源對應報表合併合計規則
				LEFT JOIN FIN.RptConsolidationRule AS CR1 WITH (NOLOCK)
					ON CR1.ReportId = @ReportId
					AND M.Layer = 1
					AND (CONCAT(CR1.ReportId, '-', CR1.FullOrgCode) = M.LayerKey OR CR1.FullOrgCode = M.ParentKey)
				-- 下層非單一實體：實體來源對應報表合併合計規則
				LEFT JOIN FIN.RptConsolidationRule AS CR2 WITH (NOLOCK)
					ON CR2.ReportId = @ReportId
					AND M.Layer = 2
					AND CONCAT(CR2.ReportId, '-', CR2.FullOrgCode) = M.LayerKey
					AND M.IsSingleEntity = 0
					AND M.NodeType <> ''
				-- 下層為單一實體：實體來源對應組成實體明細
				LEFT JOIN FIN.RptOrgEntity AS RE WITH (NOLOCK)
					ON RE.ReportId = @ReportId
					AND M.Layer = 2
					AND (
						CONCAT(RE.ReportId, '-', RE.FullOrgCode) = M.LayerKey
						OR CONCAT(RE.ReportId, '-', RE.FullOrgCode, '-', RE.EntityId) = M.LayerKey
					)
					AND (M.IsSingleEntity = 1 OR M.NodeType = '')
		) AS A
			LEFT JOIN FIN.ufn_GetEntityByPeriod(@PeriodYM) AS ENT
				ON ENT.EntityId = A.EntityId
	),
	tbEntity AS -- 0:上層沿用 1:本層之實體合計設定
	(
		SELECT
			M.*,
			C.EntityId,
			C.IsConsolidated,
			C.IsCheck,
			C.OrgLevelCode,
			C.EntityCurr,
			C.AmtKey
		FROM @TempTree AS M
			INNER JOIN tbEntityBase AS C
				ON (C.ParentKey = '' OR C.ParentKey = M.LayerKey)
				AND C.Layer = 1
		WHERE M.Layer = 0

		UNION ALL

		SELECT M.*
		FROM tbEntityBase AS M
		WHERE M.Layer > 0
	),
	tbBalanceBase AS -- 相同條件先加總再換匯，避免產生小數點誤差
	(
		SELECT
			G.Layer,
			G.LayerKey,
			G.LayerCurr,
			G.LocalCurr,
			G.EntityCurr,
			G.PeriodYM,
			G.AcctCode,
			G.NormalBalance,
			G.AcctType,
			SUM(G.UseAmt)                   AS UseAmt
		FROM (
			-- 調整前與調整後餘額
			SELECT
				M.Layer,
				M.LayerKey,
				M.LayerCurr,
				M.LocalCurr,
				M.EntityCurr,
				TB.PeriodYM,
				TB.MainAcctCode             AS AcctCode,
				TB.NormalBalance,
				TB.AcctType,
				CASE M.AmtKey
					WHEN 'S' THEN TB.UnadjustedBalance
					WHEN 'E' THEN TB.AdjustedBalance
					ELSE 0
				END AS UseAmt
			FROM tbEntity AS M
				INNER JOIN FIN.EntityTrialBalance AS TB WITH (NOLOCK)
					ON TB.EntityId = M.EntityId
			WHERE TB.PeriodYM IN (@PrePrePeriodYM, @PrePeriodYM, @PeriodYM)
				AND (TB.AcctType = '1' OR TB.MainAcctCode = @SpecialAcctCode)
				AND M.AmtKey IN ('S', 'E')

			UNION ALL

			-- 合併後餘額
			SELECT
				M.Layer,
				M.LayerKey,
				M.LayerCurr,
				M.LocalCurr,
				M.EntityCurr,
				CB.PeriodYM,
				CB.AcctCode,
				CB.NormalBalance,
				CB.AcctType,
				CB.ConsolidatedBalance      AS UseAmt
			FROM tbEntity AS M
				INNER JOIN FIN.ConsolidatedTrialBalance AS CB WITH (NOLOCK)
					ON CB.EntityId = M.EntityId
			WHERE CB.PeriodYM IN (@PrePrePeriodYM, @PrePeriodYM, @PeriodYM)
				AND (CB.AcctType = '1' OR CB.AcctCode = @SpecialAcctCode)
				AND M.AmtKey = 'M'
		) AS G
		GROUP BY
			G.Layer,
			G.LayerKey,
			G.LayerCurr,
			G.LocalCurr,
			G.EntityCurr,
			G.PeriodYM,
			G.AcctCode,
			G.NormalBalance,
			G.AcctType
	),
	tbBalance AS -- 將各實體金額換算為階層表達幣與本層表達幣
	(
		SELECT
			M.Layer,
			M.LayerKey,
			M.PeriodYM,
			M.AcctCode,
			M.NormalBalance,
			M.AcctType,
			SUM(ISNULL(CASE R1.CalcOperator WHEN '/' THEN M.UseAmt / R1.AvgRate ELSE M.UseAmt * R1.AvgRate END, 0)) AS LayerAmt,
			SUM(ISNULL(CASE R2.CalcOperator WHEN '/' THEN M.UseAmt / R2.AvgRate ELSE M.UseAmt * R2.AvgRate END, 0)) AS LocalAmt
		FROM tbBalanceBase AS M
			LEFT JOIN FIN.ExchangeRate AS R1 WITH (NOLOCK)
				ON R1.PeriodYM = M.PeriodYM
				AND R1.FromCurr = M.EntityCurr
				AND R1.ToCurr = M.LayerCurr
			LEFT JOIN FIN.ExchangeRate AS R2 WITH (NOLOCK)
				ON R2.PeriodYM = M.PeriodYM
				AND R2.FromCurr = M.EntityCurr
				AND R2.ToCurr = M.LocalCurr
		GROUP BY
			M.Layer,
			M.LayerKey,
			M.PeriodYM,
			M.AcctCode,
			M.NormalBalance,
			M.AcctType
	),
	tbAccount AS -- 報表所有科目設定
	(
		SELECT
			AC.AcctCode,
			AC.AcctType,
			AC.NormalBalance,
			AC.StartAcctCode,
			AC.EndAcctCode,
			AC.ExcludeAcctList,
			AC.IncludeAcctList
		FROM FIN.RptAccountConfig AS AC WITH (NOLOCK)
		WHERE AC.ReportType = @ReportType
			AND AC.AccountLayoutType = @AccountLayoutType
	),
	tbAcctAmt AS -- 依借貸方向計算各科目金額 (D:明細科目, S:加總科目, SP:特殊統計科目)
	(
		-- 報表明細科目金額
		SELECT
			'D'                             AS AcctGroup,
			M.Layer,
			M.LayerKey,
			AC.AcctCode,
			AC.AcctType,
			B.PeriodYM,
			B.LayerAmt * IIF(AC.NormalBalance = B.NormalBalance, 1, -1) AS LayerAmt,
			B.LocalAmt * IIF(AC.NormalBalance = B.NormalBalance, 1, -1) AS LocalAmt
		FROM @TempTree AS M
			CROSS JOIN tbAccount AS AC
			INNER JOIN tbBalance AS B
				ON B.Layer = M.Layer
				AND B.LayerKey = M.LayerKey
				AND B.AcctCode = AC.AcctCode
				AND B.AcctType = AC.AcctType -- 僅比對符合類型的明細科目
		WHERE AC.AcctType = '1'

		UNION ALL

		-- 報表加總科目金額（依起訖區間 + 納入/排除清單）
		SELECT
			'S'                             AS AcctGroup,
			M.Layer,
			M.LayerKey,
			AC.AcctCode,
			AC.AcctType,
			B.PeriodYM,
			B.LayerAmt,
			B.LocalAmt
		FROM @TempTree AS M
			CROSS JOIN tbAccount AS AC
			CROSS APPLY (
				SELECT
					SubB.PeriodYM,
					SubB.LayerAmt * IIF(AC.NormalBalance = SubB.NormalBalance, 1, -1) AS LayerAmt,
					SubB.LocalAmt * IIF(AC.NormalBalance = SubB.NormalBalance, 1, -1) AS LocalAmt
				FROM tbBalance AS SubB
				WHERE SubB.AcctType = '1'
					AND SubB.Layer = M.Layer
					AND SubB.LayerKey = M.LayerKey
					AND (
						SubB.AcctCode BETWEEN AC.StartAcctCode AND AC.EndAcctCode
						OR SubB.AcctCode IN (SELECT LTRIM(RTRIM([value])) FROM STRING_SPLIT(AC.IncludeAcctList, ','))
					)
					AND SubB.AcctCode NOT IN (SELECT LTRIM(RTRIM([value])) FROM STRING_SPLIT(AC.ExcludeAcctList, ','))
			) AS B
		WHERE AC.AcctType = '2'

		UNION ALL

		-- 特定統計科目（實績數與累積數）金額
		SELECT
			'SP'                            AS AcctGroup,
			M.Layer,
			M.LayerKey,
			AC.AcctCode,
			AC.AcctType,
			B.PeriodYM,
			B.LayerAmt * IIF(AC.NormalBalance = B.NormalBalance, 1, -1) AS LayerAmt,
			B.LocalAmt * IIF(AC.NormalBalance = B.NormalBalance, 1, -1) AS LocalAmt
		FROM @TempTree AS M
			CROSS JOIN tbAccount AS AC
			INNER JOIN tbBalance AS B
				ON B.Layer = M.Layer
				AND B.LayerKey = M.LayerKey
				AND B.AcctCode = AC.AcctCode
		WHERE AC.AcctCode = @SpecialAcctCode
	)
	INSERT INTO @TempAcctAmt
	SELECT
		M.AcctGroup,
		M.Layer,
		M.LayerKey,
		M.AcctCode,
		M.PeriodYM,
		SUM(M.LayerAmt),
		SUM(M.LocalAmt)
	FROM tbAcctAmt AS M
	GROUP BY
		M.AcctGroup,
		M.Layer,
		M.LayerKey,
		M.AcctCode,
		M.PeriodYM;

	-- 3. 彙整本月實績與本年累計，輸出最終報表結果
	;WITH tbRptMonth AS -- 各層級本月金額（上月為年底 12 月時不扣除上月累計）
	(
		SELECT
			A.Layer,
			A.LayerKey,
			A.AcctKey,
			SUM(A.LayerAmt)                 AS LayerAmt,
			SUM(A.LocalAmt)                 AS LocalAmt
		FROM (
			SELECT
				M.Layer,
				M.LayerKey,
				M.AcctCode                  AS AcctKey,
				IIF(@PrePeriodYM = M.PeriodYM AND @PrePeriodIsYearEnd = 'Y', 0, M.LayerAmt * IIF(@PrePeriodYM = M.PeriodYM, -1, 1)) AS LayerAmt,
				IIF(@PrePeriodYM = M.PeriodYM AND @PrePeriodIsYearEnd = 'Y', 0, M.LocalAmt * IIF(@PrePeriodYM = M.PeriodYM, -1, 1)) AS LocalAmt
			FROM @TempAcctAmt AS M
			WHERE M.AcctGroup IN ('D', 'S')
				AND M.PeriodYM IN (@PrePeriodYM, @PeriodYM)

			UNION ALL

			SELECT
				M.Layer,
				M.LayerKey,
				N'上月實績數'                AS AcctKey,
				IIF(@PrePrePeriodYM = M.PeriodYM AND @PrePrePeriodIsYearEnd = 'Y', 0, M.LayerAmt * IIF(@PrePrePeriodYM = M.PeriodYM, -1, 1)) AS LayerAmt,
				IIF(@PrePrePeriodYM = M.PeriodYM AND @PrePrePeriodIsYearEnd = 'Y', 0, M.LocalAmt * IIF(@PrePrePeriodYM = M.PeriodYM, -1, 1)) AS LocalAmt
			FROM @TempAcctAmt AS M
			WHERE M.AcctGroup = 'SP'
				AND M.PeriodYM IN (@PrePrePeriodYM, @PrePeriodYM)

			UNION ALL

			SELECT
				M.Layer,
				M.LayerKey,
				N'本年累積數'                AS AcctKey,
				M.LayerAmt,
				M.LocalAmt
			FROM @TempAcctAmt AS M
			WHERE M.AcctGroup = 'SP'
				AND M.PeriodYM = @PeriodYM
		) AS A
		GROUP BY
			A.Layer,
			A.LayerKey,
			A.AcctKey
	),
	tbRptYear AS -- 本層與上層之本年累計金額
	(
		SELECT
			A.Layer,
			A.LayerKey,
			A.AcctKey,
			SUM(A.LayerAmt)                 AS LayerAmt,
			SUM(A.LocalAmt)                 AS LocalAmt
		FROM (
			SELECT
				M.Layer,
				M.LayerKey,
				M.AcctCode                  AS AcctKey,
				M.LayerAmt,
				M.LocalAmt
			FROM @TempAcctAmt AS M
			WHERE M.AcctGroup IN ('D', 'S')
				AND M.PeriodYM = @PeriodYM
				AND M.Layer < 2

			UNION ALL

			SELECT
				M.Layer,
				M.LayerKey,
				N'上月實績數'                AS AcctKey,
				M.LayerAmt,
				M.LocalAmt
			FROM @TempAcctAmt AS M
			WHERE M.AcctGroup = 'SP'
				AND M.PeriodYM = @PrePeriodYM
				AND M.Layer < 2

			UNION ALL

			SELECT
				M.Layer,
				M.LayerKey,
				N'本年累積數'                AS AcctKey,
				M.LayerAmt,
				M.LocalAmt
			FROM @TempAcctAmt AS M
			WHERE M.AcctGroup = 'SP'
				AND M.PeriodYM = @PeriodYM
				AND M.Layer < 2
		) AS A
		GROUP BY
			A.Layer,
			A.LayerKey,
			A.AcctKey
	),
	tbRptAcct AS -- 報表輸出科目清單
	(
		SELECT AC.AcctCode AS AcctKey
		FROM FIN.RptAccountConfig AS AC WITH (NOLOCK)
		WHERE AC.ReportType = @ReportType
			AND AC.AccountLayoutType = @AccountLayoutType

		UNION ALL
		SELECT N'上月實績數'

		UNION ALL
		SELECT N'本年累積數'
	)
	SELECT
		(SELECT TOP 1 IIF(Sub.LayerKey = @LayerKey, 'Y', 'N') FROM @TempTree AS Sub WHERE Sub.Layer = 0) AS IsUpperLayer,
		(SELECT TOP 1 Sub.LayerCurr FROM @TempTree AS Sub WHERE Sub.Layer = 0)                           AS UpperCurr,       -- 上層表達幣
		M.ParentKey,                                                                                                         -- 上層 Key
		M.Layer,                                                                                                             -- 層級
		M.LayerKey,                                                                                                          -- 本層 Key
		M.LayerTitle,                                                                                                        -- 報表 Title
		M.LayerName,                                                                                                         -- 報表欄位名稱
		M.LayerSeq,                                                                                                          -- 欄位序號
		M.LayerCurr,                                                                                                         -- 欄位表達幣
		M.LocalCurr,                                                                                                         -- 本層表達幣
		A.AcctKey,                                                                                                           -- 科目 Key
		AC.AcctCode,                                                                                                         -- 科目代號
		CASE A.AcctKey
			WHEN N'上月實績數' THEN '9999999'
			WHEN N'本年累積數' THEN '99999999'
			ELSE AC.Seq
		END                                                                                              AS AcctSeq,         -- 科目序號
		IIF(AC.AcctName IS NULL, A.AcctKey, AC.AcctName)                                                 AS AcctName,        -- 科目名稱
		AC.AcctType,                                                                                                         -- 科目類型
		AC.NormalBalance,                                                                                                    -- 科目借貸別
		AC.StartAcctCode,                                                                                                    -- 加總科目起
		AC.EndAcctCode,                                                                                                      -- 加總科目迄
		AC.ExcludeAcctList,                                                                                                  -- 排除科目
		AC.IncludeAcctList,                                                                                                  -- 納入科目
		IIF(M.Layer = 2, ISNULL(MO.LayerAmt, 0), 0)                                                      AS LowerMonthAmt,   -- 下層科目金額
		IIF(M.Layer = 2, ISNULL(MO.LocalAmt, 0), 0)                                                      AS LowerTotalAmt,   -- 下層科目金額（本層表達幣）
		IIF(M.Layer = 1, ISNULL(MO.LayerAmt, 0), 0)                                                      AS LocalMonthAmt,   -- 本層本月合計
		IIF(M.Layer = 1, ISNULL(YE.LayerAmt, 0), 0)                                                      AS LocalYearAmt,    -- 本層本年累計
		IIF(M.Layer = 0, ISNULL(MO.LayerAmt, 0), 0)                                                      AS UpperMonthAmt,   -- 上層本月合計
		IIF(M.Layer = 0, ISNULL(YE.LayerAmt, 0), 0)                                                      AS UpperYearAmt     -- 上層本年累計
	FROM @TempTree AS M
		CROSS JOIN tbRptAcct AS A
		LEFT JOIN tbRptMonth AS MO
			ON MO.Layer = M.Layer
			AND MO.LayerKey = M.LayerKey
			AND MO.AcctKey = A.AcctKey
		LEFT JOIN tbRptYear AS YE
			ON YE.Layer = M.Layer
			AND YE.LayerKey = M.LayerKey
			AND YE.AcctKey = A.AcctKey
		LEFT JOIN FIN.RptAccountConfig AS AC WITH (NOLOCK)
			ON AC.AcctCode = A.AcctKey
			AND AC.ReportType = @ReportType
			AND AC.AccountLayoutType = @AccountLayoutType;

ROLLBACK TRAN;
