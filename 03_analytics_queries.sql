
SET search_path = dyson_cx;

WITH nps_base AS (
    SELECT
        COUNT(*)                                                          AS total_responses,
        SUM(CASE WHEN respondent_class = 'Promoter'  THEN 1 ELSE 0 END) AS promoters,
        SUM(CASE WHEN respondent_class = 'Detractor' THEN 1 ELSE 0 END) AS detractors,
        SUM(CASE WHEN respondent_class = 'Passive'   THEN 1 ELSE 0 END) AS passives
    FROM nps_surveys
    WHERE survey_date >= CURRENT_DATE - INTERVAL '12 months'
),
nps_calc AS (
    SELECT *,
        ROUND(100.0 * (promoters - detractors) / total_responses, 1) AS nps_score,
        ROUND(100.0 * promoters  / total_responses, 1)               AS promoter_pct,
        ROUND(100.0 * detractors / total_responses, 1)               AS detractor_pct,
        ROUND(100.0 * passives   / total_responses, 1)               AS passive_pct
    FROM nps_base
)
SELECT
    nps_score,
    promoter_pct,
    detractor_pct,
    passive_pct,
    total_responses,
    -- Wilson confidence interval (95%)
    ROUND(nps_score - 1.96 * SQRT(
        (promoter_pct/100*(1-promoter_pct/100) + detractor_pct/100*(1-detractor_pct/100))
        / total_responses
    ) * 100, 1) AS nps_lower_95ci,
    ROUND(nps_score + 1.96 * SQRT(
        (promoter_pct/100*(1-promoter_pct/100) + detractor_pct/100*(1-detractor_pct/100))
        / total_responses
    ) * 100, 1) AS nps_upper_95ci
FROM nps_calc;

WITH monthly AS (
    SELECT
        DATE_TRUNC('month', survey_date)::DATE                        AS month,
        COUNT(*)                                                       AS responses,
        SUM(CASE WHEN respondent_class = 'Promoter'  THEN 1 ELSE 0 END) AS promoters,
        SUM(CASE WHEN respondent_class = 'Detractor' THEN 1 ELSE 0 END) AS detractors
    FROM nps_surveys
    GROUP BY 1
),
monthly_nps AS (
    SELECT
        month,
        responses,
        ROUND(100.0 * (promoters - detractors) / responses, 1) AS monthly_nps
    FROM monthly
)
SELECT
    month,
    responses,
    monthly_nps,
    ROUND(AVG(monthly_nps) OVER (
        ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 1)                                                              AS rolling_3m_nps,
    ROUND(monthly_nps - LAG(monthly_nps) OVER (ORDER BY month), 1)    AS mom_change,
    SUM(responses) OVER (ORDER BY month)                               AS cumulative_responses
FROM monthly_nps
ORDER BY month;


WITH product_nps AS (
    SELECT
        p.product_code,
        p.product_name,
        p.category,
        p.price_gbp,
        COUNT(*)                                                             AS responses,
        ROUND(AVG(s.nps_score), 2)                                          AS avg_nps_score,
        SUM(CASE WHEN s.respondent_class = 'Promoter'  THEN 1 ELSE 0 END)  AS promoters,
        SUM(CASE WHEN s.respondent_class = 'Detractor' THEN 1 ELSE 0 END)  AS detractors,
        ROUND(100.0*(SUM(CASE WHEN s.respondent_class='Promoter' THEN 1 ELSE 0 END)
                   - SUM(CASE WHEN s.respondent_class='Detractor' THEN 1 ELSE 0 END))
              / COUNT(*), 1)                                                 AS product_nps,
        ROUND(AVG(s.rating_quality), 2)                                     AS avg_quality,
        ROUND(AVG(s.rating_value), 2)                                       AS avg_value,
        ROUND(AVG(s.rating_design), 2)                                      AS avg_design,
        ROUND(AVG(s.rating_ease_of_use), 2)                                 AS avg_ease
    FROM nps_surveys s
    JOIN products p ON s.product_id = p.product_id
    GROUP BY p.product_code, p.product_name, p.category, p.price_gbp
    HAVING COUNT(*) >= 30
)
SELECT
    product_name,
    category,
    price_gbp,
    responses,
    product_nps,
    RANK()         OVER (ORDER BY product_nps DESC)          AS nps_rank,
    RANK()         OVER (PARTITION BY category ORDER BY product_nps DESC) AS rank_in_category,
    ROUND(PERCENT_RANK() OVER (ORDER BY product_nps) * 100, 0) AS percentile,
    NTILE(4)       OVER (ORDER BY product_nps)               AS quartile,
    avg_quality, avg_value, avg_design, avg_ease,
    CASE WHEN product_nps < 0  THEN '🔴 Critical'
         WHEN product_nps < 20 THEN '🟡 At Risk'
         WHEN product_nps < 50 THEN '🟢 Healthy'
         ELSE '⭐ Excellent' END                             AS nps_status
FROM product_nps
ORDER BY product_nps DESC;


SELECT
    m.market_name,
    m.region,
    COUNT(*)                                                                       AS total_surveys,
    ROUND(AVG(s.nps_score), 1)                                                    AS overall_avg,
    -- NPS by channel (pivot columns)
    ROUND(AVG(s.nps_score) FILTER (WHERE c.channel_name = 'dyson.com'),    1)    AS nps_dyson_com,
    ROUND(AVG(s.nps_score) FILTER (WHERE c.channel_name = 'Amazon'),       1)    AS nps_amazon,
    ROUND(AVG(s.nps_score) FILTER (WHERE c.channel_name = 'John Lewis'),   1)    AS nps_john_lewis,
    ROUND(AVG(s.nps_score) FILTER (WHERE c.channel_name = 'Currys'),       1)    AS nps_currys,
    -- Sentiment breakdown
    ROUND(100.0 * COUNT(*) FILTER (WHERE s.sentiment = 'positive') / COUNT(*), 0) AS pct_positive,
    ROUND(100.0 * COUNT(*) FILTER (WHERE s.sentiment = 'negative') / COUNT(*), 0) AS pct_negative,
    -- Follow-up resolution rate
    ROUND(100.0 * COUNT(*) FILTER (WHERE s.follow_up_resolved)
                          / NULLIF(COUNT(*) FILTER (WHERE s.follow_up_required), 0), 1) AS resolution_rate_pct
FROM nps_surveys s
JOIN customers cu ON s.customer_id  = cu.customer_id
JOIN markets   m  ON cu.market_id   = m.market_id
JOIN channels  c  ON s.channel_id   = c.channel_id
GROUP BY m.market_name, m.region
ORDER BY overall_avg DESC;


WITH segment_stats AS (
    SELECT
        cu.customer_segment,
        p.category                                                            AS product_category,
        COUNT(*)                                                              AS n,
        ROUND(AVG(s.nps_score), 2)                                           AS avg_nps,
        ROUND(100.0*(SUM(CASE WHEN s.respondent_class='Promoter'  THEN 1 ELSE 0 END)
                   - SUM(CASE WHEN s.respondent_class='Detractor' THEN 1 ELSE 0 END))
              / COUNT(*), 1)                                                  AS segment_nps,
        ROUND(AVG(s.rating_support), 2)                                      AS avg_support_rating,
        ROUND(100.0 * SUM(CASE WHEN s.follow_up_required THEN 1 ELSE 0 END)
              / COUNT(*), 1)                                                  AS escalation_rate_pct
    FROM nps_surveys s
    JOIN customers cu ON s.customer_id = cu.customer_id
    JOIN products  p  ON s.product_id  = p.product_id
    GROUP BY cu.customer_segment, p.category
),
segment_totals AS (
    SELECT
        customer_segment,
        SUM(n) AS total_n,
        ROUND(SUM(segment_nps * n) / SUM(n), 1) AS weighted_nps
    FROM segment_stats
    GROUP BY customer_segment
)
SELECT
    ss.customer_segment,
    st.weighted_nps                                                     AS overall_segment_nps,
    st.total_n                                                          AS total_responses,
    ss.product_category,
    ss.n                                                                AS category_responses,
    ss.segment_nps                                                      AS category_nps,
    ss.avg_support_rating,
    ss.escalation_rate_pct,
    -- Variance from segment average
    ROUND(ss.segment_nps - st.weighted_nps, 1)                         AS vs_segment_avg,
    RANK() OVER (PARTITION BY ss.customer_segment ORDER BY ss.segment_nps DESC) AS rank_in_segment
FROM segment_stats ss
JOIN segment_totals st ON ss.customer_segment = st.customer_segment
ORDER BY st.weighted_nps DESC, ss.customer_segment, ss.segment_nps DESC;



WITH detractor_data AS (
    SELECT
        p.category,
        p.product_name,
        s.rating_quality,
        s.rating_value,
        s.rating_design,
        s.rating_ease_of_use,
        s.rating_support,
        s.sentiment
    FROM nps_surveys s
    JOIN products p ON s.product_id = p.product_id
    WHERE s.respondent_class = 'Detractor'
),
category_analysis AS (
    SELECT
        category,
        COUNT(*)                              AS detractor_count,
        ROUND(AVG(rating_quality), 2)        AS avg_quality,
        ROUND(AVG(rating_value), 2)          AS avg_value,
        ROUND(AVG(rating_design), 2)         AS avg_design,
        ROUND(AVG(rating_ease_of_use), 2)    AS avg_ease,
        ROUND(AVG(rating_support), 2)        AS avg_support,
        -- Identify the lowest-scoring dimension (root cause)
        LEAST(AVG(rating_quality), AVG(rating_value),
              AVG(rating_design), AVG(rating_ease_of_use),
              AVG(rating_support))           AS min_dimension_score
    FROM detractor_data
    GROUP BY category
),
all_detractors AS (SELECT COUNT(*) AS total FROM detractor_data)
SELECT
    ca.category,
    ca.detractor_count,
    ROUND(100.0 * ca.detractor_count / ad.total, 1)    AS pct_of_detractors,
    ca.avg_quality, ca.avg_value, ca.avg_design,
    ca.avg_ease, ca.avg_support,
    -- Which dimension is dragging NPS down most?
    CASE
        WHEN ca.avg_quality     = ca.min_dimension_score THEN 'Product Quality'
        WHEN ca.avg_value       = ca.min_dimension_score THEN 'Value for Money'
        WHEN ca.avg_design      = ca.min_dimension_score THEN 'Design'
        WHEN ca.avg_ease        = ca.min_dimension_score THEN 'Ease of Use'
        ELSE 'Customer Support'
    END                                                 AS primary_pain_point,
    -- Priority score: more detractors × lower scores = higher priority
    ROUND(ca.detractor_count * (5 - ca.min_dimension_score), 0) AS priority_score
FROM category_analysis ca, all_detractors ad
ORDER BY priority_score DESC;


WITH product_economics AS (
    SELECT
        p.product_name,
        p.category,
        p.price_gbp,
        COUNT(*)                                                           AS survey_count,
        SUM(CASE WHEN s.respondent_class = 'Detractor' THEN 1 ELSE 0 END) AS detractors,
        SUM(CASE WHEN s.respondent_class = 'Promoter'  THEN 1 ELSE 0 END) AS promoters,
        ROUND(100.0*(SUM(CASE WHEN s.respondent_class='Promoter' THEN 1 ELSE 0 END)
                   - SUM(CASE WHEN s.respondent_class='Detractor' THEN 1 ELSE 0 END))
              / COUNT(*), 1)                                               AS product_nps
    FROM nps_surveys s
    JOIN products p ON s.product_id = p.product_id
    GROUP BY p.product_name, p.category, p.price_gbp
)
SELECT
    product_name,
    category,
    price_gbp,
    survey_count,
    product_nps,
    detractors,
    promoters,
    -- Bain & Co. research: each Promoter refers avg 3.2 customers, Detractor deters 2.6
    ROUND(promoters  * 3.2 * price_gbp, 0)   AS estimated_referral_revenue_gbp,
    ROUND(detractors * 2.6 * price_gbp, 0)   AS estimated_revenue_at_risk_gbp,
    -- Net revenue opportunity
    ROUND((promoters * 3.2 - detractors * 2.6) * price_gbp, 0) AS net_revenue_opportunity_gbp
FROM product_economics
ORDER BY estimated_revenue_at_risk_gbp DESC;


CREATE MATERIALIZED VIEW mv_powerbi_nps_summary AS
SELECT
    DATE_TRUNC('month', s.survey_date)::DATE AS month,
    m.market_name,
    m.region,
    p.category,
    p.product_name,
    c.channel_name,
    c.channel_type,
    cu.customer_segment,
    s.respondent_class,
    s.sentiment,
    COUNT(*)                                  AS response_count,
    ROUND(AVG(s.nps_score), 2)               AS avg_nps_score,
    ROUND(AVG(s.rating_quality), 2)          AS avg_quality,
    ROUND(AVG(s.rating_value), 2)            AS avg_value,
    ROUND(AVG(s.rating_design), 2)           AS avg_design,
    ROUND(AVG(s.rating_ease_of_use), 2)      AS avg_ease_of_use,
    ROUND(AVG(s.rating_support), 2)          AS avg_support,
    SUM(CASE WHEN s.follow_up_required THEN 1 ELSE 0 END) AS follow_ups_required,
    SUM(CASE WHEN s.follow_up_resolved THEN 1 ELSE 0 END) AS follow_ups_resolved
FROM nps_surveys   s
JOIN customers  cu ON s.customer_id = cu.customer_id
JOIN markets     m ON cu.market_id  = m.market_id
JOIN products    p ON s.product_id  = p.product_id
JOIN channels    c ON s.channel_id  = c.channel_id
GROUP BY 1,2,3,4,5,6,7,8,9,10;

CREATE UNIQUE INDEX ON mv_powerbi_nps_summary (month, market_name, product_name, channel_name, customer_segment, respondent_class, sentiment);
COMMENT ON MATERIALIZED VIEW mv_powerbi_nps_summary IS
    'Pre-aggregated NPS summary for Power BI DirectQuery optimisation. Refresh daily: REFRESH MATERIALIZED VIEW CONCURRENTLY mv_powerbi_nps_summary;';

-- NPS Score =
--   DIVIDE(
--     CALCULATE(COUNTROWS('mv_powerbi'), 'mv_powerbi'[respondent_class] = "Promoter") -
--     CALCULATE(COUNTROWS('mv_powerbi'), 'mv_powerbi'[respondent_class] = "Detractor"),
--     COUNTROWS('mv_powerbi')
--   ) * 100
--
-- Rolling 3M NPS =
--   CALCULATE([NPS Score],
--     DATESINPERIOD('Date'[Date], LASTDATE('Date'[Date]), -3, MONTH))
--
-- Promoter % =
--   DIVIDE(
--     CALCULATE([Response Count], 'mv_powerbi'[respondent_class] = "Promoter"),
--     [Response Count])

