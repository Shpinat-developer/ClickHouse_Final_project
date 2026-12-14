**Пояснения к исправлению замечаний**

**Замечание 1:** в коде опечатка в названии одной из таблиц raw_ad_events/raw_ads_events

<ins>Комментарий к исправлению</ins>

Исправлена опечатка в скрипте создания таблицы рекламных событий DDL/DDL_4_raw_ads_events.sql

**Замечание 2:** воронка событий несвязана, в некоторых случаях кликов больше чем показов и конверсий больше чем кликов.

<ins>Комментарий к исправлению</ins>

 Скрипт генерации данных для таблицы рекламных событий был изменен.
 
 Данные теперь генерируются по принципу воронки: клик создаётся только для существующего показа -> конверсия — только для существующего клика. Они наследуют кампанию, канал, дату, устройство и страну исходного события. 
 
 Допущение: клик и конверсия происходят в тот же день, что и показ
 
 Исправления были внесены в DLM/DLM_7_raw_ads_events.sql

<ins>Скрипт проверки:</ins>

```sql
SELECT count() AS violations
FROM dm_campaign_daily FINAL
WHERE clicks > impressions OR conversions > clicks;
```

<ins>Результат:</ins>

| violations |
|-----------:|
| 0 |


**Замечание 3:** бюджет на кампании стоит согласовать, утилизация бюджет слишком маленькая.

<ins>Комментарий к исправлению</ins>

Скрипт загрузки данных для справочника кампаний был изменен - был скорректирован дневной бюджет для каждой кампании.

Исправления были внесены в DLM/DLM_6_dim_campaign.sql

<ins>Скрипт проверки:</ins>

```sql
SELECT
    c.campaign_id,
    c.daily_budget,
    s.spend,
    dateDiff('day', c.start_date, least(c.end_date, toDate('2026-12-13'))) + 1 AS active_days,
    round(toFloat64(s.spend) / (toFloat64(c.daily_budget) * active_days) * 100, 2) AS utilization_pct
FROM dim_campaigns AS c FINAL
LEFT JOIN
(
    SELECT campaign_id, sum(cost) AS spend
    FROM raw_ads_events
    GROUP BY campaign_id
) AS s ON s.campaign_id = c.campaign_id
ORDER BY c.campaign_id;
```

<ins>Результат:</ins>

| campaign_id | daily_budget | spend | active_days | utilization_pct |
|---:|---:|---:|---:|---:|
| 1 | 11 | 723.01 | 92 | 71.44 |
| 2 | 31 | 1586.94 | 61 | 83.92 |
| 3 | 51 | 1959.89 | 43 | 89.37 |
| 4 | 61 | 2490.92 | 43 | 94.96 |
| 5 | 22 | 3029.61 | 227 | 60.66 |
| 6 | 27 | 3746.91 | 183 | 75.83 |
| 7 | 29 | 4286.86 | 183 | 80.78 |
| 8 | 37 | 4379.68 | 183 | 64.68 |

**Замечание 4:** можно было разнообразить отчеты, чтобы в разных кампаниях был разный CTR.

<ins>Комментарий к исправлению</ins>

После пересборки витрины с рекламными событиями CTR также скорректировался

<ins>Скрипт проверки:</ins>

```sql
SELECT
    campaign_id,
    sum(impressions) AS total_impressions,
    sum(clicks)      AS total_clicks,
    round(sum(clicks) / sum(impressions) * 100, 2) AS ctr_pct
FROM dm_campaign_daily FINAL
GROUP BY campaign_id
ORDER BY ctr_pct DESC;
```
<ins>Результат:</ins>

| campaign_id | total_impressions | total_clicks | ctr_pct |
|---:|---:|---:|---:|
| 8 | 2529 | 155 | 6.13 |
| 7 | 2508 | 145 | 5.78 |
| 6 | 2498 | 128 | 5.12 |
| 5 | 2404 | 101 | 4.20 |
| 4 | 2500 | 85 | 3.40 |
| 3 | 2512 | 58 | 2.31 |
| 2 | 2531 | 46 | 1.82 |
| 1 | 2518 | 15 | 0.60 |

**Замечание 5:** в репозитории не нашел файла с проверками.

<ins>Комментарий к исправлению</ins>

Файл с проверками был добавлен в репозиторий SQL/CHECKS.sql
