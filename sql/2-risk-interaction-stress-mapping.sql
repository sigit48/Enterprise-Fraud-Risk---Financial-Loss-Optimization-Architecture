WITH risk_segmentation AS (
	SELECT 
	CASE 
		WHEN device_risk_score >= 0.7 THEN '01_Critical_Device'
		WHEN device_risk_score >= 0.4 THEN '02_Elevated_Device'
		ELSE '03_Low_Device'
	END AS device_tier,
	CASE 
		WHEN ip_risk_score >= 0.7 THEN '01_Critical_IP'
		WHEN ip_risk_score >= 0.4 THEN '02_Elevated_IP'
		ELSE '03_Low_IP'
	END AS ip_tier,
	CASE 
		WHEN amount >= 1000 THEN '01_High_Ticket'
		WHEN amount >= 300 THEN '02_Mid_Ticket'
		ELSE '03_Low_Ticket'
	END AS exposure_ticket,
	COUNT(*) AS total_tx,
	SUM(is_fraud) AS fraud_count,
	SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END ) AS fraud_loss_amt
FROM finance.synthetic_fraud_dataset 
GROUP BY device_tier, ip_tier, exposure_ticket		
),
global_loss AS (
	SELECT SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS total_global_loss
FROM finance.synthetic_fraud_dataset
)

SELECT 
	device_tier,
	ip_tier,
	exposure_ticket,
	total_tx,
	fraud_count,
	ROUND((fraud_count::NUMERIC / NULLIF (total_tx, 0)) * 100, 2) AS incident_rate_pct,
	ROUND(fraud_loss_amt::NUMERIC, 0) AS segment_loss_amt,
	ROUND((fraud_loss_amt::NUMERIC / NULLIF ((SELECT total_global_loss FROM global_loss), 0)::NUMERIC ) * 100, 2) AS loss_concentration_idx,
	CASE 
		WHEN device_tier = '03_Low_Device' AND ip_tier = '03_Low_IP' AND (fraud_count::NUMERIC /NULLIF (total_tx, 0)) > 0.1 THEN 'DETECTION_BLINDSPOT'
		WHEN fraud_count > 0 THEN 'PREDICTED_RISK'
		ELSE 'SAFE ZONE'
	END AS diagnsotic_flag
FROM risk_segmentation
WHERE total_tx > 5
ORDER BY segment_loss_amt DESC;
	