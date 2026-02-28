WITH risk_score_base AS (
	SELECT 
		*,
		(device_risk_score + ip_risk_score) / 2.0 AS combined_risk_idx
	FROM finance.synthetic_fraud_dataset 
),
treshold_analysis AS (
	SELECT 
		CASE 
			WHEN combined_risk_idx >= 0.9 THEN 'Tier 1: Ultra-High (>=0.9)'
			WHEN combined_risk_idx >= 0.8 THEN 'Tier 2: High (0.8-0.9)'
			WHEN combined_risk_idx >= 0.7 THEN 'Tier 3: Elevated (0.7-0.8)'
			WHEN combined_risk_idx >= 0.6 THEN 'Tier 4: Moderate (0.6-0.7)'
			ELSE 'Tier 5: Baseline (<0.6)'
		END AS risk_treshold_bucket,
		COUNT(*) AS total_volume,
		SUM(is_fraud) AS caught_fraud_count,
		SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS caught_fraud_loss
	FROM risk_score_base
	GROUP BY risk_treshold_bucket 
),

global_total AS (
	SELECT 
		SUM(is_fraud) AS total_fraud_qty,
		SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS total_fraud_amt
	FROM finance.synthetic_fraud_dataset
)

SELECT 
	risk_treshold_bucket,
	total_volume,
	caught_fraud_count,
	ROUND((caught_fraud_count::NUMERIC / NULLIF (total_volume, 0)) * 100, 2) AS precision_rate_pct,
	ROUND(caught_fraud_loss::NUMERIC, 0) AS segment_loss_amt,
	ROUND((caught_fraud_loss::NUMERIC / NULLIF ((SELECT total_fraud_amt FROM global_total), 0)::NUMERIC) * 100, 2) AS capture_efficiency_idx
FROM treshold_analysis
ORDER BY risk_treshold_bucket ASC;