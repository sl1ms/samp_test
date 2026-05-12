#define DonateShop:%0(%1)                       DSH__%0(%1)
#define DonateShopText(DonateShop:%0)          #DSH__%0

#define DONATE_SHOP_BROWSER_ID                 (45001)
#define DONATE_SHOP_BROWSER_URL                "https://your-hosting.example/donate_shop_cef/index.html"
#define DONATE_SHOP_START_BALANCE              (2500)

#define SetDonatePlayerData(%0,%1,%2)          g_DonatePlayerData[%0][%1] = %2
#define GetDonatePlayerData(%0,%1)             g_DonatePlayerData[%0][%1]

enum E_DONATE_CATEGORY
{
    DONATE_CATEGORY_OFFERS,
    DONATE_CATEGORY_STARTER_PACK,
    DONATE_CATEGORY_CASES,
    DONATE_CATEGORY_TRANSPORT,
    DONATE_CATEGORY_VIP,
    DONATE_CATEGORY_SERVICES
};

enum E_DONATE_PLAYER_DATA
{
    bool:DONATE_PLAYER_BROWSER_CREATED,
    bool:DONATE_PLAYER_BROWSER_OPEN,
    DONATE_PLAYER_BALANCE
};

enum E_DONATE_PRODUCT_DATA
{
    DONATE_PRODUCT_ID,
    E_DONATE_CATEGORY:DONATE_PRODUCT_CATEGORY,
    DONATE_PRODUCT_PRICE,
    DONATE_PRODUCT_OLD_PRICE,
    DONATE_PRODUCT_TITLE[48],
    DONATE_PRODUCT_DESCRIPTION[144],
    DONATE_PRODUCT_BADGE[24]
};

new g_DonatePlayerData[MAX_PLAYERS][E_DONATE_PLAYER_DATA];

new const g_DonateProductData[][E_DONATE_PRODUCT_DATA] =
{
    {101, DONATE_CATEGORY_OFFERS, 699, 999, "Весенний бонус", "Промо-пакет на пополнение с увеличенным бонусом к валюте магазина.", "-30%"},
    {102, DONATE_CATEGORY_OFFERS, 899, 1199, "Моментальная акция", "Разовая акция с моментальной доставкой бонусной валюты и скидкой на популярные позиции.", "-25%"},

    {201, DONATE_CATEGORY_STARTER_PACK, 1299, 1699, "Набор новичка", "Стартовый комплект: донат-валюта, кейс, Silver VIP и сервисный пакет.", "HIT"},

    {301, DONATE_CATEGORY_CASES, 399, 0, "Street Case", "Бюджетный кейс с шансом на валюту, VIP и редкие сервисы.", ""},
    {302, DONATE_CATEGORY_CASES, 799, 0, "Legend Case", "Премиальный кейс с повышенным шансом на транспорт и Gold VIP.", "TOP"},

    {401, DONATE_CATEGORY_TRANSPORT, 2199, 0, "Sultan RS", "Спортивный автомобиль для моментальной выдачи в личный транспорт.", ""},
    {402, DONATE_CATEGORY_TRANSPORT, 2499, 0, "NRG-500", "Быстрый мотоцикл для тех, кто хочет мобильность с первого дня.", "NEW"},

    {501, DONATE_CATEGORY_VIP, 599, 0, "Silver VIP 30 дней", "Базовые VIP-привилегии, бонус к ежедневной награде и отдельный чат.", ""},
    {502, DONATE_CATEGORY_VIP, 999, 0, "Gold VIP 30 дней", "Расширенные VIP-привилегии, бонус к зарплате и приоритетные команды.", "BEST"},

    {601, DONATE_CATEGORY_SERVICES, 249, 0, "Смена ника", "Разовая смена игрового ника без обращения к администрации.", ""},
    {602, DONATE_CATEGORY_SERVICES, 349, 0, "Сброс наказаний", "Снимает мелкие ограничения и очищает часть служебных отметок.", ""},
    {603, DONATE_CATEGORY_SERVICES, 449, 0, "Доп. слот аксессуаров", "Открывает дополнительный слот для аксессуаров персонажа.", ""}
};
