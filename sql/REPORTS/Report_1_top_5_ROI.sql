--Топ-5 кампаний по ROI за 7 дней

SELECT
    m.campaign_id,
    c.campaign_name,
    sum(m.spend)   AS total_spend,
    sum(m.revenue) AS total_revenue,
    round((sum(m.revenue) - sum(m.spend)) / sum(m.spend), 4) AS roi
FROM dm_campaign_daily AS m FINAL
INNER JOIN dim_campaigns AS c FINAL ON c.campaign_id = m.campaign_id
WHERE m.event_date >= today() - 6
GROUP BY m.campaign_id, c.campaign_name
HAVING sum(m.spend) > 0
ORDER BY roi DESC
LIMIT 5;