CREATE TABLE IF NOT EXISTS dim_campaigns
(
    campaign_id      UInt32,
    campaign_name    String,
    channel_id       UInt32,
    start_date       Date,
    end_date         Date,
    daily_budget     Decimal(18, 2),
    target_audience  String
)
ENGINE = ReplacingMergeTree
ORDER BY campaign_id;