--Кампании с CTR ниже 1%

SELECT
    m.campaign_id,
    c.campaign_name,
    sum(m.impressions) AS total_impressions,
    sum(m.clicks)      AS total_clicks,
    round(sum(m.clicks) / sum(m.impressions) * 100, 3) AS ctr_percent
FROM dm_campaign_daily AS m FINAL
INNER JOIN dim_campaigns AS c FINAL ON c.campaign_id = m.campaign_id
GROUP BY m.campaign_id, c.campaign_name
HAVING sum(m.impressions) > 0
   AND sum(m.clicks) / sum(m.impressions) < 0.01
ORDER BY ctr_percent ASC;