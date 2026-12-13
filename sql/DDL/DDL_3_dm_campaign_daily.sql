CREATE TABLE IF NOT EXISTS dm_campaign_daily
(
    campaign_id  UInt32,
    event_date   Date,
    channel_id   UInt32,
    impressions  UInt64,
    clicks       UInt64,
    conversions  UInt64,
    spend        Decimal(18, 2),
    revenue      Decimal(18, 2),
    ctr          Float64,
    cvr          Float64,
    cpa          Float64,
    roi          Float64,
    updated_at   DateTime DEFAULT now()
)
ENGINE = ReplacingMergeTree(updated_at)
PARTITION BY toYYYYMM(event_date)
ORDER BY (campaign_id, event_date)
TTL event_date + INTERVAL 36 MONTH DELETE;