WITH global_metrics AS (
	SELECT 
		SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS global_fraud_loss,
		COUNT(*) AS global_volume
	FROM finance.synthetic_fraud_dataset 
),
topology_base AS (
	SELECT 
		country,
		transaction_type,
		merchant_category,
		HOUR,
		SUM(is_fraud) AS fraud_count,
		COUNT(*) AS total_tx,
		SUM(amount) AS total_volume_amt,
		SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS segment_fraud_loss,
		AVG(device_risk_score) AS avg_device_risk,
		AVG(ip_risk_score) AS avg_ip_risk
	FROM finance.synthetic_fraud_dataset 
	GROUP BY 1, 2, 3, 4
)

SELECT 
	country,
	transaction_type,
	merchant_category,
	HOUR,
	total_tx AS volume_count,
	ROUND((fraud_count::NUMERIC / NULLIF(total_tx, 0)) * 100, 2) AS fraud_incident_rate_pct,
	ROUND(segment_fraud_loss::NUMERIC, 0) AS total_loss_amt,
	ROUND((segment_fraud_loss::NUMERIC  / NULLIF((SELECT global_fraud_loss FROM global_metrics), 0)::NUMERIC) * 100, 2) AS loss_consentration_idx,
	-- Memanggil kolom original agar muncul di Power BI
	ROUND(avg_device_risk::NUMERIC, 2) AS avg_device_risk,
	ROUND(avg_ip_risk::NUMERIC, 2) AS avg_ip_risk,
	-- Skor gabungan tetap ada
	ROUND(((avg_device_risk + avg_ip_risk) / 2)::NUMERIC, 2) AS systemic_risk_score,
	CASE 
		WHEN (segment_fraud_loss::NUMERIC / NULLIF ((SELECT global_fraud_loss FROM global_metrics), 0)::NUMERIC ) > 0.05 THEN 'CRITICAL ATTACK VECTOR'
		WHEN (segment_fraud_loss::NUMERIC / NULLIF ((SELECT global_fraud_loss FROM global_metrics), 0)::NUMERIC ) > 0.02 THEN 'HIGH EXPOSURE'
		ELSE 'MONITORING'
	END AS risk_tier
FROM topology_base
WHERE total_tx > 10
ORDER BY total_loss_amt DESC;