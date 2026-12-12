# Проектирование таблиц

## Таблица кампаний

<ins>Название таблицы </ins>: dim_campaigns

<ins>Движок </ins>: ReplacingMergeTree

<ins>Ключ сортировки </ins>: campaign_id

ReplacingMergeTree при слиянии оставляет одну строку на ключ сортировки, поэтому повторная вставка той же кампании не создаст дубль.

Ключ сортировки channel_id, т.к. это первичный ключ и по нему будет осужествять слияние ReplacingMergeTree

### Важно! 
1. Схлопывание происходит при фоновых слияниях, а не сразу. При чтении из таблицы надо добавлять FINAL.
2. После загрузки данных в справочник принудительно делаю слияние OPTIMIZE TABLE ad_analytics.dim_channels FINAL;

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

1. campaign_id иммет тип UInt32, т.к. это положительный числовой идентификатор
2. campaign_name имеет тип String, т.к. название кампании - это произвльный текст
3. channel_id соответствует типу из справчоника dim_channels, по данному полю буду делать JOIN
4. start_date имеет тип Date, т.к. это дата старта кампании и время здесь не нужно
5. end_date имеет тип Date, т.к. это дата окончания кампании и время здесь не нужно
6. daily_budget имеет тип Decimal(18, 2), т.к. ежедневный бюджет - это денежная сумма
7. target_audience тип данных String, т.к. описание целевой ацдитории - это произвольный текст


## Таблица каналов 

<ins>Название таблицы </ins>: dim_channels

<ins>Движок </ins>: ReplacingMergeTree

<ins>Ключ сортировки </ins>: channel_id

ReplacingMergeTree при слиянии оставляет одну строку на ключ сортировки, поэтому повторная вставка того же канала не создаст дубль.

Ключ сортировки channel_id, т.к. это первичный ключ и по нему будет осужествять слияние ReplacingMergeTree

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

1. channel_id иммет тип UInt32, т.к. это положительный числовой идентификатор
2. channel_name имеет тип String, т.к. название канала - это произвльный текст
3. channel_type имеет тип LowCardinality(String), т.к. число типов каналов ограничено и данный тип нам сэкономит память

 
