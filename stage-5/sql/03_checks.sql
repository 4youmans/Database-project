-- Проверки выполняются после 00_schema.sql и 01_seed.sql.
-- Все изменения теста откатываются.
BEGIN;
DO $$
DECLARE
    g bigint;
    t bigint;
    w bigint;
    other_w bigint;
    booking bigint;
    moment timestamp := date_trunc('day', localtimestamp) + interval '5 days 18 hours';
BEGIN
    SELECT id INTO STRICT g FROM guest WHERE phone = '+12025550103';
    SELECT t1.id INTO STRICT t FROM dining_table t1 JOIN hall h ON h.id = t1.hall_id
    WHERE h.name = 'Основной зал' AND t1.table_no = 1;
    SELECT id INTO STRICT w FROM employee WHERE employee_no = 'W-001';
    SELECT id INTO STRICT other_w FROM employee WHERE employee_no = 'W-002';

    booking := create_reservation(g, t, w, moment, 3);
    IF EXISTS (SELECT 1 FROM find_available_tables(moment, moment + interval '2 hours', 3)
               WHERE table_id = t) THEN
        RAISE EXCEPTION 'Занятый столик попал в результат поиска';
    END IF;

    BEGIN
        PERFORM create_reservation(g, t, w, moment + interval '1 hour', 2);
        RAISE EXCEPTION 'Пересечение не отклонено';
    EXCEPTION WHEN exclusion_violation THEN NULL;
    END;

    -- Соседние интервалы разрешены.
    PERFORM create_reservation(g, t, w, moment + interval '2 hours', 2);
    UPDATE reservation SET status = 'cancelled' WHERE id = booking;
    PERFORM create_reservation(g, t, w, moment, 2);

    BEGIN
        PERFORM create_reservation(g, t, w, moment + interval '5 hours', 5);
        RAISE EXCEPTION 'Превышение вместимости не отклонено';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM create_reservation(g, t, other_w, moment + interval '5 hours', 2);
        RAISE EXCEPTION 'Официант другого зала не отклонён';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM create_reservation(g, t, w, localtimestamp - interval '1 day', 2);
        RAISE EXCEPTION 'Прошедшее время не отклонено';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        PERFORM create_reservation(g, t, w, moment + interval '5 hours', 2,
                                   moment + interval '5 hours 30 minutes');
        RAISE EXCEPTION 'Короткая длительность не отклонена';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE reservation SET status = 'seated' WHERE id = booking;
        RAISE EXCEPTION 'Возврат отменённой брони не отклонён';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        UPDATE dining_table SET capacity = 1 WHERE id = t;
        RAISE EXCEPTION 'Уменьшение вместимости не отклонено';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    UPDATE dining_table SET is_available = false WHERE id = t;
    BEGIN
        PERFORM create_reservation(g, t, w, moment + interval '5 hours', 2);
        RAISE EXCEPTION 'Недоступный столик не отклонён';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    UPDATE dining_table SET is_available = true WHERE id = t;
    booking := create_reservation(g, t, w, moment + interval '8 hours', 2);
    UPDATE reservation SET status = 'seated' WHERE id = booking;
    UPDATE reservation SET status = 'completed' WHERE id = booking;
    IF NOT EXISTS (SELECT 1 FROM reservation WHERE id = booking AND status = 'completed') THEN
        RAISE EXCEPTION 'Завершение визита не выполнено';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM hall_daily_load(moment::date) WHERE booking_count > 0) THEN
        RAISE EXCEPTION 'Отчёт не содержит тестовых броней';
    END IF;
    RAISE NOTICE 'Проверки бронирования пройдены';
END;
$$;
ROLLBACK;
