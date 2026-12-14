-- ============================================================================
-- ЧЕКПОИНТ 1: Очистка (идемпотентность) и создание структуры БД "Детский дом"
-- СУБД: PostgreSQL
-- ============================================================================

-- Удаляем таблицы строго в обратном порядке зависимостей
DROP TABLE IF EXISTS children_backup;
DROP TABLE IF EXISTS activities_log;
DROP TABLE IF EXISTS children;
DROP TABLE IF EXISTS staff;
DROP TABLE IF EXISTS groups;

-- 1. Таблица групп/отрядов
CREATE TABLE groups (
    group_id SERIAL PRIMARY KEY,
    group_name VARCHAR(50) NOT NULL UNIQUE,
    room_number VARCHAR(20) NOT NULL,
    capacity INT NOT NULL CHECK (capacity > 0 AND capacity <= 15)
);

-- 2. Таблица сотрудников/воспитателей
CREATE TABLE staff (
    staff_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL DEFAULT 'Воспитатель',
    phone VARCHAR(20) NOT NULL UNIQUE, -- Чувствительная колонка для Чекпоинта 4
    salary NUMERIC(10, 2) NOT NULL CHECK (salary >= 19242.00)
);

-- 3. Главная таблица воспитанников
CREATE TABLE children (
    child_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    birth_date DATE NOT NULL,
    admission_date DATE NOT NULL,
    -- Осмысленный NULL: если NULL, ребёнок всё ещё проживает в детском доме
    departure_date DATE NULL,
    group_id INT NOT NULL REFERENCES groups(group_id) ON DELETE RESTRICT,
    curator_id INT NOT NULL REFERENCES staff(staff_id) ON DELETE RESTRICT,
    CONSTRAINT chk_dates CHECK (admission_date >= birth_date AND (departure_date IS NULL OR departure_date >= admission_date))
);

-- 4. Журнал кружков, медосмотров и выдачи материального обеспечения
CREATE TABLE activities_log (
    log_id SERIAL PRIMARY KEY,
    child_id INT NOT NULL REFERENCES children(child_id) ON DELETE CASCADE,
    activity_type VARCHAR(100) NOT NULL,
    event_date DATE NOT NULL,
    cost_or_allowance NUMERIC(10, 2) NOT NULL DEFAULT 0.00 CHECK (cost_or_allowance >= 0)
);

-- ============================================================================
-- ЧЕКПОИНТ 2: Наполнение данными (минимум 15 строк в главной, по 5 в остальных)
-- ============================================================================

-- Наполняем группы (5 строк)
INSERT INTO groups (group_name, room_number, capacity) VALUES
('Солнышко (младшая)', '101-А', 10),
('Ромашка (дошкольная)', '102-Б', 12),
('Юность (средняя)', '201-А', 14),
('Парус (подростковая)', '204-В', 15),
('Выпускник (старшая)', '301-А', 10);

-- Наполняем сотрудников (5 строк)
INSERT INTO staff (full_name, position, phone, salary) VALUES
('Иванова Елена Сергеевна', 'Старший воспитатель', '+7-918-111-22-33', 45000.00),
('Петров Алексей Николаевич', 'Воспитатель', '+7-918-222-33-44', 38500.00),
('Смирнова Ольга Викторовна', 'Воспитатель', '+7-918-333-44-55', 39000.00),
('Козлова Наталья Дмитриевна', 'Педагог-психолог', '+7-918-444-55-66', 42000.00),
('Морозов Дмитрий Андреевич', 'Социальный педагог', '+7-918-555-66-77', 40500.00);

-- Наполняем воспитанников (15 строк)
-- Примечание по NULL: departure_date = NULL означает, что воспитанник продолжает
-- проживать в учреждении (в отличие от 0 или пустой строки, дата выпуска ещё не наступила).
INSERT INTO children (full_name, birth_date, admission_date, departure_date, group_id, curator_id) VALUES
('Соколов Артём Максимович', '2019-04-12', '2022-09-01', NULL, 1, 1),
('Волкова Дарья Ильинична', '2020-08-23', '2023-02-15', NULL, 1, 1),
('Зайцев Кирилл Олегович', '2018-11-05', '2021-06-10', NULL, 2, 3),
('Лебедева София Андреевна', '2018-03-19', '2021-08-20', '2024-05-12', 2, 3),
('Новиков Максим Сергеевич', '2017-07-30', '2020-11-11', NULL, 2, 3),
('Фёдорова Мария Павловна', '2015-01-14', '2019-03-04', NULL, 3, 2),
('Васильев Егор Романович', '2014-09-28', '2018-10-15', NULL, 3, 2),
('Павлова Анна Денисовна', '2015-12-02', '2020-01-22', NULL, 3, 2),
('Семёнов Никита Артёмович', '2013-05-17', '2017-04-18', '2023-12-01', 3, 2),
('Голубева Виктория Алексеевна', '2012-02-09', '2016-09-05', NULL, 4, 4),
('Виноградов Илья Владимирович', '2011-10-21', '2015-11-30', NULL, 4, 4),
('Богданова Полина Евгеньевна', '2012-06-15', '2018-02-14', NULL, 4, 4),
('Воробьёв Даниил Константинович', '2010-08-03', '2014-05-19', NULL, 4, 4),
('Кузнецов Тимофей Михайлович', '2009-03-25', '2013-07-08', NULL, 5, 5),
('Попова Елизавета Станиславовна', '2008-12-11', '2012-10-01', '2025-06-30', 5, 5);

-- Наполняем журнал активностей и расходов (7 строк)
INSERT INTO activities_log (child_id, activity_type, event_date, cost_or_allowance) VALUES
(1, 'Логопедическое занятие', '2026-11-10', 0.00),
(3, 'Кружок рисования (набор красок)', '2026-11-15', 1450.50),
(6, 'Секция плавания (абонемент)', '2026-11-20', 3200.00),
(7, 'Плановый медосмотр', '2026-11-25', 0.00),
(10, 'Кружок робототехники', '2026-12-01', 4500.00),
(12, 'Выдача зимней одежды и обуви', '2026-12-05', 12800.00),
(14, 'Подготовительные курсы к колледжу', '2026-12-10', 5500.00);

-- ============================================================================
-- Резервная копия (Чекпоинт 2) и проверка количества строк
-- ============================================================================

CREATE TABLE children_backup AS
SELECT * FROM children WHERE 1=0;

INSERT INTO children_backup
SELECT * FROM children;

SELECT 'groups' AS table_name, COUNT(*) AS row_count FROM groups
UNION ALL
SELECT 'staff', COUNT(*) FROM staff
UNION ALL
SELECT 'children', COUNT(*) FROM children
UNION ALL
SELECT 'activities_log', COUNT(*) FROM activities_log
UNION ALL
SELECT 'children_backup', COUNT(*) FROM children_backup;

/*
Ожидаемый результат проверки SELECT COUNT(*):
table_name      | row_count
----------------+----------
groups          | 5
staff           | 5
children        | 15
activities_log  | 7
children_backup | 15
*/

-- ============================================================================
-- ПРОВЕРКА ЩИТА ОГРАНИЧЕНИЙ (раскомментируйте по одному для скриншотов/логов)
-- ============================================================================

-- 1. Нарушение NOT NULL:
-- INSERT INTO groups (group_name, room_number, capacity) VALUES (NULL, '404', 10);
-- Ошибка: ERROR: null value in column "group_name" of relation "groups" violates not-null constraint

-- 2. Нарушение UNIQUE:
-- INSERT INTO staff (full_name, phone, salary) VALUES ('Тестов Тест', '+7-918-111-22-33', 25000);
-- Ошибка: ERROR: duplicate key value violates unique constraint "staff_phone_key"

-- 3. Нарушение CHECK:
-- INSERT INTO activities_log (child_id, activity_type, event_date, cost_or_allowance) VALUES (1, 'Тест', '2026-12-12', -500);
-- Ошибка: ERROR: new row for relation "activities_log" violates check constraint "activities_log_cost_or_allowance_check"

-- 4. Нарушение FOREIGN KEY (попытка привязать ребёнка к несуществующей группе):
-- INSERT INTO children (full_name, birth_date, admission_date, group_id, curator_id) VALUES ('Тестов Ребёнок', '2018-01-01', '2020-01-01', 999, 1);
-- Ошибка: ERROR: insert or update on table "children" violates foreign key constraint "children_group_id_fkey"

-- 5. Нарушение ON DELETE RESTRICT (попытка удалить группу, в которой есть дети):
-- DELETE FROM groups WHERE group_id = 1;
-- Ошибка: ERROR: update or delete on table "groups" violates foreign key constraint "children_group_id_fkey" on table "children"
