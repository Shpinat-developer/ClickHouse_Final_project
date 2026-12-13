INSERT INTO dim_channels (channel_id, channel_name, channel_type) VALUES
     (1, 'Telegram', 'messenger'),
     (2, 'WhatsApp', 'messenger'),
     (3, 'VK Реклама', 'social'),
     (4, 'Instagram', 'social'),
     (5, 'Email-рассылка', 'email'),
     (6, 'Блогеры Instagram', 'influencer');

OPTIMIZE TABLE dim_channels final;