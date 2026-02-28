WITH risk_base AS (
    SELECT 
        *,
        (device_risk_score + ip_risk_score) / 2.0 AS combined_risk_idx
    FROM finance.synthetic_fraud_dataset 
),
final_metrics AS (
    SELECT 
        SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS total_fraud_amt,
        -- Menghitung Amount Fraud yang tertangkap di threshold 0.7
        SUM(CASE WHEN combined_risk_idx >= 0.7 AND is_fraud = 1 THEN amount ELSE 0 END) AS fraud_detected_at_07,
        -- Menghitung False Positive (Orang Jujur yang skornya tinggi)
        SUM(CASE WHEN combined_risk_idx >= 0.7 AND is_fraud = 0 THEN 1 ELSE 0 END) AS fp_count_at_07,
        SUM(CASE WHEN is_fraud = 0 THEN 1 ELSE 0 END) AS total_legit_pop
    FROM risk_base
)
SELECT 
    ROUND(total_fraud_amt::NUMERIC, 0) AS global_realized_loss,
    ROUND(fraud_detected_at_07::NUMERIC, 0) AS fraud_detected_at_07,
    ROUND((total_fraud_amt - fraud_detected_at_07)::NUMERIC, 0) AS non_flagged_loss,
    ROUND((fraud_detected_at_07 / NULLIF(total_fraud_amt, 0))::NUMERIC * 100, 2) AS preventable_loss_pct,
    '100% Detection / 0% Enforcement' AS detection_vs_execution,
    fp_count_at_07 AS false_positive_cases,
    ROUND((fp_count_at_07::NUMERIC / NULLIF(total_legit_pop, 0)) * 100, 4) AS proposed_fpr_pct
FROM final_metrics;