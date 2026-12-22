<div align="center">

![Бронирование столиков](assets/booking-flow.svg)

# Бронирование столиков в ресторане

Учебный проект базы данных PostgreSQL. От анализа процессов до SQL-схемы, запросов и проверок.

**[Видеодемонстрации работы базы данных](Video%20DB/)**

</div>

## Что входит в проект

- Поиск свободных столиков по времени, вместимости, типу и залу.
- Создание, перенос, отмена и завершение брони.
- Учёт залов, столиков, гостей и сотрудников.
- Отчёты о загрузке залов и числе броней официантов.
- Проверка пересечений, вместимости и согласованности данных.

## Этапы

| Этап | Результат | Материалы |
| --- | --- | --- |
| 1 | Требования, роли, правила и объёмы | [Документ](stage-1/homework/README.md) · [PDF](<stage-1/homework/Этап 1 — Бронирование столиков.pdf>) |
| 2 | Сущности, связи и жизненный цикл | [Концептуальная модель](stage-2/homework/README.md) |
| 3 | Отношения, ключи и нормализация | [Логическая модель](stage-3/homework/README.md) |
| 4 | Типы PostgreSQL, индексы и ограничения | [Физическая модель](stage-4/homework/README.md) |
| 5 | SQL-схема, данные, запросы и проверки | [Реализация](stage-5/homework/README.md) |

## Модель данных

~~~mermaid
erDiagram
    HALL ||--o{ DINING_TABLE : содержит
    HALL o|--o{ EMPLOYEE : закрепляет
    GUEST ||--o{ RESERVATION : оформляет
    DINING_TABLE ||--o{ RESERVATION : принимает
    EMPLOYEE ||--o{ RESERVATION : обслуживает
~~~

Каждая бронь связана с гостем, столиком и официантом. Активные интервалы одного столика не пересекаются.

## Быстрый запуск

Нужны PostgreSQL и расширение `btree_gist`. Создайте пустую базу `restaurant_booking` и выполните из корня проекта

~~~text
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/00_schema.sql
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/01_seed.sql
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/02_queries.sql
psql -v ON_ERROR_STOP=1 -d restaurant_booking -f stage-5/sql/03_checks.sql
~~~

Схема рассчитана на пустую базу. Данные для примеров создаются относительно даты запуска. Проверки выполняются в транзакции с откатом.

## Практические занятия

| № | Тема | Практика |
| --- | --- | --- |
| 1 | [Качество данных](lesson_01/class/README.md) | [Проверка таблицы](lesson_01/homework/README.md) |
| 2 | [Реляционная модель](lesson_02/class/README.md) | [Сущности и ключи](lesson_02/homework/README.md) |
| 3 | [PostgreSQL](lesson_03/class/README.md) | [Первые запросы](lesson_03/homework/README.md) |
| 4 | [Связи](lesson_04/class/README.md) | [Связи ресторана](lesson_04/homework/README.md) |

## Структура

~~~text
assets/              Иллюстрация проекта
lesson_01–lesson_04/  Конспекты и практические задания
stage-1/             Требования и PDF
stage-2/             Концептуальная модель
stage-3/             Логическая модель
stage-4/             Физическая модель
stage-5/sql/         SQL-схема, данные, запросы и проверки
~~~
