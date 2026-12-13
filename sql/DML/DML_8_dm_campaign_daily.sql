INSERT INTO dm_campaign_daily
(campaign_id, event_date, channel_id, impressions, clicks, conversions,
 spend, revenue, ctr, cvr, cpa, roi, updated_at)
SELECT
    campaign_id,
    event_date,
    channel_id,
    impressions,
    clicks,
    conversions,
    spend,
    revenue,
    if(impressions = 0, 0, clicks / impressions) AS ctr,
    if(clicks = 0, 0, conversions / clicks) AS cvr,
    if(conversions = 0, 0, toFloat64(spend) / conversions) AS cpa,
    if(spend = 0, 0, toFloat64(revenue - spend) / toFloat64(spend)) AS roi,
    now() AS updated_at
FROM
(
    SELECT
        campaign_id,
        event_date,
        channel_id,
        countIf(event_type = 'impression') AS impressions,
        countIf(event_type = 'click') AS clicks,
        countIf(event_type = 'conversion') AS conversions,
        sum(cost) AS spend,
        sum(revenue) AS revenue
    FROM raw_ads_events
    GROUP BY campaign_id, event_date, channel_id
);

OPTIMIZE TABLE dm_campaign_daily FINAL;