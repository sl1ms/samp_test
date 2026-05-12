stock DonateShop:Init()
{
    cef_subscribe(DONATE_EVENT_CLIENT_READY, DonateShopText(DonateShop:OnClientReady));
    cef_subscribe(DONATE_EVENT_CLIENT_CLOSE, DonateShopText(DonateShop:OnClientClose));
    cef_subscribe(DONATE_EVENT_CLIENT_BUY, DonateShopText(DonateShop:OnClientBuy));
    return 1;
}

stock DonateShop:ResetPlayerData(playerId)
{
    g_DonatePlayerData[playerId] = g_DonatePlayerDefault;
    g_DonatePlayerData[playerId][DONATE_PLAYER_BALANCE_RUB] = 1000;
    return 1;
}

stock DonateShop:GetProductIndexById(productId)
{
    for(new productIndex; productIndex < sizeof(g_DonateProducts); productIndex++)
    {
        if(g_DonateProducts[productIndex][DONATE_PRODUCT_ID] == productId)
            return productIndex;
    }
    return -1;
}

stock DonateShop:PushCatalog(playerId)
{
    for(new productIndex; productIndex < sizeof(g_DonateProducts); productIndex++)
    {
        cef_emit_event
        (
            playerId,
            DONATE_EVENT_SERVER_CATALOG_ITEM,
            g_DonateProducts[productIndex][DONATE_PRODUCT_ID],
            g_DonateProducts[productIndex][DONATE_PRODUCT_CATEGORY],
            g_DonateProducts[productIndex][DONATE_PRODUCT_TITLE],
            g_DonateProducts[productIndex][DONATE_PRODUCT_PRICE_RUB],
            g_DonateProducts[productIndex][DONATE_PRODUCT_DESCRIPTION]
        );
    }

    cef_emit_event(playerId, DONATE_EVENT_SERVER_CATALOG_END);
    return 1;
}

stock DonateShop:Open(playerId)
{
    if(!GetPlayerData(playerId, PLAYER_AUTHORIZED))
        return SendClientMessage(playerId, -1, "Магазин доступен только после авторизации");

    if(!g_DonatePlayerData[playerId][DONATE_PLAYER_HAS_CEF])
        return SendClientMessage(playerId, -1, "Для донат-магазина нужен клиент с CEF плагином");

    if(g_DonatePlayerData[playerId][DONATE_PLAYER_BROWSER_OPEN])
    {
        cef_focus_browser(playerId, DONATE_CEF_BROWSER_ID, true);
        cef_hide_browser(playerId, DONATE_CEF_BROWSER_ID, false);
        return 1;
    }

    cef_create_browser(playerId, DONATE_CEF_BROWSER_ID, DONATE_CEF_URL, false, true);
    return 1;
}

stock DonateShop:Close(playerId)
{
    if(!g_DonatePlayerData[playerId][DONATE_PLAYER_BROWSER_OPEN])
        return 1;

    cef_destroy_browser(playerId, DONATE_CEF_BROWSER_ID);
    g_DonatePlayerData[playerId][DONATE_PLAYER_BROWSER_OPEN] = false;

    SendClientMessage(playerId, -1, "Донат-магазин закрыт");
    return 1;
}

public: DonateShop:OnClientReady(playerId, const arguments[])
{
    if(!g_DonatePlayerData[playerId][DONATE_PLAYER_BROWSER_OPEN])
        return 1;

    cef_emit_event
    (
        playerId,
        DONATE_EVENT_SERVER_SET_BALANCE,
        g_DonatePlayerData[playerId][DONATE_PLAYER_BALANCE_RUB]
    );

    DonateShop:PushCatalog(playerId);
    return 1;
}

public: DonateShop:OnClientClose(playerId, const arguments[])
{
    DonateShop:Close(playerId);
    return 1;
}

public: DonateShop:OnClientBuy(playerId, const arguments[])
{
    if(!g_DonatePlayerData[playerId][DONATE_PLAYER_BROWSER_OPEN])
        return 1;

    new
        productId,
        productAmount
    ;

    if(sscanf(arguments, "dd", productId, productAmount))
    {
        cef_emit_event(playerId, DONATE_EVENT_SERVER_PURCHASE_RESULT, 0, "Некорректные данные покупки");
        return 1;
    }

    if(productAmount < 1)
    {
        cef_emit_event(playerId, DONATE_EVENT_SERVER_PURCHASE_RESULT, 0, "Количество должно быть больше нуля");
        return 1;
    }

    new productIndex = DonateShop:GetProductIndexById(productId);

    if(productIndex == -1)
    {
        cef_emit_event(playerId, DONATE_EVENT_SERVER_PURCHASE_RESULT, 0, "Товар не найден");
        return 1;
    }

    new totalPrice = g_DonateProducts[productIndex][DONATE_PRODUCT_PRICE_RUB] * productAmount;

    if(g_DonatePlayerData[playerId][DONATE_PLAYER_BALANCE_RUB] < totalPrice)
    {
        cef_emit_event(playerId, DONATE_EVENT_SERVER_PURCHASE_RESULT, 0, "Недостаточно средств");
        return 1;
    }

    g_DonatePlayerData[playerId][DONATE_PLAYER_BALANCE_RUB] -= totalPrice;

    cef_emit_event
    (
        playerId,
        DONATE_EVENT_SERVER_SET_BALANCE,
        g_DonatePlayerData[playerId][DONATE_PLAYER_BALANCE_RUB]
    );

    cef_emit_event(playerId, DONATE_EVENT_SERVER_PURCHASE_RESULT, 1, "Покупка успешно оформлена");

    new buyMessage[128];
    format
    (
        buyMessage,
        sizeof buyMessage,
        "Вы купили %s x%d за %d RUB",
        g_DonateProducts[productIndex][DONATE_PRODUCT_TITLE],
        productAmount,
        totalPrice
    );
    SendClientMessage(playerId, -1, buyMessage);

    return 1;
}

CMD:Donate(playerId, params[])
{
    DonateShop:Open(playerId);
    return 1;
}

public OnCefInitialize(playerId, success)
{
    DonateShop:ResetPlayerData(playerId);

    g_DonatePlayerData[playerId][DONATE_PLAYER_HAS_CEF] = (success == 1);

    if(!success)
        SendClientMessage(playerId, -1, "CEF плагин не найден. Донат-магазин недоступен");

    return 1;
}

public OnCefBrowserCreated(playerId, browserId, statusCode)
{
    if(browserId != DONATE_CEF_BROWSER_ID)
        return 1;

    if(statusCode == 0)
    {
        SendClientMessage(playerId, -1, "Ошибка загрузки CEF интерфейса донат-магазина");
        return 1;
    }

    g_DonatePlayerData[playerId][DONATE_PLAYER_BROWSER_OPEN] = true;
    return 1;
}

public OnGameModeInit()
{
    DonateShop:Init();

    #if defined DONATE_OnGameModeInit
        return DONATE_OnGameModeInit();
    #else
        return 1;
    #endif
}

#if defined _ALS_OnGameModeInit
    #undef OnGameModeInit
#else
    #define _ALS_OnGameModeInit
#endif
#define OnGameModeInit DONATE_OnGameModeInit
#if defined DONATE_OnGameModeInit
    forward DONATE_OnGameModeInit();
#endif
