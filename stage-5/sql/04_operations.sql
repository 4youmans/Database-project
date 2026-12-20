-- Пример полного цикла. Все изменения откатываются в конце.
BEGIN;
DO $$
DECLARE
    g bigint;
    t bigint;
    w bigint;
    r bigint;
    start_time timestamp := date_trunc('day', localtimestamp) + interval '7 days 17 hours';
BEGIN
    SELECT id INTO STRICT g FROM guest WHERE phone = '+12025550103';
    SELECT dt.id INTO STRICT t FROM dining_table dt JOIN hall h ON h.id = dt.hall_id
    WHERE h.name = 'Основной зал' AND dt.table_no = 1;
    SELECT id INTO STRICT w FROM employee WHERE employee_no = 'W-001';

    r := create_reservation(g, t, w, start_time, 3);
    RAISE NOTICE 'Создана бронь %', r;

    UPDATE reservation
    SET starts_at = start_time + interval '1 hour',
        ends_at = start_time + interval '3 hours'
    WHERE id = r AND status = 'confirmed';
    UPDATE reservation SET status = 'cancelled' WHERE id = r;

    r := create_reservation(g, t, w, start_time, 2);
    UPDATE reservation SET status = 'seated' WHERE id = r;
    UPDATE reservation SET status = 'completed' WHERE id = r;
    RAISE NOTICE 'Визит по брони % завершён', r;
END;
$$;
ROLLBACK;
