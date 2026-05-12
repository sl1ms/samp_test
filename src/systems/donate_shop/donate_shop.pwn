#include <yapj>

stock DonateShop:GetProductIndex(productId)
{
    for(new productIndex; productIndex < sizeof(g_DonateProductData); productIndex++)
    {
        if(g_DonateProductData[productIndex][DONATE_PRODUCT_ID] == productId)
        {
            return productIndex;
        }
    }

    return -1;
}

stock DonateShop:ResetPlayerData(playerid)
{
    SetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_CREATED, false);
    SetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_OPEN, false);

    // Временный стартовый баланс, пока веб-оплата не синхронизирована с сервером.
    SetDonatePlayerData(playerid, DONATE_PLAYER_BALANCE, DONATE_SHOP_START_BALANCE);

    return 1;
}

stock DonateShop:Sync(playerid)
{
    new
        playerName[MAX_PLAYER_NAME],
        stateJson[192]
    ;

    GetPlayerName(playerid, playerName, MAX_PLAYER_NAME);

    format
    (
        stateJson, sizeof(stateJson),
        "{\"playerName\":\"%s\",\"balance\":%d}",
        playerName,
        GetDonatePlayerData(playerid, DONATE_PLAYER_BALANCE)
    );

    yapj_emit_event(playerid, "donate:shop:state", YAPJ_STRING(stateJson));

    return 1;
}

stock DonateShop:Open(playerid)
{
    if(!GetPlayerData(playerid, PLAYER_AUTHORIZED))
    {
        return SendClientMessage(playerid, -1, "Откройте магазин после авторизации.");
    }

    if(!yapj_player_has_plugin(playerid))
    {
        return SendClientMessage(playerid, -1, "Для донат-магазина нужен клиент с YAPJ/CEF.");
    }

    if(!GetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_CREATED))
    {
        yapj_create_browser(playerid, DONATE_SHOP_BROWSER_ID, DONATE_SHOP_BROWSER_URL, false, true);
        SetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_CREATED, true);
    }
    else
    {
        yapj_load_url(playerid, DONATE_SHOP_BROWSER_ID, DONATE_SHOP_BROWSER_URL);
    }

    yapj_hide_browser(playerid, DONATE_SHOP_BROWSER_ID, false);
    yapj_set_focus(playerid, DONATE_SHOP_BROWSER_ID, true);

    TogglePlayerControllable(playerid, false);
    SetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_OPEN, true);

    SetTimerEx(DonateShopText(DonateShop:DeferredSync), 350, false, "d", playerid);

    return 1;
}

stock DonateShop:Close(playerid)
{
    if(!GetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_CREATED))
    {
        return 1;
    }

    yapj_set_focus(playerid, DONATE_SHOP_BROWSER_ID, false);
    yapj_hide_browser(playerid, DONATE_SHOP_BROWSER_ID, true);

    TogglePlayerControllable(playerid, true);
    SetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_OPEN, false);

    return 1;
}

public: DonateShop:DeferredSync(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    if(!GetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_OPEN))
    {
        return 1;
    }

    DonateShop:Sync(playerid);

    return 1;
}

public: DonateShop:OnPurchase(playerid, const arguments[])
{
    new
        productId = strval(arguments),
        productIndex = DonateShop:GetProductIndex(productId),
        responseJson[224]
    ;

    if(productIndex == -1)
    {
        format
        (
            responseJson, sizeof(responseJson),
            "{\"success\":false,\"message\":\"Товар не найден.\",\"balance\":%d}",
            GetDonatePlayerData(playerid, DONATE_PLAYER_BALANCE)
        );

        yapj_emit_event(playerid, "donate:shop:response", YAPJ_STRING(responseJson));
        return 1;
    }

    new
        productPrice = g_DonateProductData[productIndex][DONATE_PRODUCT_PRICE],
        playerBalance = GetDonatePlayerData(playerid, DONATE_PLAYER_BALANCE)
    ;

    if(playerBalance < productPrice)
    {
        format
        (
            responseJson, sizeof(responseJson),
            "{\"success\":false,\"message\":\"Недостаточно донат-валюты.\",\"balance\":%d}",
            playerBalance
        );

        yapj_emit_event(playerid, "donate:shop:response", YAPJ_STRING(responseJson));
        return 1;
    }

    playerBalance -= productPrice;
    SetDonatePlayerData(playerid, DONATE_PLAYER_BALANCE, playerBalance);

    format
    (
        responseJson, sizeof(responseJson),
        "{\"success\":true,\"message\":\"Покупка: %s\",\"balance\":%d}",
        g_DonateProductData[productIndex][DONATE_PRODUCT_TITLE],
        playerBalance
    );

    yapj_emit_event(playerid, "donate:shop:response", YAPJ_STRING(responseJson));

    format
    (
        FormatData_144, sizeof(FormatData_144),
        "Вы купили %s за %d DC",
        g_DonateProductData[productIndex][DONATE_PRODUCT_TITLE],
        productPrice
    );

    SendClientMessage(playerid, -1, FormatData_144);

    return 1;
}

public: DonateShop:OnClose(playerid, const arguments[])
{
    #pragma unused arguments
    DonateShop:Close(playerid);
    return 1;
}

CMD:donate(playerid, params[])
{
    #pragma unused params
    return DonateShop:Open(playerid);
}

public OnGameModeInit()
{
    yapj_subscribe("donate:shop:purchase", DonateShopText(DonateShop:OnPurchase));
    yapj_subscribe("donate:shop:close", DonateShopText(DonateShop:OnClose));

    #if defined DonateShop_OnGameModeInit
        return DonateShop_OnGameModeInit();
    #else
        return 1;
    #endif
}
#if defined _ALS_OnGameModeInit
    #undef OnGameModeInit
#else
    #define _ALS_OnGameModeInit
#endif
#define OnGameModeInit DonateShop_OnGameModeInit
#if defined DonateShop_OnGameModeInit
    forward DonateShop_OnGameModeInit();
#endif

public OnPlayerConnect(playerid)
{
    DonateShop:ResetPlayerData(playerid);

    #if defined DonateShop_OnPlayerConnect
        return DonateShop_OnPlayerConnect(playerid);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerConnect
    #undef OnPlayerConnect
#else
    #define _ALS_OnPlayerConnect
#endif
#define OnPlayerConnect DonateShop_OnPlayerConnect
#if defined DonateShop_OnPlayerConnect
    forward DonateShop_OnPlayerConnect(playerid);
#endif

public OnPlayerDisconnect(playerid, reason)
{
    if(GetDonatePlayerData(playerid, DONATE_PLAYER_BROWSER_CREATED))
    {
        DonateShop:Close(playerid);
        yapj_destroy_browser(playerid, DONATE_SHOP_BROWSER_ID);
    }

    DonateShop:ResetPlayerData(playerid);

    #if defined DonateShop_OnPlayerDisconnect
        return DonateShop_OnPlayerDisconnect(playerid, reason);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerDisconnect
    #undef OnPlayerDisconnect
#else
    #define _ALS_OnPlayerDisconnect
#endif
#define OnPlayerDisconnect DonateShop_OnPlayerDisconnect
#if defined DonateShop_OnPlayerDisconnect
    forward DonateShop_OnPlayerDisconnect(playerid, reason);
#endif
