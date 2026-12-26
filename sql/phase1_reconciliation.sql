-- ============================================================
-- ReconcileX | PHASE 1: SQL RECONCILIATION LOGIC
-- Database: reconcilex
-- MySQL
--
-- Purpose:
--   Compare INTERNAL and GATEWAY transactions and identify
--   amount/date/status mismatches, missing records and duplicates.
--
-- Important design decision:
--   transaction_id is intentionally NOT UNIQUE. Duplicate records
--   must be detected and investigated, not silently deleted.
-- ============================================================

CREATE DATABASE IF NOT EXISTS reconcilex;
USE reconcilex;

-- ------------------------------------------------------------
-- 1. DATABASE AND TABLE DESIGN
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS transactions (
    id INT PRIMARY KEY AUTO_INCREMENT,
    transaction_id VARCHAR(50) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    payment_date DATE NOT NULL,
    source VARCHAR(20) NOT NULL
);

DESCRIBE transactions;
SHOW TABLES;

-- ------------------------------------------------------------
-- 2. INSERT, SELECT AND UPDATE
-- ------------------------------------------------------------

-- Example starter records. Run only when you need a fresh demo set.
-- The project dataset also contains additional test records.
INSERT INTO transactions
    (transaction_id, amount, payment_status, payment_date, source)
VALUES
    ('TXN001', 500.00, 'SUCCESS', '2026-12-05', 'INTERNAL'),
    ('TXN001', 450.00, 'SUCCESS', '2026-12-05', 'GATEWAY'),
    ('TXN002', 750.00, 'PENDING', '2026-12-06', 'INTERNAL'),
    ('TXN004', 900.00, 'SUCCESS', '2026-12-07', 'GATEWAY');

SELECT * FROM transactions;

-- Update example: change a test record's status.
-- Always use a specific WHERE condition.
-- UPDATE transactions
-- SET payment_status = 'FAILED'
-- WHERE transaction_id = 'TXN010' AND source = 'GATEWAY';

-- ------------------------------------------------------------
-- 3. INNER JOIN / SELF JOIN
-- ------------------------------------------------------------

-- Pair records that have the same transaction_id in both sources.
SELECT
    internal.transaction_id,
    internal.amount AS internal_amount,
    gateway.amount AS gateway_amount
FROM transactions AS internal
INNER JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
  AND gateway.source = 'GATEWAY';

-- ------------------------------------------------------------
-- 4. CASE WHEN: AMOUNT MISMATCH
-- ------------------------------------------------------------

SELECT
    internal.transaction_id,
    internal.amount AS internal_amount,
    gateway.amount AS gateway_amount,
    CASE
        WHEN internal.amount = gateway.amount THEN 'MATCHED'
        ELSE 'AMOUNT_MISMATCH'
    END AS amount_check
FROM transactions AS internal
INNER JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
  AND gateway.source = 'GATEWAY';

-- ------------------------------------------------------------
-- 5. LEFT JOIN: INTERNAL RECORD MISSING FROM GATEWAY
-- ------------------------------------------------------------

SELECT
    internal.transaction_id,
    internal.amount AS internal_amount,
    'MISSING_IN_GATEWAY' AS reconciliation_status
FROM transactions AS internal
LEFT JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
   AND gateway.source = 'GATEWAY'
WHERE internal.source = 'INTERNAL'
  AND gateway.transaction_id IS NULL;

-- ------------------------------------------------------------
-- 6. LEFT JOIN: GATEWAY RECORD MISSING FROM INTERNAL
-- ------------------------------------------------------------

SELECT
    gateway.transaction_id,
    gateway.amount AS gateway_amount,
    'MISSING_IN_INTERNAL' AS reconciliation_status
FROM transactions AS gateway
LEFT JOIN transactions AS internal
    ON gateway.transaction_id = internal.transaction_id
   AND internal.source = 'INTERNAL'
WHERE gateway.source = 'GATEWAY'
  AND internal.transaction_id IS NULL;

-- ------------------------------------------------------------
-- 7. COUNT, GROUP BY, HAVING: DUPLICATE DETECTION
-- ------------------------------------------------------------

-- A duplicate means the same transaction_id occurs more than once
-- within the same source. One INTERNAL + one GATEWAY is not a duplicate.
SELECT
    transaction_id,
    source,
    COUNT(*) AS duplicate_count
FROM transactions
GROUP BY transaction_id, source
HAVING COUNT(*) > 1;

-- Inspect duplicate rows; do not delete them automatically.
SELECT *
FROM transactions
WHERE transaction_id = 'TXN002'
  AND source = 'INTERNAL';

-- ------------------------------------------------------------
-- 8. DATE DISCREPANCY
-- ------------------------------------------------------------

SELECT
    internal.transaction_id,
    internal.payment_date AS internal_date,
    gateway.payment_date AS gateway_date,
    CASE
        WHEN internal.payment_date = gateway.payment_date THEN 'DATE_MATCHED'
        ELSE 'DATE_MISMATCH'
    END AS date_check
FROM transactions AS internal
INNER JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
  AND gateway.source = 'GATEWAY';

-- Example project test: TXN010 has dates 2026-12-05 and 2026-12-07.
SELECT *
FROM transactions
WHERE transaction_id = 'TXN010';

-- ------------------------------------------------------------
-- 9. PAYMENT STATUS MISMATCH
-- ------------------------------------------------------------

SELECT
    internal.transaction_id,
    internal.payment_status AS internal_status,
    gateway.payment_status AS gateway_status,
    CASE
        WHEN internal.payment_status = gateway.payment_status THEN 'STATUS_MATCHED'
        ELSE 'STATUS_MISMATCH'
    END AS status_check
FROM transactions AS internal
INNER JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
  AND gateway.source = 'GATEWAY';

-- ------------------------------------------------------------
-- 10. DUPLICATES WITH DIFFERENT AMOUNTS
-- ------------------------------------------------------------

-- Review all repeated IDs per source and compare their amounts.
SELECT
    transaction_id,
    source,
    COUNT(*) AS record_count,
    MIN(amount) AS minimum_amount,
    MAX(amount) AS maximum_amount
FROM transactions
GROUP BY transaction_id, source
HAVING COUNT(*) > 1;

-- ------------------------------------------------------------
-- 11. NULL / DATA-QUALITY CHECKS
-- ------------------------------------------------------------

SELECT *
FROM transactions
WHERE transaction_id IS NULL
   OR transaction_id = '';

SELECT *
FROM transactions
WHERE amount IS NULL
   OR payment_date IS NULL
   OR payment_status IS NULL
   OR source IS NULL;

-- NULLIF converts an empty string to NULL.
SELECT
    transaction_id,
    NULLIF(TRIM(transaction_id), '') AS cleaned_transaction_id
FROM transactions;

-- COALESCE returns the first non-NULL value.
SELECT
    transaction_id,
    COALESCE(payment_status, 'UNKNOWN') AS safe_payment_status
FROM transactions;

-- ------------------------------------------------------------
-- 12. COMPLETE RECONCILIATION REPORT
-- ------------------------------------------------------------

-- This report returns matched/mismatched pairs and records missing
-- on either side. UNION ALL intentionally preserves duplicate rows.
SELECT
    internal.transaction_id,
    internal.amount AS internal_amount,
    gateway.amount AS gateway_amount,
    CASE
        WHEN internal.amount <> gateway.amount THEN 'AMOUNT_MISMATCH'
        WHEN internal.payment_date <> gateway.payment_date THEN 'DATE_MISMATCH'
        WHEN internal.payment_status <> gateway.payment_status THEN 'STATUS_MISMATCH'
        ELSE 'MATCHED'
    END AS reconciliation_status,
    CASE
        WHEN internal.amount <> gateway.amount
          OR internal.payment_date <> gateway.payment_date
          OR internal.payment_status <> gateway.payment_status
        THEN 'MISMATCH'
        ELSE 'MATCHED'
    END AS overall_status
FROM transactions AS internal
INNER JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
  AND gateway.source = 'GATEWAY'

UNION ALL

SELECT
    internal.transaction_id,
    internal.amount AS internal_amount,
    NULL AS gateway_amount,
    'MISSING_IN_GATEWAY' AS reconciliation_status,
    'MISMATCH' AS overall_status
FROM transactions AS internal
LEFT JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id
   AND gateway.source = 'GATEWAY'
WHERE internal.source = 'INTERNAL'
  AND gateway.transaction_id IS NULL

UNION ALL

SELECT
    gateway.transaction_id,
    NULL AS internal_amount,
    gateway.amount AS gateway_amount,
    'MISSING_IN_INTERNAL' AS reconciliation_status,
    'MISMATCH' AS overall_status
FROM transactions AS gateway
LEFT JOIN transactions AS internal
    ON gateway.transaction_id = internal.transaction_id
   AND internal.source = 'INTERNAL'
WHERE gateway.source = 'GATEWAY';

-- END OF PHASE 1
