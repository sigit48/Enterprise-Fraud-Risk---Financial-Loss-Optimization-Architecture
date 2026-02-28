WITH risk_base AS (
	SELECT
		*,
		(device_risk_score + ip_risk_score) / 2.0 AS combined_risk_idx
	FROM finance.synthetic_fraud_dataset
),
cost_model AS (
	SELECT 
		CASE 
			WHEN combined_risk_idx >= 0.9 THEN 'Band 1: 0.9+'
			WHEN combined_risk_idx >= 0.8 THEN 'Band 2: 0.8-0.9'
			WHEN combined_risk_idx >= 0.7 THEN 'Band 3: 0.7-0.8'
			ELSE 'Band 4: Below 0.7'
		END AS risk_tier,
		COUNT(*) AS total_tx,
		SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS potential_saving,
		COUNT (*) * 5.0 AS estimated_control_cost,
		SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) * 0.02 AS estimated_friction_cost
	FROM risk_base 
	GROUP BY risk_tier 	
)
SELECT 
	risk_tier,
	total_tx,
	ROUND(potential_saving::NUMERIC, 0) AS gross_fraud_savings,
	ROUND(estimated_control_cost::NUMERIC, 0) AS operational_opex,
	ROUND(estimated_friction_cost::NUMERIC, 0) AS friction_opportunity_cost,
	ROUND((potential_saving - estimated_control_cost - estimated_friction_cost)::NUMERIC, 0) AS net_economic_benefit
FROM cost_model 
ORDER BY risk_tier ASC;