-- ============================================================
-- ReconcileX | PHASE 2: ADVANCED SQL & DATABASE ENGINEERING
-- Database: reconcilex
-- MySQL
--
-- Topics:
--   Subqueries, CTEs, window functions, indexes and EXPLAIN,
--   normalization, transactions/ACID, and constraints.
-- ============================================================

USE reconcilex;

-- ------------------------------------------------------------
-- 1. SUBQUERIES
-- ------------------------------------------------------------

-- 1.1 Scalar subquery: transactions above the overall average amount.
SELECT transaction_id, amount, source
FROM transactions
WHERE amount > (
    SELECT AVG(amount)
    FROM transactions
);

-- 1.2 Compare each source's average with the overall average.
SELECT
    source,
    AVG(amount) AS source_average,
    (SELECT AVG(amount) FROM transactions) AS overall_average
FROM transactions
GROUP BY source;

-- 1.3 IN: transaction IDs that also occur in GATEWAY.
SELECT transaction_id, amount, source
FROM transactions
WHERE source = 'INTERNAL'
  AND transaction_id IN (
      SELECT transaction_id
      FROM transactions
      WHERE source = 'GATEWAY'
  );

-- 1.4 NOT IN: INTERNAL IDs absent from GATEWAY.
-- NOT EXISTS is generally safer than NOT IN if the subquery can return NULL.
SELECT internal.transaction_id, internal.amount
FROM transactions AS internal
WHERE internal.source = 'INTERNAL'
  AND NOT EXISTS (
      SELECT 1
      FROM transactions AS gateway
      WHERE gateway.source = 'GATEWAY'
        AND gateway.transaction_id = internal.transaction_id
  );

-- 1.5 EXISTS: INTERNAL rows with a corresponding GATEWAY ID.
SELECT internal.transaction_id, internal.amount, internal.source
FROM transactions AS internal
WHERE internal.source = 'INTERNAL'
  AND EXISTS (
      SELECT 1
      FROM transactions AS gateway
      WHERE gateway.source = 'GATEWAY'
        AND gateway.transaction_id = internal.transaction_id
  );

-- 1.6 Subquery in FROM: source-wise averages as a derived table.
SELECT source_summary.source, source_summary.average_amount
FROM (
    SELECT source, AVG(amount) AS average_amount
    FROM transactions
    GROUP BY source
) AS source_summary;

-- ------------------------------------------------------------
-- 2. COMMON TABLE EXPRESSIONS (CTEs)
-- ------------------------------------------------------------

-- 2.1 Basic CTE: high-value transactions.
WITH high_value_transactions AS (
    SELECT transaction_id, amount, source
    FROM transactions
    WHERE amount > 700
)
SELECT *
FROM high_value_transactions;

-- 2.2 Multiple CTEs: identify IDs present in both sources.
WITH gateway_transactions AS (
    SELECT transaction_id
    FROM transactions
    WHERE source = 'GATEWAY'
)
SELECT transaction_id, amount, source
FROM transactions
WHERE source = 'INTERNAL'
  AND transaction_id IN (
      SELECT transaction_id
      FROM gateway_transactions
  );

-- 2.3 Compare INTERNAL and GATEWAY amounts using CTEs.
-- Note: if an ID has multiple rows in a source, this join can produce
-- multiple combinations. One-to-one matching is handled in a later phase.
WITH internal_transactions AS (
    SELECT transaction_id, amount
    FROM transactions
    WHERE source = 'INTERNAL'
),
gateway_transactions AS (
    SELECT transaction_id, amount
    FROM transactions
    WHERE source = 'GATEWAY'
)
SELECT
    internal_transactions.transaction_id,
    internal_transactions.amount AS internal_amount,
    gateway_transactions.amount AS gateway_amount,
    CASE
        WHEN internal_transactions.amount = gateway_transactions.amount
            THEN 'MATCHED'
        ELSE 'AMOUNT_MISMATCH'
    END AS reconciliation_status
FROM internal_transactions
INNER JOIN gateway_transactions
    ON internal_transactions.transaction_id =
       gateway_transactions.transaction_id;

-- 2.4 Filter mismatched amounts.
WITH internal_transactions AS (
    SELECT transaction_id, amount
    FROM transactions
    WHERE source = 'INTERNAL'
),
gateway_transactions AS (
    SELECT transaction_id, amount
    FROM transactions
    WHERE source = 'GATEWAY'
)
SELECT
    i.transaction_id,
    i.amount AS internal_amount,
    g.amount AS gateway_amount
FROM internal_transactions AS i
INNER JOIN gateway_transactions AS g
    ON i.transaction_id = g.transaction_id
WHERE i.amount <> g.amount;

-- 2.5 Count mismatches from a CTE.
WITH amount_comparison AS (
    SELECT
        i.transaction_id,
        i.amount AS internal_amount,
        g.amount AS gateway_amount
    FROM transactions AS i
    INNER JOIN transactions AS g
        ON i.transaction_id = g.transaction_id
    WHERE i.source = 'INTERNAL'
      AND g.source = 'GATEWAY'
)
SELECT COUNT(*) AS amount_mismatch_count
FROM amount_comparison
WHERE internal_amount <> gateway_amount;

-- ------------------------------------------------------------
-- 3. WINDOW FUNCTIONS
-- ------------------------------------------------------------

-- 3.1 ROW_NUMBER: number rows within each transaction_id + source.
SELECT
    id,
    transaction_id,
    amount,
    source,
    ROW_NUMBER() OVER (
        PARTITION BY transaction_id, source
        ORDER BY id
    ) AS row_num
FROM transactions;

-- 3.2 RANK and DENSE_RANK: rank amounts within each source.
SELECT
    transaction_id,
    amount,
    source,
    RANK() OVER (
        PARTITION BY source
        ORDER BY amount DESC
    ) AS amount_rank,
    DENSE_RANK() OVER (
        PARTITION BY source
        ORDER BY amount DESC
    ) AS dense_amount_rank
FROM transactions;

-- 3.3 CTE + ROW_NUMBER: identify duplicate rows for review.
WITH numbered_transactions AS (
    SELECT
        id,
        transaction_id,
        amount,
        source,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_id, source
            ORDER BY id
        ) AS row_num
    FROM transactions
)
SELECT *
FROM numbered_transactions
WHERE row_num > 1;

-- 3.4 Latest inserted row per transaction_id + source.
-- id DESC means latest inserted ID, not latest payment_date.
WITH numbered_transactions AS (
    SELECT
        id,
        transaction_id,
        amount,
        source,
        payment_date,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_id, source
            ORDER BY id DESC
        ) AS row_num
    FROM transactions
)
SELECT *
FROM numbered_transactions
WHERE row_num = 1;

-- ------------------------------------------------------------
-- 4. INDEXING AND QUERY OPTIMIZATION
-- ------------------------------------------------------------

SHOW INDEX FROM transactions;

-- Index on transaction_id.
CREATE INDEX idx_transaction_id
ON transactions(transaction_id);

-- Inspect query plan; look at type, possible_keys, key and rows.
EXPLAIN
SELECT *
FROM transactions
WHERE transaction_id = 'TXN001';

-- Composite index.
CREATE INDEX idx_transaction_source
ON transactions(transaction_id, source);

-- Leftmost-prefix principle:
-- This index can support transaction_id, and transaction_id + source.
-- It is not generally useful for a filter on source alone.
EXPLAIN
SELECT *
FROM transactions
WHERE transaction_id = 'TXN001'
  AND source = 'INTERNAL';

-- ------------------------------------------------------------
-- 5. NORMALIZATION
-- ------------------------------------------------------------

-- Learning example: separate bank information from transactions.
-- This is an illustrative design; it does not replace the existing
-- ReconcileX transactions table unless the project migrates to it.

CREATE TABLE IF NOT EXISTS banks (
    bank_id INT PRIMARY KEY AUTO_INCREMENT,
    bank_name VARCHAR(100) NOT NULL UNIQUE
);

-- Illustrative normalized transaction table with a bank foreign key.
-- The current project table remains available for the completed exercises.
CREATE TABLE IF NOT EXISTS normalized_transactions_example (
    id INT PRIMARY KEY AUTO_INCREMENT,
    transaction_id VARCHAR(50) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    bank_id INT NOT NULL,
    CONSTRAINT fk_example_bank
        FOREIGN KEY (bank_id) REFERENCES banks(bank_id)
);

-- 1NF: values in each column are atomic.
-- 2NF: every non-key attribute depends on the whole candidate key.
-- 3NF: non-key attributes do not depend transitively on a key.
-- In this example, bank_name belongs in banks, not repeated per transaction.

-- ------------------------------------------------------------
-- 6. TRANSACTIONS AND ACID
-- ------------------------------------------------------------

-- ROLLBACK example: the test row should not remain after rollback.
START TRANSACTION;

INSERT INTO transactions
    (transaction_id, amount, payment_status, payment_date, source)
VALUES
    ('TXN999', 1200.00, 'SUCCESS', '2026-12-26', 'INTERNAL');

ROLLBACK;

SELECT *
FROM transactions
WHERE transaction_id = 'TXN999';

-- COMMIT example: the row persists.
START TRANSACTION;

INSERT INTO transactions
    (transaction_id, amount, payment_status, payment_date, source)
VALUES
    ('TXN998', 1500.00, 'SUCCESS', '2026-12-26', 'INTERNAL');

COMMIT;

SELECT *
FROM transactions
WHERE transaction_id = 'TXN998';

-- ACID:
-- Atomicity  : all operations succeed or none do.
-- Consistency: constraints/rules remain satisfied.
-- Isolation  : concurrent transactions do not interfere improperly.
-- Durability : committed changes persist.

-- ------------------------------------------------------------
-- 7. CONSTRAINTS
-- ------------------------------------------------------------

-- Examples of constraints:
-- PRIMARY KEY: uniquely identifies each row.
-- FOREIGN KEY: enforces a relationship to another table.
-- NOT NULL   : requires a value.
-- UNIQUE     : prevents duplicate values in a column/key.
-- CHECK      : validates a condition (enforced in MySQL 8.0.16+).
-- DEFAULT    : supplies a value when none is provided.

-- Safe standalone example table to practise constraints.
CREATE TABLE IF NOT EXISTS constraint_practice (
    practice_id INT PRIMARY KEY AUTO_INCREMENT,
    reference_code VARCHAR(30) NOT NULL UNIQUE,
    amount DECIMAL(12,2) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    CONSTRAINT chk_practice_amount CHECK (amount > 0)
);

-- Example valid insert:
INSERT INTO constraint_practice (reference_code, amount)
VALUES ('DEMO-001', 100.00);

SELECT * FROM constraint_practice;

-- END OF PHASE 2
