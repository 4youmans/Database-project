# Этап 5. Реализация

## SQL-файлы

| Файл | Назначение |
| --- | --- |
| [00_schema.sql](../sql/00_schema.sql) | Таблицы, ограничения, индексы, функции и триггеры |
| [01_seed.sql](../sql/01_seed.sql) | Учебные залы, столики, сотрудники, гости и брони |
| [02_queries.sql](../sql/02_queries.sql) | Поиск, история гостя, загрузка залов и отчёт по официантам |
| [03_checks.sql](../sql/03_checks.sql) | Проверки правил и переходов состояния |
| [04_operations.sql](../sql/04_operations.sql) | Пример создания, переноса, отмены и завершения |

## Порядок запуска

Создайте пустую базу PostgreSQL с именем `restaurant_booking`. Из корня проекта выполните

~~~text
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/00_schema.sql
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/01_seed.sql
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/02_queries.sql
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/03_checks.sql
~~~

Для создания схемы нужны права на установку расширения btree_gist. Скрипт схемы рассчитан на пустую базу. Данные в примерах используют следующий день относительно даты запуска.

## Пример поиска

~~~sql
SELECT *
FROM find_available_tables(
    date_trunc('day', localtimestamp) + interval '1 day 18 hours',
    date_trunc('day', localtimestamp) + interval '1 day 20 hours',
    3, 'window'
);
~~~

## Пример отчёта

~~~sql
SELECT * FROM hall_daily_load(current_date + 1);
~~~

В отчёте показаны число броней, занятые минуты, доступный фонд минут и процент загрузки. При отсутствии доступных столиков процент равен NULL.

## Проверки

Тест проверяет пересечение, соседние интервалы, отмену, вместимость, зал официанта, прошедшее время, длительность и доступность. Все тестовые изменения завершаются ROLLBACK.

Файл 04_operations.sql показывает полный цикл в транзакции. В конце изменения откатываются.
