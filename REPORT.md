# Проектирование таблиц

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

# Заполнение справочнико

1. Скрипт заполнения справочника dim_channel находится в файле DML_5_dim_channels.sql. Т.к. таблица использует движок ReplacingMergeTree, то запускать скрипт можно повторно без предварительной очистки таблицы
2. Скрипт заполнения справочника dim_campaigns находится в файле DML_6_dim_campaigns.sql. Т.к. таблица использует движок ReplacingMergeTree, то запускать скрипт можно повторно без предварительной очистки таблицы
3. Скрипт заполнения таблицы с сырыми данными рекламных событий находится в файле DML_7_raw_ads_events.sql. Т.к. таблица использует движок MergeTree, перед повторным запуском необходимо очистить таблицу иначе данные в ней задублируются
4. Скрипт заполнения итоговой витрины с кампаниями dm_campaign_daily находится в файле DML_8_dm_campaign_daily.sql. Т.к. таблица использует движок ReplaceMergeTree, то запускать скрипт можно повторно без очистки витрины. Данные в витрине останутся самые актуальные по updated_at и ключу campaign_id, event_date

### Допущене: 

В рамках проекта принято допущение, что строки в raw_ads_events не удаляются, а только добавляются или изменяются. Поэтому набор ключей витрины dm_campaign_daily (campaign_id, event_date) со временем только расширяется, а повторная загрузка заменяет значения существующих строк за счёт ReplacingMergeTree(updated_at) без предварительной очистки таблицы. Для удаления дублей после загрузки выполняется OPTIMIZE ... FINAL. При полной перегенерации учебных данных витрина очищается командой TRUNCATE.
