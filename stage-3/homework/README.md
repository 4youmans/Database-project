# Этап 3. Логическая модель

## Отношения

| Отношение | Ключи и атрибуты |
| --- | --- |
| GUEST | PK id, UQ phone, last_name, first_name, middle_name, registered_on |
| HALL | PK id, UQ name, opens_at, closes_at, description |
| DINING_TABLE | PK id, FK hall_id, table_no, capacity, table_type, is_available, UQ hall_id + table_no |
| EMPLOYEE | PK id, UQ employee_no, last_name, first_name, middle_name, position, FK hall_id |
| RESERVATION | PK id, FK guest_id, FK table_id, FK waiter_id, starts_at, ends_at, party_size, status, note, created_at |

PK обозначает первичный ключ, FK — внешний ключ, UQ — уникальное значение или комбинацию.

## Связи

| Родитель | Потомок | Связь |
| --- | --- | --- |
| HALL | DINING_TABLE | 1:N |
| HALL | EMPLOYEE | 1:N, зал обязателен для официанта |
| GUEST | RESERVATION | 1:N |
| DINING_TABLE | RESERVATION | 1:N |
| EMPLOYEE | RESERVATION | 1:N, сотрудник должен быть официантом |

## Нормализация

В первой нормальной форме каждый атрибут хранит одно значение. Например, имя и фамилия находятся в разных полях.

Во второй нормальной форме неключевые поля зависят от всего ключа. Номер столика уникален внутри зала, поэтому отдельно задана уникальность пары hall_id и table_no.

В третьей нормальной форме сведения о зале хранятся в HALL, а вместимость и тип столика — в DINING_TABLE. В RESERVATION остаются ссылки на соответствующие записи. Название зала и вместимость в брони не дублируются.

## Правила целостности

Внешние ключи проверяют наличие связанных записей. Уникальные ключи ограничивают повторение телефона, названия зала, табельного номера и номера столика в пределах зала.

Пересечение интервалов, вместимость и соответствие зала официанта требуют дополнительных проверок при изменении данных. Их реализация приведена на следующем этапе.

[Физическая модель](../../stage-4/homework/README.md)
