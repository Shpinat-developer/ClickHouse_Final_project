CREATE TABLE IF NOT EXISTS raw_ads_events
(
    event_id     UInt64,
    event_date   Date,
    campaign_id  UInt32,
    channel_id   UInt32,
    event_type   Enum8('impression' = 1, 'click' = 2, 'conversion' = 3),
    cost         Decimal(18, 2),
    revenue      Decimal(18, 2),
    device       Enum8('mobile' = 1, 'desktop' = 2, 'tablet' = 3),
    country      LowCardinality(String)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(event_date)
ORDER BY (campaign_id, event_date, event_type, event_id)
TTL event_date + INTERVAL 12 MONTH DELETE;