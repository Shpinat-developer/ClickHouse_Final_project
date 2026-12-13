CREATE TABLE IF NOT EXISTS dim_channels
(
    channel_id    UInt32,
    channel_name  String,
    channel_type  LowCardinality(String)
)
ENGINE = ReplacingMergeTree
ORDER BY channel_id;