TRUNCATE TABLE raw_ads_events;

INSERT INTO raw_ads_events
(event_id, event_date, campaign_id, channel_id, event_type, cost, revenue, device, country)
WITH ctee_base AS
(
    select 
        a.event_id,
        a.campaign_id,
        b.channel_id,
        addDays(b.start_date, a.r_date % (dateDiff('day', b.start_date, least(b.end_date, toDate('2026-12-13'))) + 1)) AS event_date,
        a.r_click,
        a.r_conv,
        a.r_money,
        multiIf(a.r_device < 55, 'mobile', a.r_device < 90, 'desktop', 'tablet') AS device,
        arrayElement(['RU', 'BY'], a.r_country + 1) AS country
    FROM
(
    SELECT
        number + 1                                    AS event_id,
        toUInt32(cityHash64(number, 1) % 8 + 1)       AS campaign_id, --в справочнике dim_campaigns есть 8 кампаний. остаток от деления на 8 всегда 0,1,2,3,4,5,6,7 -> сгенерированные значения будут от 1 до 8
		cityHash64(number, 7) % 1000              AS r_click, --случайное число, котрое потом используем для кликов
        cityHash64(number, 8) % 100               AS r_conv, --случайное число, котрое потом используем для конверсий
        cityHash64(number, 3)                         AS r_date, --случайное число, котрое потом используем для получения даты
        cityHash64(number, 4) % 100                   AS r_device, --случайный %% (от 0 до 99), кот.потом сравним с порогами для определения типа устройства (device)
        cityHash64(number, 5) % 2                     AS r_country, --случайное число 0 или 1 для последующего определения страны
        cityHash64(number, 6)                         AS r_money --случайное число для последующего использования при определение денежных показателей
     FROM numbers(20000)
) a
INNER join dim_campaigns b FINAL
ON a.campaign_id = b.campaign_id
)

-- показы: основа воронки
SELECT event_id, event_date, campaign_id, channel_id,
       'impression' AS event_type,
       CAST((1 + r_money % 20) / 100 AS Decimal(18, 2)) AS cost,
       CAST(0 AS Decimal(18, 2)) AS revenue,
       device, country
FROM ctee_base
UNION ALL
-- клики: только часть показов, зависит от кампании 
SELECT event_id + 20000, event_date, campaign_id, channel_id,
       'click' AS event_type,
       CAST((500 + r_money % 4500) / 100 AS Decimal(18, 2)) AS cost,
       CAST(0 AS Decimal(18, 2)) AS revenue,
       device, country
FROM ctee_base
WHERE r_click < 8 * campaign_id
UNION ALL
-- конверсии - 15% кликов
SELECT event_id + 40000, event_date, campaign_id, channel_id,
       'conversion' AS event_type,
       CAST(0 AS Decimal(18, 2)) AS cost,
       CAST((50000 + r_money % 450000) / 100 AS Decimal(18, 2)) AS revenue,
       device, country
FROM ctee_base
WHERE r_click < 8 * campaign_id AND r_conv < 15;