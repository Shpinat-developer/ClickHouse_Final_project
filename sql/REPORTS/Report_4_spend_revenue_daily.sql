--Динамика расходов и доходов по дням в разрезе кампаний (для примера выбрана campaign_id=1)

SET param_cid = 1;

SELECT
    event_date,
    spend,
    revenue,
    revenue - spend AS profit
FROM dm_campaign_daily FINAL
WHERE campaign_id = {cid:UInt32}
ORDER BY event_date;