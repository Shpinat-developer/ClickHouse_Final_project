-- Фактические затраты vs дневной бюджет

--по дням
SELECT
    m.campaign_id,
    c.campaign_name,
    m.event_date,
    c.daily_budget,
    m.spend,
    round(toFloat64(m.spend) / toFloat64(c.daily_budget) * 100, 2) AS budget_used_percent,
    multiIf(m.spend > c.daily_budget, 'превышение',
            m.spend = c.daily_budget, 'ровно в бюджет',
            'в пределах бюджета') AS budget_status
FROM dm_campaign_daily AS m FINAL
INNER JOIN dim_campaigns AS c FINAL ON c.campaign_id = m.campaign_id
WHERE c.daily_budget > 0
ORDER BY m.campaign_id, m.event_date;

--По кампании в целом
SELECT
    m.campaign_id,
    c.campaign_name,
    sum(m.spend)  AS total_spend,
    count() * any(c.daily_budget) AS total_budget,
    round(toFloat64(sum(m.spend)) / toFloat64(count() * any(c.daily_budget)) * 100, 2) AS budget_used_percent
FROM dm_campaign_daily AS m FINAL
INNER JOIN dim_campaigns AS c FINAL ON c.campaign_id = m.campaign_id
WHERE c.daily_budget > 0
GROUP BY m.campaign_id, c.campaign_name
ORDER BY budget_used_percent DESC;