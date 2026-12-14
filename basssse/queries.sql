-- 1. Цепочка JOIN из 3 таблиц: проживающие дети, группа и воспитатель
SELECT c.child_id, c.full_name AS child_name, g.group_name, g.room_number, s.full_name AS curator_name
FROM children c
JOIN groups g ON c.group_id = g.group_id
JOIN staff s ON c.curator_id = s.staff_id
WHERE c.departure_date IS NULL
ORDER BY g.group_id, c.full_name;

-- 2. Второй JOIN: история кружков и выдач с возрастом ребёнка
SELECT c.full_name AS child_name, EXTRACT(YEAR FROM AGE(CURRENT_DATE, c.birth_date)) AS age_years, a.activity_type, a.event_date, a.cost_or_allowance
FROM activities_log a
JOIN children c ON a.child_id = c.child_id
ORDER BY a.event_date DESC;

-- 3. GROUP BY + COUNT: текущая заполненность групп
SELECT g.group_name, g.capacity, COUNT(c.child_id) AS current_children, (g.capacity - COUNT(c.child_id)) AS free_beds
FROM groups g
LEFT JOIN children c ON g.group_id = c.group_id AND c.departure_date IS NULL
GROUP BY g.group_id, g.group_name, g.capacity
ORDER BY current_children DESC;

-- 4. GROUP BY + HAVING: группы, где проживает 3 и более детей
SELECT g.group_name, COUNT(c.child_id) AS children_count
FROM groups g
JOIN children c ON g.group_id = c.group_id
WHERE c.departure_date IS NULL
GROUP BY g.group_id, g.group_name
HAVING COUNT(c.child_id) >= 3;

-- 5. LIKE + сортировка по двум колонкам
SELECT child_id, full_name, group_id, birth_date
FROM children
WHERE full_name ILIKE '%ов%'
ORDER BY group_id ASC, birth_date ASC;

-- 6. CTE: воспитанники с расходами выше среднего платного чека
WITH avg_expense AS (
    SELECT AVG(cost_or_allowance) AS mean_cost
    FROM activities_log
    WHERE cost_or_allowance > 0
)
SELECT c.full_name, a.activity_type, a.cost_or_allowance, ROUND((SELECT mean_cost FROM avg_expense), 2) AS avg_cost
FROM activities_log a
JOIN children c ON a.child_id = c.child_id
WHERE a.cost_or_allowance > (SELECT mean_cost FROM avg_expense);

-- 7. Представления (VIEW): 3 вида-меню и 1 вид-форма
CREATE OR REPLACE VIEW v_current_children AS
SELECT c.child_id, c.full_name, c.birth_date, g.group_name, s.full_name AS curator_name
FROM children c
JOIN groups g ON c.group_id = g.group_id
JOIN staff s ON c.curator_id = s.staff_id
WHERE c.departure_date IS NULL;

CREATE OR REPLACE VIEW v_group_occupancy AS
SELECT g.group_id, g.group_name, g.room_number, g.capacity, COUNT(c.child_id) AS occupied
FROM groups g
LEFT JOIN children c ON g.group_id = c.group_id AND c.departure_date IS NULL
GROUP BY g.group_id, g.group_name, g.room_number, g.capacity;

CREATE OR REPLACE VIEW v_staff_workload AS
SELECT s.staff_id, s.full_name, s.position, COUNT(c.child_id) AS assigned_children_count
FROM staff s
LEFT JOIN children c ON s.staff_id = c.curator_id AND c.departure_date IS NULL
GROUP BY s.staff_id, s.full_name, s.position;

CREATE OR REPLACE VIEW v_formatted_expenses_report AS
SELECT a.log_id AS "ID", c.full_name AS "Воспитанник", a.activity_type AS "Событие", TO_CHAR(a.event_date, 'DD.MM.YYYY') AS "Дата", ROUND(a.cost_or_allowance, 0) || ' руб.' AS "Сумма"
FROM activities_log a
JOIN children c ON a.child_id = c.child_id
ORDER BY a.event_date DESC;

SELECT * FROM v_formatted_expenses_report;

-- 8. Индекс и проверка плана выполнения (EXPLAIN)
EXPLAIN SELECT * FROM activities_log WHERE event_date = '2026-12-05';
CREATE INDEX IF NOT EXISTS idx_activities_event_date ON activities_log(event_date);
SET enable_seqscan = OFF;
EXPLAIN SELECT * FROM activities_log WHERE event_date = '2026-12-05';
SET enable_seqscan = ON;

-- 9. Правило двух шагов (сначала SELECT, затем UPDATE и откат для повторного запуска)
SELECT staff_id, full_name, salary AS old_salary, ROUND(salary * 1.10, 2) AS new_salary
FROM staff
WHERE position = 'Воспитатель';

UPDATE staff SET salary = ROUND(salary * 1.10, 2) WHERE position = 'Воспитатель';
UPDATE staff SET salary = ROUND(salary / 1.10, 2) WHERE position = 'Воспитатель';
