INSERT INTO donate_categories (code, title, sort_order, is_active)
VALUES
('PROMOTIONS', 'Акции', 1, 1),
('BEGINNER_PACK', 'Набор новичков', 2, 1),
('CASES', 'Кейсы', 3, 1),
('TRANSPORT', 'Транспорт', 4, 1),
('VIP', 'ВИП', 5, 1),
('SERVICES', 'Услуги', 6, 1);

INSERT INTO donate_products
(
    category_id,
    code,
    title,
    description,
    kind,
    base_price_rub,
    stock,
    is_active,
    payload
)
VALUES
((SELECT id FROM donate_categories WHERE code = 'PROMOTIONS'), 'promo_x2_coin', 'Акция x2 коинов', 'Удваивает пополнение на 24 часа', 'PROMOTION', 149, NULL, 1, NULL),
((SELECT id FROM donate_categories WHERE code = 'PROMOTIONS'), 'promo_vip_25', 'Скидка 25% на VIP', 'Одноразовая скидка на любую VIP услугу', 'PROMOTION', 199, NULL, 1, NULL),
((SELECT id FROM donate_categories WHERE code = 'BEGINNER_PACK'), 'pack_newbie_s', 'Набор Новичков S', '50000$, basic car, 3 repair coupons', 'PACK', 249, NULL, 1, NULL),
((SELECT id FROM donate_categories WHERE code = 'BEGINNER_PACK'), 'pack_newbie_l', 'Набор Новичков L', '150000$, bike, 10 repair coupons', 'PACK', 499, NULL, 1, NULL),
((SELECT id FROM donate_categories WHERE code = 'CASES'), 'case_bronze', 'Кейс Бронза', 'Случайные предметы и валюта', 'CASE', 99, NULL, 1, NULL),
((SELECT id FROM donate_categories WHERE code = 'CASES'), 'case_platinum', 'Кейс Платина', 'Повышенный шанс редкого дропа', 'CASE', 349, NULL, 1, NULL),
((SELECT id FROM donate_categories WHERE code = 'TRANSPORT'), 'vehicle_sultan_rs', 'Sultan RS (365 дней)', 'Персональный транспорт в гараже', 'TRANSPORT', 799, NULL, 1, JSON_OBJECT('modelId', 560, 'days', 365)),
((SELECT id FROM donate_categories WHERE code = 'TRANSPORT'), 'vehicle_infernus_30', 'Infernus (30 дней)', 'Временный транспорт высокого класса', 'TRANSPORT', 599, NULL, 1, JSON_OBJECT('modelId', 411, 'days', 30)),
((SELECT id FROM donate_categories WHERE code = 'VIP'), 'vip_silver_30', 'VIP Silver (30 дней)', 'Бонус к зарплате и командам', 'VIP', 299, NULL, 1, JSON_OBJECT('vipLevel', 'silver', 'days', 30)),
((SELECT id FROM donate_categories WHERE code = 'VIP'), 'vip_gold_30', 'VIP Gold (30 дней)', 'Максимальный набор VIP преимуществ', 'VIP', 599, NULL, 1, JSON_OBJECT('vipLevel', 'gold', 'days', 30)),
((SELECT id FROM donate_categories WHERE code = 'SERVICES'), 'service_rename', 'Смена ника', 'Единоразовая смена имени персонажа', 'SERVICE', 149, NULL, 1, JSON_OBJECT('service', 'rename')),
((SELECT id FROM donate_categories WHERE code = 'SERVICES'), 'service_unban', 'Разбан аккаунта', 'Снятие активной блокировки', 'SERVICE', 999, NULL, 1, JSON_OBJECT('service', 'unban'));
