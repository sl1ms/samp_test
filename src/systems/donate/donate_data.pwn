#include <cef>

#define DonateShop:%0(%1)                        DONATE__%0(%1)
#define DonateShopText(DonateShop:%0)            #DONATE__%0

#define DONATE_CEF_BROWSER_ID                    (3100)
#define DONATE_CEF_URL                           "donate/index.html"

#define DONATE_EVENT_CLIENT_READY                "donate:client-ready"
#define DONATE_EVENT_CLIENT_CLOSE                "donate:close"
#define DONATE_EVENT_CLIENT_BUY                  "donate:buy"

#define DONATE_EVENT_SERVER_SET_BALANCE          "donate:set-balance"
#define DONATE_EVENT_SERVER_CATALOG_ITEM         "donate:catalog-item"
#define DONATE_EVENT_SERVER_CATALOG_END          "donate:catalog-end"
#define DONATE_EVENT_SERVER_PURCHASE_RESULT      "donate:purchase-result"

enum E_DONATE_CATEGORY
{
    DONATE_CATEGORY_PROMOTIONS,
    DONATE_CATEGORY_BEGINNER_PACK,
    DONATE_CATEGORY_CASES,
    DONATE_CATEGORY_TRANSPORT,
    DONATE_CATEGORY_VIP,
    DONATE_CATEGORY_SERVICES
};

enum E_DONATE_PRODUCT_DATA
{
    DONATE_PRODUCT_ID,
    DONATE_PRODUCT_CATEGORY,
    DONATE_PRODUCT_TITLE[48],
    DONATE_PRODUCT_PRICE_RUB,
    DONATE_PRODUCT_DESCRIPTION[96]
};

enum E_DONATE_PLAYER_DATA
{
    bool:DONATE_PLAYER_HAS_CEF,
    bool:DONATE_PLAYER_BROWSER_OPEN,
    DONATE_PLAYER_BALANCE_RUB
};

new g_DonatePlayerData[MAX_PLAYERS][E_DONATE_PLAYER_DATA];

new g_DonatePlayerDefault[E_DONATE_PLAYER_DATA] =
{
    false,
    false,
    0
};

new const g_DonateProducts[][E_DONATE_PRODUCT_DATA] =
{
    {1, _:DONATE_CATEGORY_PROMOTIONS, "Акция x2 коинов", 149, "Удваивает пополнение на 24 часа"},
    {2, _:DONATE_CATEGORY_PROMOTIONS, "Скидка 25% на VIP", 199, "Одноразовая скидка на любую VIP услугу"},

    {3, _:DONATE_CATEGORY_BEGINNER_PACK, "Набор Новичков S", 249, "50000$, basic car, 3 repair coupons"},
    {4, _:DONATE_CATEGORY_BEGINNER_PACK, "Набор Новичков L", 499, "150000$, bike, 10 repair coupons"},

    {5, _:DONATE_CATEGORY_CASES, "Кейс Бронза", 99, "Случайные предметы и валюта"},
    {6, _:DONATE_CATEGORY_CASES, "Кейс Платина", 349, "Повышенный шанс редкого дропа"},

    {7, _:DONATE_CATEGORY_TRANSPORT, "Sultan RS (365 дней)", 799, "Персональный транспорт в гараже"},
    {8, _:DONATE_CATEGORY_TRANSPORT, "Infernus (30 дней)", 599, "Временный транспорт высокого класса"},

    {9, _:DONATE_CATEGORY_VIP, "VIP Silver (30 дней)", 299, "Бонус к зарплате и командам"},
    {10, _:DONATE_CATEGORY_VIP, "VIP Gold (30 дней)", 599, "Максимальный набор VIP преимуществ"},

    {11, _:DONATE_CATEGORY_SERVICES, "Смена ника", 149, "Единоразовая смена имени персонажа"},
    {12, _:DONATE_CATEGORY_SERVICES, "Разбан аккаунта", 999, "Снятие активной блокировки"}
};
