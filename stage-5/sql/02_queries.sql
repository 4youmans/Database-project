-- 1. Свободные столики завтра с 18:00 до 20:00 для трёх гостей.
SELECT * FROM find_available_tables(
    date_trunc('day', localtimestamp) + interval '1 day 18 hours',
    date_trunc('day', localtimestamp) + interval '1 day 20 hours',
    3
);

-- 2. Брони гостя по телефону.
SELECT r.id, r.starts_at, r.ends_at, r.status, h.name AS hall, t.table_no
FROM reservation r
JOIN guest g ON g.id = r.guest_id
JOIN dining_table t ON t.id = r.table_id
JOIN hall h ON h.id = t.hall_id
WHERE g.phone = '+12025550101'
ORDER BY r.starts_at DESC;

-- 3. Загрузка залов завтра.
SELECT * FROM hall_daily_load(current_date + 1);

-- 4. Число неотменённых броней по официантам за следующий день.
SELECT e.employee_no, e.first_name, e.last_name, count(r.id) AS booking_count
FROM employee e
LEFT JOIN reservation r ON r.waiter_id = e.id
    AND r.status <> 'cancelled'
    AND r.starts_at >= current_date + 1
    AND r.starts_at < current_date + 2
WHERE e.position = 'waiter'
GROUP BY e.id, e.employee_no, e.first_name, e.last_name
ORDER BY e.employee_no;

-- 5. Проверка занятости конкретного столика на интервале.
SELECT NOT EXISTS (
    SELECT 1 FROM reservation r
    JOIN dining_table t ON t.id = r.table_id
    JOIN hall h ON h.id = t.hall_id
    WHERE h.name = 'Основной зал' AND t.table_no = 1
      AND r.status IN ('confirmed', 'seated')
      AND tsrange(r.starts_at, r.ends_at, '[)') && tsrange(
          date_trunc('day', localtimestamp) + interval '1 day 18 hours',
          date_trunc('day', localtimestamp) + interval '1 day 20 hours', '[)'
      )
) AS interval_is_free;
