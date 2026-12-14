**Структура проекта**

- Все скрипты лежат в папке SQL
- SQL/DDL - скрипты создания базы и таблиц 
- SQL/DLM - скрипт заполнения таблиц
- DQL/REPOTS - скрипты для формирования отчетов
- REPORT.md - отчет о проделанной работе

**Последвательность запуска**

**Шаг1:** запускаем скрипты SQL/DDL, последовательность:

  - DDL_0_db_create.sql
  - DDL_1_dim_channels.sql
  - DDL_2_dim_campaigns.sql
  - DDL_3_dm_campaign_daily.sql
  - DDL_4_raw_ads_events.sql

**Шаг2:** запускаем скрипты SQL/DML, последовательность:

  - DML_5_dim_channels.sql
  - DML_6_dim_campaigns.sql
  - DML_7_raw_ads_events.sql
  - DML_8_dm_campaign_daily.sql

**Шаг3:** запускаем формирование отчетов, последовательность:

  - Report_1_top_5_ROI.sql
  - Report_2_top_5_channel_CPA.sql
  - Report_3_CTR_less_1_percent.sql
  - Report_4_spend_revenue_daily.sql
  - Report_5_spend_vs_daily_budget.sql

**Проверки**

Проверки из описания задания были пройдены

**Дополнительное задание**

Дополнительное задание не делала, т.к. посчитала раз оно дополнительное, то не обязательное. Просьба венуть работу на доработку, если оно обязательное

**Обработка замечаний по итогам первой итерации проверки**

Все замечания были обработан, соответствующие комментарии добавлены в файл COMMENTS.md


