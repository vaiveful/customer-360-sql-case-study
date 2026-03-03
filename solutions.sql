/*
Customer 360 Analytics Table
Author: Vaiva Lilionyte

Description:
Builds a single flat customer-level analytical table by combining:
- Client demographics
- Quiz answers (semi-structured data)
- Subscriptions
- Orders
- Refunds
- Chargebacks

All transformations are handled within CTEs.
Output: One unique row per client_id.
*/

WITH

/* ===============================
   1. Latest Client Record
================================= */

clients_latest AS (
    SELECT *
    FROM (
        SELECT
            client_id,
            gender,
            age,
            client_country,
            created_at,
            unit_system,
            height,
            weight,
            target_weight,
            ROW_NUMBER() OVER (
                PARTITION BY client_id
                ORDER BY created_at DESC
            ) AS rn
        FROM analytics.clients
    )
    WHERE rn = 1
),

/* ===============================
   2. Normalize Height / Weight
================================= */

normalised_metrics AS (
    SELECT
        client_id,
        gender,
        age,
        client_country,
        created_at,

        ROUND(
            CASE
                WHEN unit_system = 'imperial' AND height BETWEEN 2 AND 8 THEN height * 30.48
                WHEN unit_system = 'imperial' AND height BETWEEN 50 AND 90 THEN height * 2.54
                WHEN unit_system = 'metric' AND height BETWEEN 0.6 AND 2.5 THEN height * 100
                WHEN height BETWEEN 60 AND 250 THEN height
                ELSE NULL
            END, 0
        ) AS height_cm,

        ROUND(
            CASE
                WHEN unit_system = 'imperial' AND weight < 30 THEN weight * 6.35029
                WHEN unit_system = 'imperial' AND weight > 30 THEN weight / 2.20462
                WHEN unit_system = 'metric' AND weight BETWEEN 30 AND 300 THEN weight
                ELSE NULL
            END, 1
        ) AS weight_kg,

        ROUND(
            CASE
                WHEN unit_system = 'imperial' AND target_weight < 30 THEN target_weight * 6.35029
                WHEN unit_system = 'imperial' AND target_weight > 30 THEN target_weight / 2.20462
                WHEN unit_system = 'metric' AND target_weight BETWEEN 30 AND 300 THEN target_weight
                ELSE NULL
            END, 1
        ) AS target_weight_kg

    FROM clients_latest
),

/* ===============================
   3. BMI + Body Mass Calculations
================================= */

health_metrics AS (
    SELECT
        *,
        ROUND(
            weight_kg / NULLIF(POWER(height_cm / 100, 2), 0),
            2
        ) AS bmi,

        ROUND(
            (target_weight_kg - weight_kg) / NULLIF(weight_kg, 0),
            2
        ) AS body_mass_to_lose

    FROM normalised_metrics
),

/* ===============================
   4. Payment Aggregation
================================= */

payment_summary AS (
    SELECT
        client_id,
        COUNT(*) AS payment_count
    FROM analytics.orders
    WHERE order_type IN ('initial','recurring')
    GROUP BY client_id
),

/* ===============================
   5. Subscription Summary
================================= */

latest_subscription AS (
    SELECT *
    FROM (
        SELECT
            client_id,
            CAST(REGEXP_EXTRACT(plan, r'(\\d+)') AS INT64) AS plan_length,
            ROW_NUMBER() OVER (
                PARTITION BY client_id
                ORDER BY updated_at DESC
            ) AS rn
        FROM analytics.subscriptions
    )
    WHERE rn = 1
),

/* ===============================
   6. Refund Flags
================================= */

refund_flags AS (
    SELECT
        client_id,
        MAX(order_type = 'initial') AS refunded_initial,
        MAX(order_type = 'recurring') AS refunded_recurring,
        MAX(order_type IN ('oneclick','upsell')) AS refunded_oneclick
    FROM analytics.refunds
    GROUP BY client_id
),

/* ===============================
   7. Chargeback Flags
================================= */

chargeback_flags AS (
    SELECT
        SAFE_CAST(ch.client_id AS INT64) AS client_id,
        MAX(o.order_type = 'initial') AS chargebacked_initial,
        MAX(o.order_type = 'recurring') AS chargebacked_recurring,
        MAX(o.order_type IN ('oneclick','upsell')) AS chargebacked_oneclick
    FROM analytics.chargebacks ch
    LEFT JOIN analytics.orders o
        ON SAFE_CAST(ch.client_id AS INT64) = o.client_id
       AND SAFE_CAST(ch.order_id AS INT64) = o.order_id
    GROUP BY ch.client_id
)

SELECT
    hm.client_id,
    hm.gender,
    hm.age,
    hm.client_country,
    hm.created_at,
    hm.height_cm AS height,
    hm.weight_kg AS weight,
    hm.body_mass_to_lose,
    hm.bmi,

    CASE
        WHEN hm.bmi < 19 THEN '<19'
        WHEN hm.bmi < 25 THEN '[20-25)'
        WHEN hm.bmi < 30 THEN '[25-30)'
        WHEN hm.bmi < 35 THEN '[30-35)'
        WHEN hm.bmi < 40 THEN '[35-40)'
        WHEN hm.bmi < 45 THEN '[40-45)'
        WHEN hm.bmi < 50 THEN '[45-50)'
        ELSE '>=50'
    END AS bmi_category,

    COALESCE(ps.payment_count > 0 OR ls.plan_length IS NOT NULL, FALSE) AS is_converted,
    ls.plan_length,
    ps.payment_count,

    COALESCE(rf.refunded_initial, FALSE) AS refunded_initial,
    COALESCE(rf.refunded_recurring, FALSE) AS refunded_recurring,
    COALESCE(rf.refunded_oneclick, FALSE) AS refunded_oneclick,

    COALESCE(cb.chargebacked_initial, FALSE) AS chargebacked_initial,
    COALESCE(cb.chargebacked_recurring, FALSE) AS chargebacked_recurring,
    COALESCE(cb.chargebacked_oneclick, FALSE) AS chargebacked_oneclick

FROM health_metrics hm
LEFT JOIN payment_summary ps USING (client_id)
LEFT JOIN latest_subscription ls USING (client_id)
LEFT JOIN refund_flags rf USING (client_id)
LEFT JOIN chargeback_flags cb USING (client_id);
