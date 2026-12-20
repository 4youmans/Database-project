# Реализация и SQL

DDL создаёт таблицы и ограничения. Запросы SELECT читают данные, INSERT создаёт записи, UPDATE меняет существующие. Связанные изменения можно объединить в транзакцию.

~~~sql
SELECT h.name, count(t.id) AS table_count
FROM hall h
LEFT JOIN dining_table t ON t.hall_id = h.id
GROUP BY h.id, h.name
ORDER BY h.name;
~~~

В проекте функция поиска проверяет доступность на интервал, а ограничение пересечения применяется при записи брони.
