# 1. Проектирование таблиц

## Таблица кампаний

<ins>Название таблицы </ins>: dim_campaigns

<ins>Движок </ins>: ReplacingMergeTree

<ins>Ключ сортировки </ins>: campaign_id

ReplacingMergeTree при слиянии оставляет одну строку на ключ сортировки, поэтому повторная вставка той же кампании не создаст дубль.

Ключ сортировки campaign_id, т.к. это первичный ключ и по нему будет осуществлять слияние ReplacingMergeTree

### Важно! 
1. Схлопывание происходит при фоновых слияниях, а не сразу. При чтении из таблицы надо добавлять FINAL.
2. После загрузки данных в справочник принудительно делаю слияние OPTIMIZE TABLE ad_analytics.dim_campaigns FINAL;

<ins>DDL </ins>:

```sql
CREATE TABLE IF NOT EXISTS dim_campaigns
(
    campaign_id      UInt32,
    campaign_name    String,
    channel_id       UInt32,
    start_date       Date,
    end_date         Date,
    daily_budget     Decimal(18, 2),
    target_audience  String
)
ENGINE = ReplacingMergeTree
ORDER BY campaign_id;
```
<ins>Пояснение по выбранным типам данных</ins>:

1. campaign_id имеет тип UInt32, т.к. это положительный числовой идентификатор
2. campaign_name имеет тип String, т.к. название кампании - это произвольный текст
3. channel_id соответствует типу из справочника dim_channels, по данному полю буду делать JOIN
4. start_date имеет тип Date, т.к. это дата старта кампании и время здесь не нужно
5. end_date имеет тип Date, т.к. это дата окончания кампании и время здесь не нужно
6. daily_budget имеет тип Decimal(18, 2), т.к. ежедневный бюджет - это денежная сумма и надо хранить точно без ошибок округления
7. target_audience тип данных String, т.к. описание целевой аудитории - это произвольный текст


## Таблица каналов 

<ins>Название таблицы </ins>: dim_channels

<ins>Движок </ins>: ReplacingMergeTree

<ins>Ключ сортировки </ins>: channel_id

ReplacingMergeTree при слиянии оставляет одну строку на ключ сортировки, поэтому повторная вставка того же канала не создаст дубль.

Ключ сортировки channel_id, т.к. это первичный ключ и по нему будет осуществлять слияние ReplacingMergeTree

### Важно! 
1. Схлопывание происходит при фоновых слияниях, а не сразу. При чтении из таблицы надо добавлять FINAL.
2. После загрузки данных в справочник принудительно делаю слияние OPTIMIZE TABLE ad_analytics.dim_channels FINAL;

<ins>DDL </ins>:

```sql
CREATE TABLE IF NOT EXISTS dim_channels
(
    channel_id    UInt32,
    channel_name  String,
    channel_type  LowCardinality(String)
)
ENGINE = ReplacingMergeTree
ORDER BY channel_id;
```
<ins>Пояснение по выбранным типам данных</ins>:

1. channel_id имеет тип UInt32, т.к. это положительный числовой идентификатор
2. channel_name имеет тип String, т.к. название канала - это произвольный текст
3. channel_type имеет тип LowCardinality(String), т.к. число типов каналов ограничено и данный тип нам сэкономит память

 
## Сырая таблица рекламных событий

<ins>Название таблицы </ins>: raw_ad_events

<ins>Движок </ins>: MergeTree

<ins>Ключ сортировки </ins>: campaign_id, event_date, event_type, event_id

<ins>Партиционирование </ins>: по месяцам (toYYYYMM(event_date))

<ins>TTL </ins>: удаление данных старше 12 месяцев

MergeTree - базовый и самый надежный движок. Т.к. события в таблицу только добавляются и не обновляются, то выбор данного движка самый логичный

Ключ сортировки (campaign_id, event_date, event_type, event_id) выбран исходя из того, что типичные запросы маркетологов - это данные по определенной маркетинговой кампании за период, поэтому данные поля стоят первыми. event_type помогает быстро отделять показы от кликов, а event_id делает ключ уникальным и детальным

Партиционирование делаем по месяцам (PARTITION BY toYYYYMM(event_date)). Партиции при необходимости можно удалять целиком, а запросы по дате будут читать только нужные партиции

TTL на 12 месяцев автоматически удаляет устаревшие данные (TTL event_date + INTERVAL 12 MONTH DELETE)

<ins>DDL </ins>:

```sql
CREATE TABLE IF NOT EXISTS raw_ad_events
(
    event_id     UInt64,
    event_date   Date,
    campaign_id  UInt32,
    channel_id   UInt32,
    event_type   Enum8('impression' = 1, 'click' = 2, 'conversion' = 3),
    cost         Decimal(18, 2),
    revenue      Decimal(18, 2),
    device       Enum8('mobile' = 1, 'desktop' = 2, 'tablet' = 3),
    country      LowCardinality(String)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(event_date)
ORDER BY (campaign_id, event_date, event_type, event_id)
TTL event_date + INTERVAL 12 MONTH DELETE;
```

<ins>Пояснение по выбранным типам данных</ins>:

1. event_id имеет тип UInt64, т.к. это уникальный номер события. Событий много, поэтому нужен большой диапазон.
2. event_date имеет тип	Date, т.к. нужна только дата, время не требуется. 
3. campaign_id соответствует типу из справочника dim_campaigns, по данному полю буду делать JOIN
4. channel_id соответствует типу из справочника dim_channels, по данному полю буду делать JOIN
5. event_type имеет тип Enum8, т.к. принимает всего три значения: impression, click, conversion. Данный тип сэкономит место и ускорит группировку.
6. cost	имеет тип Decimal(18, 2), т.к. это деньги и надо хранить точно без ошибок округления
7. revenue имеет тип Decimal(18, 2), т.к. это деньги и надо хранить точно без ошибок округления
8. device  имеет тип Enum8, т.к. принимает всего три значения: mobile, desktop, tablet. Данный тип сэкономит место и ускорит группировку.
9. country имеет тип LowCardinality(String), т.к. ограниченный набор стран, которые повторяются во многих строках

### Допущене: 

В таблице raw_ads_events момент события хранится с точностью до дня (поле event_date типа Date). Время суток не фиксируется, так как все аналитические показатели проекта (затраты, выручка, число событий по кампаниям и каналам) рассчитываются в дневной гранулярности и не требуют анализа по часам. 

Данное упрощение сделано осознанно: оно уменьшает объём хранимых данных и не влияет на витрину dm_campaign_daily. В реальной системе события приходят с точной временной меткой, поэтому при необходимости анализа внутри суток (распределение по часам, время от клика до конверсии, порядок событий) в таблицу следует добавить поле event_time типа DateTime.

## Итоговая витрина кампаний

<ins>Название таблицы </ins>: dm_campaign_daily

<ins>Движок </ins>: ReplacingMergeTree

<ins>Ключ сортировки </ins>: campaign_id, event_date

<ins>Партиционирование </ins>: по месяцам (toYYYYMM(event_date))

<ins>TTL </ins>: удаление данных старше 36 месяцев

Выбран движок ReplacingMergeTree, т.к. витрина содержит итоговую строку на пару «кампания + день». Если день пересчитается повторно, то данный движок при слиянии оставляет одну строку на ключ сортировки. В поле updated_at задаём параметр версии: остаётся строка с самым большим значением, то есть самый свежий расчёт.

Ключ сортировки (campaign_id, event_date) выбран исходя из того, что типичные запросы делаются именно по кампании и дню. 

Партиционирование делаем по месяцам (PARTITION BY toYYYYMM(event_date)). Партиции при необходимости можно удалять целиком, а запросы по дате будут читать только нужные партиции

TTL на 36 месяцев автоматически удаляет устаревшие данные (TTL event_date + INTERVAL 36 MONTH DELETE)

### Важно! 
1. Схлопывание происходит при фоновых слияниях, а не сразу. При чтении из таблицы надо добавлять FINAL.
2. После загрузки данных в витрину принудительно делаю слияние OPTIMIZE TABLE ad_analytics.dm_campaign_daily FINAL;

```sql
CREATE TABLE IF NOT EXISTS dm_campaign_daily
(
    campaign_id  UInt32,
    event_date   Date,
    channel_id   UInt32,
    impressions  UInt64,
    clicks       UInt64,
    conversions  UInt64,
    spend        Decimal(18, 2),
    revenue      Decimal(18, 2),
    ctr          Float64,
    cvr          Float64,
    cpa          Float64,
    roi          Float64,
    updated_at   DateTime DEFAULT now()
)
ENGINE = ReplacingMergeTree(updated_at)
PARTITION BY toYYYYMM(event_date)
ORDER BY (campaign_id, event_date)
TTL event_date + INTERVAL 36 MONTH DELETE;
```
<ins>Пояснение по выбранным типам данных</ins>:

1. campaign_id соответствует типу из справочника dim_campaigns, по данному полю буду делать JOIN
2. event_date имеет тип	Date, т.к. нужна только дата, время не требуется.
3. channel_id соответствует типу из справочника dim_channels, по данному полю буду делать JOIN
4. impressions имеет тип UInt64, т.к. количество показов не может быть отрицательным и показов за день может быть очень много
5. clicks имеет тип UInt64, т.к. количество кликов не может быть отрицательным и кликов за день может быть очень много
6. conversions имеет тип UInt64, т.к. количество конверсий не может быть отрицательным и может быть достаточно большим
7. spend имеет тип Decimal(18, 2), т.к. это деньги и надо хранить точно без ошибок округления
8. revenue имеет тип Decimal(18, 2), т.к. это деньги и надо хранить точно без ошибок округления
9. ctr, cvr, cpa, roi - для данных полей выбран тип Float64, т.к. это отношение/коэффициент и у них нет фиксированной точности, то подходит число с плавающей точкой
10. updated_at имеет тип DateTime, т.к. это время расчёта строки. Это версия для ReplacingMergeTree(updated_at): при слиянии остаётся строка с самым свежим значением.

# 2. Заполнение справочников

1. Скрипт заполнения справочника DML\dim_channel находится в файле DML_5_dim_channels.sql. Т.к. таблица использует движок ReplacingMergeTree, то запускать скрипт можно повторно без предварительной очистки таблицы
2. Скрипт заполнения справочника DML\dim_campaigns находится в файле DML_6_dim_campaigns.sql. Т.к. таблица использует движок ReplacingMergeTree, то запускать скрипт можно повторно без предварительной очистки таблицы

# 3. Загрузка событий

Скрипт заполнения таблицы с сырыми данными рекламных событий находится в файле DML\DML_7_raw_ads_events.sql. Т.к. таблица использует движок MergeTree, перед повторным запуском необходимо очистить таблицу иначе данные в ней задублируются

# 4. Подготовка ETL-логики

Скрипт заполнения итоговой витрины с кампаниями DML\dm_campaign_daily находится в файле DML_8_dm_campaign_daily.sql. 
Т.к. таблица использует движок ReplaceMergeTree, то запускать скрипт можно повторно без очистки витрины. Данные в витрине останутся самые актуальные по updated_at и ключу campaign_id, event_date

### Допущене: 

В рамках проекта принято допущение, что строки в raw_ads_events не удаляются, а только добавляются или изменяются. Поэтому набор ключей витрины dm_campaign_daily (campaign_id, event_date) со временем только расширяется, а повторная загрузка заменяет значения существующих строк за счёт ReplacingMergeTree(updated_at) без предварительной очистки таблицы. Для удаления дублей после загрузки выполняется OPTIMIZE ... FINAL. При полной перегенерации учебных данных витрина очищается командой TRUNCATE.

### Формулы расчета показателей в витрине

| Метрика | Бизнес-описание | Формула | Поля источника | Если знаменатель 0 |
|---|---|---|---|---|
| impressions | Показы | количество событий типа «показ» | `countIf(event_type = 'impression')` | не применимо |
| clicks | Клики | количество событий типа «клик» | `countIf(event_type = 'click')` | не применимо |
| conversions | Конверсии | количество событий типа «конверсия» | `countIf(event_type = 'conversion')` | не применимо |
| ctr | Кликабельность | клики / показы | `clicks / impressions` | 0 |
| cvr | Конверсия | конверсии / клики | `conversions / clicks` | 0 |
| cpa | Стоимость целевого действия | затраты / конверсии | `spend / conversions` | 0 |
| roi | Окупаемость вложений | (выручка − затраты) / затраты | `(revenue - spend) / spend` | 0 |

<ins>Пояснения по заполнению витрины</ins>

1. Показы, клики и конверсии считаются через countIf по типу события, затраты и выручка суммируются по дню, кампании и каналу.

2. Защита от деления на ноль сделана через if(знаменатель = 0, 0, ...). Для Decimal деление на ноль в ClickHouse вызывает исключение, поэтому значения затрат и выручки перед делением приводятся к Float64.

3. Если знаменатель при расчете метрик ctr, cvr, cpa, roi равен 0 (например, у кампании нет показов, кликов, конверсий), то метрика принимается равной 0. Это означает, что значение не может быть рассчитано, а не что результат нулевой. Столбцы витрины не допускают NULL, поэтому использовать NULL для таких случаев нельзя. Альтернатива: сделать столбцы ctr, cvr, cpa и roi типа Nullable(Float64) и возвращать в них NULL вместо 0 при нулевом знаменателе, чтобы отделить реальный 0 от случаев, когда метрику посчитать нельзя. 

4. ctr и cvr хранятся как доли (0,25 = 25%). roi тоже доля: 1,5 означает, что каждый потраченный рубль принёс 1,5 рубля прибыли сверх затрат.

# 5. Создание витрин и отчётов

## Top-5 кампаний c лучший ROI за последние 7 дней

SQL скрипт сбора отчета лежит в файле REPORTS\Report_1_top_5_ROI.sql

Последние 7 дней считаются от даты запуска формирования отчета

## Top-5 каналов по CPA 

SQL скрипт сбора отчета лежит в файле REPORTS\Report_2_top_5_channel_CPA.sql

## Кампании с CTR ниже 1%

SQL скрипт сбора отчета лежит в файле REPORTS\Report_3_CTR_less_1_percent.sql

## Динамика расходов и доходов по дням в разрезе кампаний (для примера выбрана campaign_id=1)

SQL скрипт сбора отчета лежит в файле REPORTS\Report_4_spend_revenue_daily.sql

## Фактические затраты vs дневной бюджет

SQL скрипт сбора отчета лежит в файле REPORTS\Report_5_spend_vs_daily_budget.sql

# Оптимизация и администрирование

## Размер данных и партиции (system.parts)

```sql
SELECT
    table,
    count() AS active_parts,
    uniqExact(partition) AS partitions,
    sum(rows)  AS total_rows,
    formatReadableSize(sum(data_compressed_bytes))   AS compressed,
    formatReadableSize(sum(data_uncompressed_bytes)) AS uncompressed,
    round(sum(data_uncompressed_bytes) / sum(data_compressed_bytes), 2) AS compression_ratio
FROM system.parts
WHERE database = currentDatabase() AND active
GROUP BY table
ORDER BY sum(bytes_on_disk) DESC;
```

Результат запроса к `system.parts` (только активные части):

| table | active_parts | partitions | total_rows | compressed | uncompressed | compression_ratio |
|---|---:|---:|---:|---:|---:|---:|
| raw_ads_events | 10 | 10 | 20 000 | 186.76 KiB | 723.04 KiB | 3,87 |
| dm_campaign_daily | 10 | 10 | 1 015 | 38.23 KiB | 85.24 KiB | 2,23 |
| dim_campaigns | 1 | 1 | 8 | 746.00 B | 960.00 B | 1,29 |
| dim_channels | 1 | 1 | 6 | 256.00 B | 189.00 B | 0,74 |

<ins>Вывод:</ins> 

1. Объём данных небольшой
2. Сжатие эффективно на больших таблицах
3. Партиционирование работает как и задумывалось.
4. Выбранная схема подходит для объёма

## Партиции таблиц (system.parts)

```sql
SELECT
    table,
    partition,
    count()                                AS parts,
    sum(rows)                              AS rows,
    formatReadableSize(sum(bytes_on_disk)) AS size_on_disk,
    min(min_date)                          AS first_date,
    max(max_date)                          AS last_date
FROM system.parts
WHERE database = currentDatabase()
  AND active
  AND table IN ('raw_ads_events', 'dm_campaign_daily')
GROUP BY table, partition
ORDER BY table, partition;
```

Результат запроса к `system.parts` (только активные части):

| table | partition | parts | rows | size_on_disk | first_date | last_date |
|---|---|---:|---:|---:|---|---|
| dm_campaign_daily | 202603 | 1 | 31 | 2.27 KiB | 2026-03-01 | 2026-03-31 |
| dm_campaign_daily | 202604 | 1 | 60 | 3.15 KiB | 2026-04-01 | 2026-04-30 |
| dm_campaign_daily | 202605 | 1 | 93 | 4.19 KiB | 2026-05-01 | 2026-05-31 |
| dm_campaign_daily | 202606 | 1 | 120 | 4.60 KiB | 2026-06-01 | 2026-06-30 |
| dm_campaign_daily | 202607 | 1 | 124 | 4.50 KiB | 2026-07-01 | 2026-07-31 |
| dm_campaign_daily | 202608 | 1 | 124 | 4.73 KiB | 2026-08-01 | 2026-08-31 |
| dm_campaign_daily | 202609 | 1 | 150 | 5.92 KiB | 2026-09-01 | 2026-09-30 |
| dm_campaign_daily | 202610 | 1 | 124 | 5.21 KiB | 2026-10-01 | 2026-10-31 |
| dm_campaign_daily | 202611 | 1 | 150 | 6.32 KiB | 2026-11-01 | 2026-11-30 |
| dm_campaign_daily | 202612 | 1 | 39 | 2.56 KiB | 2026-12-01 | 2026-12-13 |
| raw_ads_events | 202603 | 1 | 823 | 8.29 KiB | 2026-03-01 | 2026-03-31 |
| raw_ads_events | 202604 | 1 | 1 236 | 12.10 KiB | 2026-04-01 | 2026-04-30 |
| raw_ads_events | 202605 | 1 | 1 569 | 15.36 KiB | 2026-05-01 | 2026-05-31 |
| raw_ads_events | 202606 | 1 | 1 547 | 15.43 KiB | 2026-06-01 | 2026-06-30 |
| raw_ads_events | 202607 | 1 | 1 541 | 15.28 KiB | 2026-07-01 | 2026-07-31 |
| raw_ads_events | 202608 | 1 | 1 652 | 16.40 KiB | 2026-08-01 | 2026-08-31 |
| raw_ads_events | 202609 | 1 | 2 854 | 26.91 KiB | 2026-09-01 | 2026-09-30 |
| raw_ads_events | 202610 | 1 | 2 463 | 23.36 KiB | 2026-10-01 | 2026-10-31 |
| raw_ads_events | 202611 | 1 | 4 707 | 42.81 KiB | 2026-11-01 | 2026-11-30 |
| raw_ads_events | 202612 | 1 | 1 608 | 14.98 KiB | 2026-12-01 | 2026-12-13 |

<ins>Вывод:</ins> 

1. В каждой партиции по одной активной части, а даты лежат строго внутри своего месяца -> партиционирование toYYYYMM(event_date) работает как задумано. 
2. Партиция 202612 неполная, потому что данные есть только до 13.12.2026.

## Слияния (system.merges)

```sql
SELECT
    table,
    round(elapsed, 1)        AS seconds,
    round(progress * 100, 1) AS progress_percent,
    num_parts,
    result_part_name,
    formatReadableSize(total_size_bytes_compressed) AS size
FROM system.merges
WHERE database = currentDatabase();
```
<ins>Вывод:</ins> 

Т.к. system.merges показывает только слияния, которые идут в моменте, то запос ничего не выводит, данных мало и после заполнения был сделан OPTIMIZE

## Запросы отчётов (system.query_log)

```sql
SYSTEM FLUSH LOGS;

SELECT
    event_time,
    query_duration_ms,
    read_rows,
    formatReadableSize(read_bytes)   AS read_size,
    formatReadableSize(memory_usage) AS memory,
    substring(query, 1, 80)          AS query_start
FROM system.query_log
WHERE type = 'QueryFinish'
  AND current_database = currentDatabase()
  AND query ILIKE '%dm_campaign_daily%'
  AND query NOT ILIKE '%system.%'
ORDER BY query_duration_ms DESC
LIMIT 10;
```

# Обоснования

**1. Движки.** MergeTree для raw_ad_events, потому что события только добавляются и не изменяются. ReplacingMergeTree для справочников и витрины: позволяет перезаписывать строку новой версией (updated_at) при повторной загрузке, не создавая дублей. Для справочников версия определяется порядком вставки, для витрины — столбцом updated_at.

**2. ORDER BY у raw_ad_events:** (campaign_id, event_date, event_type, event_id). Отчёты фильтруют по кампании и периоду, поэтому эти поля стоят первыми и позволяют пропускать ненужные гранулы. event_type помогает быстро отделять показы, клики и конверсии, а event_id делает ключ уникальным и стабильным.

**3. ORDER BY у витрины:** (campaign_id, event_date) — это гранулярность «кампания + день», она же ключ дедупликации в ReplacingMergeTree. 

**4. Партиционирование:** toYYYYMM(event_date). Месяц даёт небольшое число партиций, удобен для удаления по TTL и для ограничения чтения при фильтре по дате. Слишком мелкие партиции (по дням) создавали бы много мелких частей.

**5. TTL:** cырые события (12 месяцев) занимают больше места и нужны только для пересчёта витрины, поэтому хранятся меньше. Агрегаты (36 месяцев) малы по объёму и нужны для долгосрочной аналитики и сравнения год к году. Эти сроки учебные: в реальном проекте их задавали бы по требованиям бизнеса и хранению данных.

**6. Materialized View:** в проекте не используется. Витрина `dm_campaign_daily` заполняется пакетно запросом INSERT ... SELECT из raw_ads_events после загрузки событий
Причины:
- Materialized View в ClickHouse срабатывает на каждую вставку и агрегирует только вставленный блок. Для витрины c движком ReplacingMergeTree это привело бы к перезаписи дневных значений частичными суммами.
- Витрина содержит отношения (CTR, CVR, CPA, ROI), которые нельзя накапливать суммированием, их нужно пересчитывать из сумм.
- Объём данных небольшой (20 000 событий), поэтому пересчёт витрины выполняется мгновенно.
