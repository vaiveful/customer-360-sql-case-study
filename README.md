# Customer 360 Analytics – End-to-End SQL Case Study

## Overview

This project demonstrates the creation of a unified, analytics-ready **Customer 360 table** built entirely in SQL.

The objective was to transform raw operational data into a single flat table containing one unique row per client, enriched with demographic, health, behavioral, subscription, and payment lifecycle features.

The final dataset is designed for downstream analytics use cases such as segmentation, retention analysis, churn modeling, and revenue reporting.

---

## Environment

This solution was written and tested in **Google BigQuery (Standard SQL)**.

BigQuery-specific functionality used:

- Window functions (`ROW_NUMBER`)
- `SAFE_CAST`
- `REGEXP_EXTRACT`
- Boolean aggregation using `MAX`
- Null-safe arithmetic using `NULLIF`
- Structured CTE-based transformations

---

## Data Sources (Abstracted Schema)

The solution integrates six data sources:

- `clients` – demographic and physical attributes
- `client_settings` – quiz answers (semi-structured)
- `subscriptions` – subscription lifecycle data
- `orders` – payment transactions
- `refunds` – refunded payments
- `chargebacks` – disputed transactions

All proprietary project identifiers and dataset names have been removed and generalized.

---

## Key Transformations

### 1. Deduplication & Latest Record Logic
- Selected latest client record using `ROW_NUMBER()`
- Selected latest subscription per client
- Selected latest quiz responses per client
- Ensured final output contains **one unique row per `client_id`**

---

### 2. Data Normalization

- Converted height and weight to metric system
- Handled imperial inputs (feet, inches, pounds, stones)
- Removed unrealistic outliers by setting them to `NULL`
- Recalculated BMI using normalized values

---

### 3. Feature Engineering

#### Health Features
- BMI recalculation
- BMI category bucketing
- Body mass change ratio calculation
- Body mass to lose category segmentation

#### Behavioral Features
- Standardized diabetes types
- Activity level mapping
- Allergy flag extraction (lactose, milk, gluten, other, none)

#### Commercial & Lifecycle Features
- Payment count aggregation
- Subscription plan length extraction via regex
- Conversion flag logic
- Refund flags (initial, recurring, upsell)
- Chargeback flags (initial, recurring, upsell)

---

## Business Logic Assumptions

- A client is considered **converted** if they made at least one payment or have an active subscription.
- Latest available records are treated as source of truth.
- Missing quiz data remains `NULL` (not all clients answered every question).
- Unrealistic physical measurements are excluded from calculations.

---

## Output Structure

The final output produces:

- One unique row per `client_id`
- Fully flattened schema
- Clean metric units
- Categorized health indicators
- Boolean commercial lifecycle flags
- Subscription metadata

The resulting table is suitable for:

- Funnel analysis
- Retention analysis
- Customer segmentation
- Revenue modeling
- Churn prediction
- Product analytics reporting

---

## Technical Skills Demonstrated

- Advanced SQL transformations
- Analytical data modeling
- Window functions
- Semi-structured data handling
- Regex extraction
- Data normalization
- Boolean lifecycle flag engineering
- Multi-source joins
- Customer-level feature design
- Cloud data warehouse usage (BigQuery)

---

## Why This Project Matters

This case study reflects the ability to:

- Translate business requirements into scalable data models
- Engineer production-style analytical datasets
- Work with transactional, subscription, and semi-structured data
- Design customer-level tables for product and revenue analytics

Relevant for roles in:
- Analytics Engineering
- Product Analytics
- Data Analytics
- Subscription / Revenue Analytics

---

## Author

Vaiva Lilionyte  
SQL | BigQuery | Product & Revenue Analytics
