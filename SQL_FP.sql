CREATE DATABASE Customers_transactions;
UPDATE customers SET Gender=NULL 
WHERE Gender='';
UPDATE customers SET Age=NULL 
WHERE Age='';
ALTER TABLE customers MODIFY Age INT NULL;
SELECT * FROM customers;

CREATE TABLE Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL (10,3),
Sum_payment DECIMAL (10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ',' 
LINES TERMINATED BY ';;;\r\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';
#  'C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\'

SELECT * FROM Transactions;

/*нужно вывести:
1.	список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, средний чек за период с 01.06.2015 по 01.06.2016, средняя сумма покупок за месяц, количество всех операций по клиенту за период;информацию в разрезе месяцев:
2.	
a)	средняя сумма чека в месяц;
b)	среднее количество операций в месяц;
c)	среднее количество клиентов, которые совершали операции;
d)	долю от общего количества операций за год и долю в месяц от общей суммы операций;
e)	вывести % соотношение M/F/NA в каждом месяце с их долей затрат;
3.  возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.*/

# 1 Задание
SELECT 
    ID_client,
    AVG(Sum_payment) AS avg_check_year,
    SUM(Sum_payment) / 12 AS avg_monthly_spend,
    COUNT(Id_check) AS total_operations
FROM Transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 12;

# 2 Задание 
SELECT 
    -- Группируем по месяцам
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    -- 1. Средний чек в месяц
    AVG(Sum_payment) AS avg_check_monthly,
    -- 2. Среднее количество операций на одного клиента в этом месяце
    COUNT(id_check) / COUNT(DISTINCT ID_client) AS avg_ops_per_client,
    -- 3. Количество уникальных клиентов в месяце
    COUNT(DISTINCT ID_client) AS unique_clients_count,
    -- 4. Доля операций месяца от общего кол-ва за год (%)
    COUNT(id_check) * 100.0 / (SELECT COUNT(*) FROM Transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01') AS ops_share_pct,
    -- 5. Доля суммы месяца от общей суммы за год (%)
    SUM(Sum_payment) * 100.0 / (SELECT SUM(Sum_payment) FROM Transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01') AS sum_share_pct
FROM Transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month
ORDER BY month;


SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    c.Gender,
    -- 1. % соотношение по количеству операций в этом месяце
    COUNT(t.id_check) * 100.0 / SUM(COUNT(t.id_check)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) AS ops_gender_pct,
    -- 2. Доля затрат этого пола в общей сумме месяца (%)
    SUM(t.Sum_payment) * 100.0 / SUM(SUM(t.Sum_payment)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) AS spend_gender_share_pct
FROM Transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month, c.Gender
ORDER BY month, c.Gender;

# 3 Задание 

SELECT 
    CASE 
        WHEN c.Age IS NULL THEN 'No Info'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END AS age_group,
   
    CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter,
    -- Общие показатели
    SUM(t.Sum_payment) AS total_sum,
    COUNT(t.id_check) AS total_ops,
    AVG(t.Sum_payment) AS avg_check,
    
    SUM(t.Sum_payment) * 100.0 / SUM(SUM(t.Sum_payment)) OVER(PARTITION BY CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new))) AS spend_share_pct
FROM Transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY age_group, quarter
ORDER BY quarter, age_group;