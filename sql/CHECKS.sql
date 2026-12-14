-- ПРОВЕРКИ:

--наличие базы данных ad_analytics и обязательных таблиц 
SELECT database, name FROM system.tables
WHERE database = 'ad_analytics'
AND name IN ('dim_channels', 'dim_campaigns', 'raw_ads_events', 'dm_campaign_daily')
ORDER BY name;

--наличие обязательных колонок втаблицах
SELECT table, name, type FROM system.columns
WHERE database = 'ad_analytics' AND table IN ('dim_channels', 'dim_campaigns', 'raw_ads_events', 'dm_campaign_daily')
ORDER BY table;

--наличие не менее четырех каналов
SELECT count() AS channels  FROM dim_channels FINAL;

--наличие не менее 4 кампаний
SELECT count() AS campaigns FROM dim_campaigns FINAL;

--наличие не менее 10 000 рекламных событий;
SELECT count() AS events    FROM raw_ads_events;

--наличие событий типов impression, click и conversion;
SELECT event_type, count() AS cnt
FROM raw_ads_events
GROUP BY event_type
ORDER BY event_type;

--наличие разных значений device и country;
SELECT uniqExact(device) AS devices, uniqExact(country) AS countries
FROM raw_ads_events;

--заполненность итоговой витрины;
SELECT * FROM dm_campaign_daily FINAL LIMIT 10;

--наличие обязательных KPI в витрине
SELECT count() AS missing_columns
FROM
(
    SELECT arrayJoin(['impressions', 'clicks', 'conversions', 'spend', 'revenue',
                      'ctr', 'cvr', 'cpa', 'roi']) AS required_column
) AS req
LEFT JOIN
(
    SELECT name FROM system.columns
    WHERE database = 'ad_analytics' AND table = 'dm_campaign_daily'
) AS cols ON req.required_column = cols.name
WHERE cols.name = '';

--KPI не пустые и не нулевые во всей витрине
SELECT
    count() AS mart_rows,
    countIf(ctr > 0) AS rows_with_ctr,
    countIf(cvr > 0) AS rows_with_cvr,
    countIf(cpa > 0) AS rows_with_cpa,
    countIf(roi != 0) AS rows_with_roi
FROM dm_campaign_daily FINAL;


--Проверка количество записей в исходных таблицах:
SELECT count() FROM dim_channels;
SELECT count() FROM dim_campaigns;
SELECT count() FROM raw_ads_events;

--распределение событий по типам:
SELECT
    event_type,
    count()
FROM raw_ads_events
GROUP BY event_type
ORDER BY event_type;

--Проверка что в данных действительно представлены разные устройства и страны:
SELECT
    uniqExact(device) AS devices,
    uniqExact(country) AS countries
FROM raw_ads_events;

--Проверка итоговой витрины
SELECT *
FROM ad_analytics.dm_campaign_daily
LIMIT 10;

--Показы, клики и конверсии не отрицательны 
SELECT count() AS negative_counts
FROM dm_campaign_daily FINAL
WHERE impressions < 0 OR clicks < 0 OR conversions < 0;

--Расходы и доход не отрицательны. 
SELECT
    countIf(spend < 0)   AS negative_spend,
    countIf(revenue < 0) AS negative_revenue
FROM dm_campaign_daily FINAL;

SELECT
    countIf(cost < 0)    AS negative_cost_raw,
    countIf(revenue < 0) AS negative_revenue_raw
FROM raw_ads_events;

--CTR = clicks / impressions (ожидается 0)
SELECT count() AS bad_ctr
FROM dm_campaign_daily FINAL
WHERE abs(toFloat64(ctr) - if(impressions = 0, 0, clicks / impressions)) > 0.0001;

--CVR = conversions / clicks (ожидается 0)
SELECT count() AS bad_cvr
FROM dm_campaign_daily FINAL
WHERE abs(toFloat64(cvr) - if(clicks = 0, 0, conversions / clicks)) > 0.0001;

--CPA = spend / conversions, при отсутствии конверсий значение 0 (ожидается 0 и 0)
SELECT
    countIf(conversions > 0 AND abs(toFloat64(cpa) - toFloat64(spend) / conversions) > 0.01) AS bad_cpa_with_conversions,
    countIf(conversions = 0 AND cpa != 0) AS bad_cpa_no_conversions
FROM dm_campaign_daily FINAL;

--ROI = (revenue - spend) / spend, при нулевых расходах значение 0 (ожидается 0 и 0)
SELECT
    countIf(spend > 0 AND abs(toFloat64(roi) - (toFloat64(revenue) - toFloat64(spend)) / toFloat64(spend)) > 0.0001) AS bad_roi_with_spend,
    countIf(spend = 0 AND roi != 0) AS bad_roi_zero_spend
FROM dm_campaign_daily FINAL;