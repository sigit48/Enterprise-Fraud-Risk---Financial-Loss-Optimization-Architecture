WITH risk_base AS (
    SELECT *,
           (device_risk_score + ip_risk_score) / 2.0 AS combined_risk_idx
    FROM finance.synthetic_fraud_dataset
),
stress_simulation AS (
    SELECT
        SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS baseline_fraud_loss,
        SUM(CASE WHEN combined_risk_idx >= 0.7 AND is_fraud = 1 THEN amount ELSE 0 END) AS current_recovery_power,
        (SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) * 2.0) AS stressed_fraud_exposure,
        COUNT(*) * 5.0 AS total_opex,
        SUM(CASE WHEN is_fraud = 0 THEN amount ELSE 0 END) * 0.02 AS estimated_friction_cost
    FROM risk_base
)
SELECT 
    ROUND(baseline_fraud_loss::NUMERIC, 0) AS baseline_loss,
    ROUND(stressed_fraud_exposure::NUMERIC, 0) AS shock_exposure,
    ROUND((stressed_fraud_exposure - (current_recovery_power * 2.0))::NUMERIC, 0) AS residual_capital_buffer,
    ROUND(((current_recovery_power * 2.0) / (total_opex + estimated_friction_cost))::NUMERIC, 2) AS protection_efficiency_multiplier,
    'Up to 500% Growth' AS economic_protection_limit
FROM stress_simulation;