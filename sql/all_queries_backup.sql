CREATE DATABASE reconcilex;
USE reconcilex;
SHOW DATABASES;

CREATE TABLE transactions(
id INT PRIMARY KEY   AUTO_INCREMENT ,
transaction_id VARCHAR(50)  NOT NULL,
amount DECIMAL(12,2)  NOT NULL ,
payment_status VARCHAR(20)  NOT NULL ,
payment_date DATE NOT NULL,
source VARCHAR(20) NOT NULL
) ;

DESCRIBE transactions;

INSERT INTO transactions
(transaction_id, amount, payment_status, payment_date, source)
VALUES
('TXN001',500.00 , 'SUCCESS','2026-12-03','INTERNAL');

SELECT * FROM transactions;
INSERT INTO transactions
(transaction_id, amount, payment_status, payment_date, source)
VALUES
('TXN001',500.00 , 'SUCCESS','2026-12-03','GATEWAY');

SELECT * 
FROM transactions AS internal
JOIN transactions AS gateway
ON internal.transaction_id = gateway.transaction_id 
AND internal.source = 'INTERNAL'
AND GATEWAY.source = 'GATEWAY';

SELECT id, transaction_id, amount, source
FROM transactions;

UPDATE transactions
SET amount = 450.00
WHERE id = 2;
SELECT 
	internal.transaction_id,
    internal.amount AS internal_amount,
    gateway.amount AS gateway_amount,
    
    CASE
        WHEN internal.amount = gateway.amount THEN 'MATCHED'
        ELSE 'AMOUNT_MISMATCH'
    END AS reconciliation_status
FROM transactions AS internal

JOIN transactions AS gateway
    ON internal.transaction_id = gateway.transaction_id

WHERE internal.source = 'INTERNAL'
AND gateway.source = 'GATEWAY';



INSERT INTO transactions
(transaction_id, amount, payment_status, payment_date, source)
VALUES
('TXN002', 750.00, 'SUCCESS', '2026-12-04', 'INTERNAL');
SELECT * FROM transactions;

SELECT 
	internal.transaction_id,
    internal.amount
FROM transactions AS internal
LEFT JOIN transactions AS gateway
	ON internal.transaction_id = gateway.transaction_id
    AND gateway.source = 'GATEWAY'
WHERE internal.source = 'INTERNAL'
AND gateway.transaction_id IS NULL;

INSERT INTO transactions
(transaction_id, amount, payment_status, payment_date, source)
VALUES
('TXN004', 900.00, 'SUCCESS', '2026-12-04', 'GATEWAY');

SELECT * FROM transactions;


SELECT
	gateway.transaction_id,
    gateway.amount
FROM transactions AS gateway
LEFT JOIN transactions AS internal
	ON gateway.transaction_id = internal.transaction_id
    AND internal.source = 'INTERNAL'
WHERE gateway.source = 'GATEWAY'
AND internal.transaction_id IS NULL;

INSERT INTO transactions
(transaction_id, amount, payment_status, payment_date, source)
VALUES
('TXN002', 750.00, 'SUCCESS', '2026-12-04', 'INTERNAL');

SELECT * FROM transactions;

SELECT 
	transaction_id,
    source,
    COUNT(*) AS duplicate_count
FROM transactions
GROUP BY transaction_id , source
HAVING COUNT(*) > 1;

INSERT INTO transactions
(transaction_id, amount,payment_status,payment_date, source)
VALUES
('TXN010',1000.00 , 'SUCCESS', '2026-12-05' , 'INTERNAL');

INSERT INTO transactions
(transaction_id, amount,payment_status,payment_date, source)
VALUES
('TXN010',1000.00 , 'SUCCESS', '2026-12-07' , 'GATEWAY');

SELECT *
FROM transactions
WHERE transaction_id = 'TXN010';

SELECT
	internal.transaction_id,
    internal.payment_date AS internal_date,
    gateway.payment_date AS gateway_date,
    CASE
		WHEN internal.payment_date = gateway.payment_date
		THEN 'MATCHED'
		ELSE 'DATE_MISMATCH'
	END AS date_status
FROM transactions AS internal
JOIN transactions AS gateway
	ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
AND gateway.source = 'GATEWAY'
AND internal.transaction_id = 'TXN010';

SELECT
	internal.transaction_id,
    internal.payment_status AS internal_status,
    gateway.payment_status AS gateway_status,
CASE 
	WHEN internal.payment_status != gateway.payment_status
    THEN 'STATUS_MISMATCH'
    ELSE 'MATCHED'
END AS reconciliation_status
FROM transactions AS internal
JOIN transactions AS gateway
	ON internal.transaction_id = gateway.transaction_id
WHERE internal.source = 'INTERNAL'
AND gateway.source = 'GATEWAY'
AND internal.transaction_id = 'TXN010';

UPDATE transactions
SET payment_status = 'FAILED'
WHERE id = 7;

SELECT id, transaction_id, payment_status, source
FROM transactions
WHERE transaction_id = 'TXN010';

INSERT INTO transactions
(transaction_id, amount,payment_status,payment_date, source)
VALUES
('TXN020', 500.00, 'SUCCESS', '2026-12-06', 'INTERNAL'),
('TXN020', 700.00, 'SUCCESS', '2026-12-06', 'INTERNAL'),
('TXN020', 500.00, 'SUCCESS', '2026-12-06', 'GATEWAY');

SELECT 
	transaction_id,
    source,
    COUNT(*) AS duplicate_count
FROM transactions
GROUP BY transaction_id, source
HAVING COUNT(*) > 1;

SELECT *
FROM transactions
WHERE payment_status IS NULL;

SELECT *
FROM transactions
WHERE transaction_id IS NULL
   OR transaction_id = '';
   
SELECT AVG(amount)
FROM transactions;

SELECT transaction_id, amount, source
FROM transactions
WHERE amount > (
    SELECT AVG(amount)
    FROM transactions
);

SELECT source
FROM transactions
WHERE amount > 900;

SELECT transaction_id, amount, source
FROM transactions
WHERE source IN (
    SELECT source
    FROM transactions
    WHERE amount > 900
);
SELECT transaction_id, amount, source
FROM transactions
WHERE source NOT IN (
    SELECT source
    FROM transactions
    WHERE amount > 900
);
SELECT transaction_id
FROM transactions AS gateway
WHERE gateway.transaction_id = 'TXN001'
AND gateway.source = 'GATEWAY';


SELECT 
	internal.transaction_id,
    internal.amount,
    internal.source
FROM 	transactions AS internal
WHERE internal.source = 'INTERNAL'
AND EXISTS (
	SELECT 1
    FROM transactions AS gateway
    WHERE gateway.transaction_id = internal.transaction_id
    AND gateway.source = 'GATEWAY'
);
SELECT
    internal.transaction_id,
    internal.amount,
    internal.source
FROM transactions AS internal
WHERE internal.source = 'INTERNAL'
AND NOT EXISTS (
    SELECT 1
    FROM transactions AS gateway
    WHERE gateway.transaction_id = internal.transaction_id
    AND gateway.source = 'GATEWAY'
);
SELECT *
FROM (
	SELECT source, AVG(amount) AS average_amount
	FROM transactions
	GROUP BY source
) AS source_summary;

SELECT
    transaction_id,
    amount,
    source,
    (
        SELECT AVG(amount)
        FROM transactions
    ) AS overall_average
FROM transactions;

SELECT transaction_id,amount,source
FROM transactions

WHERE amount > (
	SELECT avg(amount)
    FROM transactions
);

SELECT internal.transaction_id,
	internal.amount,
    internal.source
FROM transactions AS internal
WHERE internal.source = 'INTERNAL'
AND EXISTS (
	SELECT 1
    FROM transactions AS gateway
    WHERE gateway.transaction_id = internal.transaction_id
    AND gateway.source = 'GATEWAY'
);

SELECT transaction_id,amount,source
FROM transactions
WHERE source IN (
	SELECT source
    FROM transactions
    WHERE amount > 900
);

SELECT *
FROM (
	SELECT source, AVG(amount) AS average_amount
    FROM transactions
    GROUP BY source
) AS source_summary;
	
SELECT 
	transaction_id,
    amount,
    source,
    (
		SELECT AVG(amount)
		FROM transactions
		) AS overall_average 
FROM transactions ;

WITH source_summary AS (
    SELECT
        source,
        AVG(amount) AS average_amount
    FROM transactions
    GROUP BY source
)
SELECT *
FROM source_summary;

WITH high_value_transactions AS (
    SELECT transaction_id, amount, source
    FROM transactions
    WHERE amount > 705
)
SELECT *
FROM high_value_transactions;

WITH gateway_transactions AS(
	SELECT transaction_id
    From transactions
    WHERE source = 'GATEWAY'
)
SELECT transaction_id,amount,source
FROM transactions
WHERE source = 'INTERNAL'
AND transaction_id IN (
    SELECT transaction_id
    FROM gateway_transactions
    );
    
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
	COUNT(*) AS mismatch_count
FROM internal_transactions

INNER JOIN gateway_transactions
	ON internal_transactions.transaction_id =
    gateway_transactions.transaction_id 
    WHERE internal_transactions.amount <>
      gateway_transactions.amount
	GROUP BY internal_transactions.transaction_id
    HAVING COUNT(*) > 1;
    
    
WITH high_values_transactions AS (
	SELECT transaction_id,amount,source
    FROM transactions
    WHERE amount > 500
    )
SELECT *
FROM high_values_transactions;


WITH internal_transactions AS (
   SELECT transaction_id,amount,source
   FROM transactions
   WHERE source = 'INTERNAL'
),
gateway_transactions AS (
    SELECT transaction_id,amount,source
   FROM transactions
   WHERE source = 'GATEWAY'
)
SELECT 
	internal_transactions.transaction_id,
	internal_transactions.amount AS internal_amount,
	gateway_transactions.amount AS gateway_amount,
CASE
    WHEN internal_transactions.amount =
         gateway_transactions.amount
    THEN 'MATCHED'
    ELSE 'AMOUNT_MISMATCH'
END AS reconciliation_status
FROM internal_transactions
INNER JOIN gateway_transactions
    ON internal_transactions.transaction_id =
       gateway_transactions.transaction_id
       WHERE internal_transactions.amount <>
      gateway_transactions.amount;
      
use reconcilex;
-- SELECT
--     transaction_id,
--     amount,
--     source,
--     ROW_NUMBER() OVER (
--         PARTITION BY source
--         ORDER BY amount DESC
--     ) AS row_num
-- FROM transactions;
-- WITH numbered_transactions AS (
-- 	SELECT
-- 		transaction_id,
-- 		amount,
-- 		source,
-- 		ROW_NUMBER() OVER (
-- 			PARTITION BY transaction_id, source
-- 			ORDER BY id
--             
-- 		) AS row_num
-- 		FROM transactions

-- )
-- SELECT * 
-- FROM numbered_transactions
-- WHERE row_num >1;
-- SELECT
--     transaction_id,
--     amount,
--     source,
--     RANK() OVER (
--         PARTITION BY source
--         ORDER BY amount DESC
--     ) AS transaction_rank
-- FROM transactions;
-- SELECT
--     transaction_id,
--     amount,
--     source,
--     DENSE_RANK() OVER (
--         PARTITION BY source
--         ORDER BY amount DESC
--     ) AS dense_rank_num
-- FROM transactions;
WITH numbered_transactions AS (
	SELECT
		id,
		transaction_id,
		amount,
		source,
		ROW_NUMBER() OVER (
			PARTITION BY transaction_id, source
			ORDER BY id DESC
		) AS row_num
	FROM transactions
)
SELECT *
FROM numbered_transactions 
WHERE row_num = 1;
SHOW INDEX FROM transactions;
CREATE INDEX idx_transaction_id
ON transactions(transaction_id);
EXPLAIN
SELECT *
FROM transactions
WHERE transaction_id = 'TXN001';
CREATE INDEX idx_transaction_source
ON transactions(transaction_id, source);

START TRANSACTION;
INSERT INTO transactions
(transaction_id, amount,payment_status, payment_date, source)
VALUES
('TXN999',1000.00,'SUCCESS','2026-12-26','INTERNAL');

SELECT *
FROM transactions
WHERE transaction_id = 'TXN999';
ROLLBACK;

START TRANSACTION;

INSERT INTO transactions
(transaction_id, amount, payment_status, payment_date, source)
VALUES
('TXN998', 1500.00, 'SUCCESS', '2026-12-26', 'INTERNAL');

COMMIT;
SELECT *
FROM transactions
WHERE transaction_id = 'TXN998';

