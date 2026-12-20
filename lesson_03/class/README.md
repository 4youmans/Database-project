# PostgreSQL и выполнение запросов

PostgreSQL хранит таблицы, индексы и ограничения в базе данных. Запрос выбирает строки, соединяет связанные таблицы и формирует результат.

## Пример выборки

~~~sql
SELECT h.name, t.table_no, t.capacity
FROM dining_table t
JOIN hall h ON h.id = t.hall_id
WHERE t.is_available
ORDER BY h.name, t.table_no;
~~~

Пример рассчитан на схему этапа 5. Признак `is_available` отражает состояние столика, а поиск на интервал дополнительно проверяет брони.
