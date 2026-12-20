-- Учебные данные для пустой схемы.
BEGIN;
INSERT INTO hall (name, opens_at, closes_at, description) VALUES
    ('Основной зал', '11:00', '23:00', 'Первый этаж'),
    ('Тихий зал', '12:00', '22:00', 'Отдельное помещение');

INSERT INTO dining_table (hall_id, table_no, capacity, table_type)
SELECT id, 1, 4, 'window' FROM hall WHERE name = 'Основной зал'
UNION ALL SELECT id, 2, 6, 'standard' FROM hall WHERE name = 'Основной зал'
UNION ALL SELECT id, 1, 2, 'standard' FROM hall WHERE name = 'Тихий зал'
UNION ALL SELECT id, 2, 8, 'vip' FROM hall WHERE name = 'Тихий зал';

INSERT INTO employee (employee_no, last_name, first_name, position, hall_id)
SELECT 'W-001', 'Учебный', 'Официант 1', 'waiter', id FROM hall WHERE name = 'Основной зал'
UNION ALL SELECT 'W-002', 'Учебный', 'Официант 2', 'waiter', id FROM hall WHERE name = 'Тихий зал'
UNION ALL SELECT 'A-001', 'Учебный', 'Администратор', 'admin', NULL::bigint;

INSERT INTO guest (phone, last_name, first_name) VALUES
    ('+12025550101', 'Учебный', 'Гость 1'),
    ('+12025550102', 'Учебный', 'Гость 2'),
    ('+12025550103', 'Учебный', 'Гость 3');

SELECT create_reservation(
    (SELECT id FROM guest WHERE phone = '+12025550101'),
    (SELECT t.id FROM dining_table t JOIN hall h ON h.id = t.hall_id
     WHERE h.name = 'Основной зал' AND t.table_no = 1),
    (SELECT id FROM employee WHERE employee_no = 'W-001'),
    date_trunc('day', localtimestamp) + interval '1 day 18 hours', 3
);
SELECT create_reservation(
    (SELECT id FROM guest WHERE phone = '+12025550102'),
    (SELECT t.id FROM dining_table t JOIN hall h ON h.id = t.hall_id
     WHERE h.name = 'Тихий зал' AND t.table_no = 2),
    (SELECT id FROM employee WHERE employee_no = 'W-002'),
    date_trunc('day', localtimestamp) + interval '1 day 19 hours', 6,
    date_trunc('day', localtimestamp) + interval '1 day 20 hours 30 minutes'
);
COMMIT;
