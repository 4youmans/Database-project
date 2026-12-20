-- Бронирование столиков. PostgreSQL.
CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TABLE hall (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    opens_at time NOT NULL,
    closes_at time NOT NULL,
    description text,
    CONSTRAINT hall_day_hours CHECK (closes_at > opens_at)
);

CREATE TABLE guest (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    phone text NOT NULL UNIQUE CHECK (btrim(phone) <> ''),
    last_name text NOT NULL CHECK (btrim(last_name) <> ''),
    first_name text NOT NULL CHECK (btrim(first_name) <> ''),
    middle_name text,
    registered_on date NOT NULL DEFAULT current_date
);

CREATE TABLE dining_table (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hall_id bigint NOT NULL REFERENCES hall(id),
    table_no integer NOT NULL CHECK (table_no > 0),
    capacity integer NOT NULL CHECK (capacity > 0),
    table_type text NOT NULL CHECK (table_type IN ('vip', 'window', 'standard')),
    is_available boolean NOT NULL DEFAULT true,
    UNIQUE (hall_id, table_no)
);

CREATE TABLE employee (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_no text NOT NULL UNIQUE CHECK (btrim(employee_no) <> ''),
    last_name text NOT NULL CHECK (btrim(last_name) <> ''),
    first_name text NOT NULL CHECK (btrim(first_name) <> ''),
    middle_name text,
    position text NOT NULL CHECK (position IN ('waiter', 'admin')),
    hall_id bigint REFERENCES hall(id),
    CONSTRAINT employee_hall_by_position CHECK (
        (position = 'waiter' AND hall_id IS NOT NULL)
        OR (position = 'admin' AND hall_id IS NULL)
    )
);

CREATE TABLE reservation (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    guest_id bigint NOT NULL REFERENCES guest(id),
    table_id bigint NOT NULL REFERENCES dining_table(id),
    waiter_id bigint NOT NULL REFERENCES employee(id),
    starts_at timestamp NOT NULL,
    ends_at timestamp NOT NULL,
    party_size integer NOT NULL CHECK (party_size > 0),
    status text NOT NULL DEFAULT 'confirmed'
        CHECK (status IN ('confirmed', 'seated', 'completed', 'cancelled')),
    note text,
    created_at timestamp NOT NULL DEFAULT localtimestamp,
    CONSTRAINT reservation_duration CHECK (
        ends_at - starts_at BETWEEN interval '60 minutes' AND interval '240 minutes'
    ),
    CONSTRAINT reservation_no_overlap EXCLUDE USING gist (
        table_id WITH =,
        tsrange(starts_at, ends_at, '[)') WITH &&
    ) WHERE (status IN ('confirmed', 'seated'))
);

CREATE INDEX reservation_guest_time ON reservation (guest_id, starts_at DESC);
CREATE INDEX reservation_waiter_time ON reservation (waiter_id, starts_at);
CREATE INDEX reservation_table_time ON reservation (table_id, starts_at);
CREATE INDEX employee_hall ON employee (hall_id) WHERE hall_id IS NOT NULL;

-- Проверка связей, вместимости и переходов состояния.
CREATE FUNCTION check_reservation() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    t dining_table%ROWTYPE;
    e employee%ROWTYPE;
    new_slot boolean := true;
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.status <> 'confirmed' THEN
            RAISE EXCEPTION 'Новая бронь должна быть подтверждена' USING ERRCODE = '23514';
        END IF;
    ELSE
        new_slot := NEW.table_id IS DISTINCT FROM OLD.table_id
                 OR NEW.starts_at IS DISTINCT FROM OLD.starts_at
                 OR NEW.ends_at IS DISTINCT FROM OLD.ends_at;
        IF NEW.created_at IS DISTINCT FROM OLD.created_at THEN
            RAISE EXCEPTION 'Дата создания неизменна' USING ERRCODE = '23514';
        END IF;
        IF OLD.status IN ('completed', 'cancelled') AND NEW IS DISTINCT FROM OLD THEN
            RAISE EXCEPTION 'Завершённая или отменённая бронь неизменна' USING ERRCODE = '23514';
        END IF;
        IF NEW.status IS DISTINCT FROM OLD.status AND NOT (
            (OLD.status = 'confirmed' AND NEW.status IN ('seated', 'cancelled'))
            OR (OLD.status = 'seated' AND NEW.status = 'completed')
        ) THEN
            RAISE EXCEPTION 'Недопустимый переход статуса' USING ERRCODE = '23514';
        END IF;
        IF new_slot AND OLD.status <> 'confirmed' THEN
            RAISE EXCEPTION 'Перенос возможен до посадки' USING ERRCODE = '23514';
        END IF;
    END IF;

    IF new_slot AND NEW.starts_at < localtimestamp THEN
        RAISE EXCEPTION 'Начало брони уже прошло' USING ERRCODE = '23514';
    END IF;
    SELECT * INTO t FROM dining_table WHERE id = NEW.table_id FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Столик не найден' USING ERRCODE = '23503';
    END IF;
    SELECT * INTO e FROM employee WHERE id = NEW.waiter_id FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Сотрудник не найден' USING ERRCODE = '23503';
    END IF;
    IF e.position <> 'waiter' OR e.hall_id IS DISTINCT FROM t.hall_id THEN
        RAISE EXCEPTION 'Официант должен работать в зале столика' USING ERRCODE = '23514';
    END IF;
    IF NEW.party_size > t.capacity THEN
        RAISE EXCEPTION 'Число гостей превышает вместимость' USING ERRCODE = '23514';
    END IF;
    IF new_slot AND NOT t.is_available THEN
        RAISE EXCEPTION 'Столик временно недоступен' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER reservation_validate
BEFORE INSERT OR UPDATE ON reservation
FOR EACH ROW EXECUTE FUNCTION check_reservation();

-- Сохраняем согласованность уже существующих броней при изменении справочников.
CREATE FUNCTION check_table_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.hall_id IS DISTINCT FROM OLD.hall_id AND
       EXISTS (SELECT 1 FROM reservation WHERE table_id = OLD.id) THEN
        RAISE EXCEPTION 'Нельзя сменить зал столика с историей броней' USING ERRCODE = '23514';
    END IF;
    IF NEW.capacity < OLD.capacity AND EXISTS (
        SELECT 1 FROM reservation
        WHERE table_id = OLD.id AND status IN ('confirmed', 'seated')
          AND party_size > NEW.capacity
    ) THEN
        RAISE EXCEPTION 'Вместимость меньше числа гостей активной брони' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER dining_table_validate
BEFORE UPDATE ON dining_table
FOR EACH ROW EXECUTE FUNCTION check_table_change();

CREATE FUNCTION check_employee_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF (NEW.hall_id IS DISTINCT FROM OLD.hall_id OR NEW.position IS DISTINCT FROM OLD.position)
       AND EXISTS (SELECT 1 FROM reservation WHERE waiter_id = OLD.id) THEN
        RAISE EXCEPTION 'Сотрудник связан с историей броней' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER employee_validate
BEFORE UPDATE ON employee
FOR EACH ROW EXECUTE FUNCTION check_employee_change();

-- Подбор свободных столиков на заданный интервал.
CREATE FUNCTION find_available_tables(
    p_start timestamp, p_end timestamp, p_party integer,
    p_type text DEFAULT NULL, p_hall bigint DEFAULT NULL
) RETURNS TABLE (
    table_id bigint, hall_id bigint, table_no integer, capacity integer, table_type text
) LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF p_start IS NULL OR p_end IS NULL OR p_party IS NULL OR p_party < 1
       OR p_end - p_start NOT BETWEEN interval '60 minutes' AND interval '240 minutes'
       OR (p_type IS NOT NULL AND p_type NOT IN ('vip', 'window', 'standard')) THEN
        RAISE EXCEPTION 'Некорректные параметры поиска' USING ERRCODE = '22023';
    END IF;
    RETURN QUERY
    SELECT t.id, t.hall_id, t.table_no, t.capacity, t.table_type
    FROM dining_table t
    WHERE t.is_available AND t.capacity >= p_party
      AND (p_type IS NULL OR t.table_type = p_type)
      AND (p_hall IS NULL OR t.hall_id = p_hall)
      AND NOT EXISTS (
          SELECT 1 FROM reservation r
          WHERE r.table_id = t.id AND r.status IN ('confirmed', 'seated')
            AND tsrange(r.starts_at, r.ends_at, '[)') && tsrange(p_start, p_end, '[)')
      )
    ORDER BY t.capacity, t.hall_id, t.table_no;
END;
$$;

-- При отсутствии конца используется длительность 120 минут.
CREATE FUNCTION create_reservation(
    p_guest bigint, p_table bigint, p_waiter bigint, p_start timestamp,
    p_party integer, p_end timestamp DEFAULT NULL, p_note text DEFAULT NULL
) RETURNS bigint LANGUAGE sql AS $$
    INSERT INTO reservation (guest_id, table_id, waiter_id, starts_at, ends_at, party_size, note)
    VALUES (p_guest, p_table, p_waiter, p_start,
            coalesce(p_end, p_start + interval '120 minutes'), p_party, p_note)
    RETURNING id;
$$;

-- Загрузка зала за день в пределах часов работы.
CREATE FUNCTION hall_daily_load(p_day date)
RETURNS TABLE (
    hall_id bigint, hall_name text, booking_count bigint,
    occupied_minutes numeric, capacity_minutes numeric, utilization_pct numeric
) LANGUAGE sql STABLE AS $$
    WITH capacity AS (
        SELECT h.id, h.name,
               count(t.id) * extract(epoch FROM (h.closes_at - h.opens_at)) / 60 AS minutes
        FROM hall h
        LEFT JOIN dining_table t ON t.hall_id = h.id AND t.is_available
        GROUP BY h.id, h.name, h.opens_at, h.closes_at
    ), usage AS (
        SELECT h.id, count(r.id) AS bookings,
               sum(extract(epoch FROM (
                   least(r.ends_at, p_day + h.closes_at)
                   - greatest(r.starts_at, p_day + h.opens_at)
               )) / 60) AS minutes
        FROM hall h
        JOIN dining_table t ON t.hall_id = h.id AND t.is_available
        JOIN reservation r ON r.table_id = t.id
        WHERE r.status <> 'cancelled'
          AND r.starts_at < p_day + h.closes_at
          AND r.ends_at > p_day + h.opens_at
        GROUP BY h.id
    )
    SELECT c.id, c.name, coalesce(u.bookings, 0), coalesce(u.minutes, 0),
           c.minutes, round(100 * coalesce(u.minutes, 0) / nullif(c.minutes, 0), 2)
    FROM capacity c LEFT JOIN usage u ON u.id = c.id
    ORDER BY c.id;
$$;
