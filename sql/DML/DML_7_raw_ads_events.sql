truncate table raw_ads_events;

INSERT INTO raw_ads_events
(event_id, event_date, campaign_id, channel_id, event_type, cost, revenue, device, country)
with cte_src as (
select 
a.*, b.start_date, b.end_date, b.channel_id
from 
(
    SELECT
        number + 1                                    AS event_id,
        toUInt32(cityHash64(number, 1) % 8 + 1)       AS campaign_id, --в справочнике dim_campaigns есть 8 кампаний. остаток от деления на 8 всегда 0,1,2,3,4,5,6,7 -> сгенерированные значения будут от 1 до 8
        cityHash64(number, 2) % 100                   AS r_type, --случайный %% (от 0 до 99), кот.потом сравним с порогами для определения типа события (event_type)
        cityHash64(number, 3)                         AS r_date, --случайное число, котрое потом используем для получения даты
        cityHash64(number, 4) % 100                   AS r_device, --случайный %% (от 0 до 99), кот.потом сравним с порогами для определения типа устройства (device)
        cityHash64(number, 5) % 2                     AS r_country, --случайное число 0 или 1 для последующего определения страны
        cityHash64(number, 6)                         AS r_money --случайное число для последующего использования при определение денежных показателей
     FROM numbers(20000)
) a
INNER join dim_campaigns b FINAL
ON a.campaign_id = b.campaign_id
)
select
	event_id,
	addDays(start_date, r_date % (dateDiff('day', start_date, least(end_date, toDate('2026-12-13'))) + 1)) AS event_date,
	campaign_id,
	channel_id,
	multiIf(r_type < 70, 'impression', r_type < 95, 'click', 'conversion') as event_type,
--показы - самые дешевые затраты, клики - дороже, на конверсию ничего не расходуем. т.к. потратили на клики
	multiIf(
        event_type = 'impression', toDecimal64(1 + r_money % 20, 2) / 100,
        event_type = 'click',      toDecimal64(500 + r_money % 4500, 2) / 100,
        toDecimal64(0, 2)) AS cost,
--выручку получаем только от событий conversion, для остальных типов выручка равна 0 
    if(event_type = 'conversion', toDecimal64(50000 + r_money % 450000, 2) / 100, toDecimal64(0, 2)) AS revenue,
    multiIf(r_device < 55, 'mobile', r_device < 90, 'desktop', 'tablet') AS device,
    arrayElement(['RU', 'BY'], r_country + 1) AS country
from cte_src;


