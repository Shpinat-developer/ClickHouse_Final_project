--Top-5 каналов по CPA 

SELECT
    m.channel_id,
    ch.channel_name,
    sum(m.spend)       AS total_spend,
    sum(m.conversions) AS total_conversions,
    round(toFloat64(sum(m.spend)) / sum(m.conversions), 2) AS cpa
FROM dm_campaign_daily AS m FINAL
INNER JOIN dim_channels AS ch FINAL ON ch.channel_id = m.channel_id
GROUP BY m.channel_id, ch.channel_name
HAVING sum(m.conversions) > 0
ORDER BY cpa ASC
LIMIT 5;
