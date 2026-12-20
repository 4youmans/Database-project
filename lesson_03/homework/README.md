# Практика 3. Первые запросы

После запуска [SQL-схемы](../../stage-5/sql/00_schema.sql) и [данных](../../stage-5/sql/01_seed.sql) выполните

~~~sql
SELECT count(*) AS table_count FROM dining_table;
SELECT name, opens_at, closes_at FROM hall ORDER BY name;
SELECT * FROM hall_daily_load(current_date + 1);
~~~

Первый запрос считает столики, второй показывает часы залов, третий выводит дневную загрузку.
