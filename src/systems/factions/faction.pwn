new g_PlayerFactionInvite[MAX_PLAYERS];
new g_PlayerFactionInviteBy[MAX_PLAYERS];

new bool:g_PlayerIsTied[MAX_PLAYERS];
new g_PlayerEscortTarget[MAX_PLAYERS];
new g_PlayerEscortBy[MAX_PLAYERS];

new g_PlayerJailTime[MAX_PLAYERS];
new g_PlayerWantedLevel[MAX_PLAYERS];
new bool:g_PlayerHasMedicalCertificate[MAX_PLAYERS];
new g_PlayerLastCallTick[MAX_PLAYERS];

new g_FactionDeliveryRequested[MAX_FACTIONS + 1];
new bool:g_FactionDeliveryInTransit[MAX_FACTIONS + 1];

new g_NewsMapIconSlot = 50;

static const Float:FACTION_JAIL_POS[3] = {264.6288, 77.5742, 1001.0391};
static const Float:FACTION_JAIL_RELEASE_POS[3] = {1544.7335, -1675.6152, 13.5599};

stock FACTION:FormattedMessage(playerid, colorCode, const messageFormat[], {Float, _}:...)
{
    static messageBuffer[192];
    vformat(messageBuffer, sizeof messageBuffer, messageFormat, 4);
    SendClientMessage(playerid, colorCode, messageBuffer);
    return 1;
}

stock bool:FACTION:IsVehicleValid(vehicleId)
{
    return (1 <= vehicleId <= MAX_VEHICLES);
}

stock FACTION:GetFactionStaticId(factionIndex)
{
    if(factionIndex < 0 || factionIndex >= MAX_FACTIONS)
    {
        return 0;
    }
    return GetFactionData(factionIndex, FACTION_STATIC_ID);
}

stock FACTION:GetFreeFactionIndex()
{
    for(new factionIndex = 0; factionIndex < MAX_FACTIONS; factionIndex++)
    {
        if(!GetFactionData(factionIndex, FACTION_EXISTS))
        {
            return factionIndex;
        }
    }
    return INVALID_FACTION_INDEX;
}

stock FACTION:GetFactionIndexByStaticId(factionStaticId)
{
    if(factionStaticId <= 0)
    {
        return INVALID_FACTION_INDEX;
    }

    for(new factionIndex = 0; factionIndex < MAX_FACTIONS; factionIndex++)
    {
        if(!GetFactionData(factionIndex, FACTION_EXISTS))
        {
            continue;
        }

        if(GetFactionData(factionIndex, FACTION_STATIC_ID) == factionStaticId)
        {
            return factionIndex;
        }
    }
    return INVALID_FACTION_INDEX;
}

stock FACTION:GetFactionIndexByStaticIdOrNone(factionStaticId)
{
    if(factionStaticId <= 0)
    {
        return INVALID_FACTION_INDEX;
    }
    return FACTION:GetFactionIndexByStaticId(factionStaticId);
}

stock FACTION:ResetFactionData()
{
    for(new factionIndex = 0; factionIndex < MAX_FACTIONS; factionIndex++)
    {
        SetFactionData(factionIndex, FACTION_EXISTS, false);
        SetFactionData(factionIndex, FACTION_SQL_ID, 0);
        SetFactionData(factionIndex, FACTION_STATIC_ID, 0);
        SetFactionData(factionIndex, FACTION_TYPE, FACTION_TYPE_NONE);
        format(GetFactionData(factionIndex, FACTION_NAME), MAX_FACTION_NAME, "");
        SetFactionData(factionIndex, FACTION_BALANCE, 0);
        SetFactionData(factionIndex, FACTION_MATERIALS, 0);

        g_FactionDeliveryRequested[factionIndex] = 0;
        g_FactionDeliveryInTransit[factionIndex] = false;

        for(new rankNumber = 0; rankNumber <= MAX_FACTION_RANKS; rankNumber++)
        {
            SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NUMBER, 0);
            format(GetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NAME), MAX_FACTION_RANK_NAME, "");
            SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_PERMISSIONS, 0);
            SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_SKIN, 0);
        }
    }

    for(new blacklistIndex = 0; blacklistIndex < MAX_FACTION_BLACKLIST_ENTRIES; blacklistIndex++)
    {
        g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_EXISTS] = false;
        g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_FACTION_ID] = 0;
        g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_PLAYER_ID] = 0;
        format(g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_REASON], 64, "");
    }

    for(new playerId = 0; playerId < MAX_PLAYERS; playerId++)
    {
        g_PlayerFactionInvite[playerId] = INVALID_FACTION_INDEX;
        g_PlayerFactionInviteBy[playerId] = INVALID_PLAYER_ID;

        g_PlayerIsTied[playerId] = false;
        g_PlayerEscortTarget[playerId] = INVALID_PLAYER_ID;
        g_PlayerEscortBy[playerId] = INVALID_PLAYER_ID;

        g_PlayerJailTime[playerId] = 0;
        g_PlayerWantedLevel[playerId] = 0;
        g_PlayerHasMedicalCertificate[playerId] = false;
        g_PlayerLastCallTick[playerId] = 0;
    }
    return 1;
}

stock bool:FACTION:IsValidFaction(factionIndex)
{
    if(factionIndex < 0 || factionIndex >= MAX_FACTIONS)
    {
        return false;
    }
    return bool:GetFactionData(factionIndex, FACTION_EXISTS);
}

stock bool:FACTION:IsPlayerInFaction(playerid)
{
    return bool:FACTION:IsValidFaction(GetPlayerData(playerid, PLAYER_FACTION_ID));
}

stock bool:FACTION:IsValidRank(factionIndex, rankNumber)
{
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return false;
    }

    if(rankNumber < 1 || rankNumber > MAX_FACTION_RANKS)
    {
        return false;
    }

    return GetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NUMBER) == rankNumber;
}

stock bool:FACTION:IsFactionType(factionIndex, factionType)
{
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return false;
    }
    return GetFactionData(factionIndex, FACTION_TYPE) == factionType;
}

stock FACTION:GetDefaultRankPermissions(rankNumber)
{
    new permissionMask = 0;

    switch(rankNumber)
    {
        case 1:
        {
            permissionMask = FACTION_PERMISSION_WAREHOUSE | FACTION_PERMISSION_CALLS;
        }
        case 2:
        {
            permissionMask =
                FACTION_PERMISSION_WAREHOUSE
                | FACTION_PERMISSION_CALLS
                | FACTION_PERMISSION_MEGAPHONE
                | FACTION_PERMISSION_SPECIAL_ACTIONS
                | FACTION_PERMISSION_VEHICLES;
        }
        case 3:
        {
            permissionMask =
                FACTION_PERMISSION_WAREHOUSE
                | FACTION_PERMISSION_CALLS
                | FACTION_PERMISSION_MEGAPHONE
                | FACTION_PERMISSION_SPECIAL_ACTIONS
                | FACTION_PERMISSION_VEHICLES
                | FACTION_PERMISSION_MANAGE_MEMBERS;
        }
        case 4:
        {
            permissionMask =
                FACTION_PERMISSION_WAREHOUSE
                | FACTION_PERMISSION_CALLS
                | FACTION_PERMISSION_MEGAPHONE
                | FACTION_PERMISSION_SPECIAL_ACTIONS
                | FACTION_PERMISSION_VEHICLES
                | FACTION_PERMISSION_MANAGE_MEMBERS
                | FACTION_PERMISSION_BLACKLIST
                | FACTION_PERMISSION_FINANCE;
        }
        case 5:
        {
            permissionMask =
                FACTION_PERMISSION_MANAGE_MEMBERS
                | FACTION_PERMISSION_EDIT_RANKS
                | FACTION_PERMISSION_BLACKLIST
                | FACTION_PERMISSION_WAREHOUSE
                | FACTION_PERMISSION_VEHICLES
                | FACTION_PERMISSION_FINANCE
                | FACTION_PERMISSION_SPECIAL_ACTIONS
                | FACTION_PERMISSION_MEGAPHONE
                | FACTION_PERMISSION_CALLS;
        }
    }
    return permissionMask;
}

stock FACTION:GetFactionTypeText(factionType, output[], outputSize)
{
    switch(factionType)
    {
        case FACTION_TYPE_GOVERNMENT:
        {
            format(output, outputSize, "Government");
        }
        case FACTION_TYPE_CRIMINAL:
        {
            format(output, outputSize, "Criminal");
        }
        case FACTION_TYPE_MEDIA:
        {
            format(output, outputSize, "Media");
        }
        case FACTION_TYPE_MEDICAL:
        {
            format(output, outputSize, "Medical");
        }
        default:
        {
            format(output, outputSize, "None");
        }
    }
    return 1;
}

stock FACTION:WriteLog(factionId, actorId, targetId, const actionName[], const actionDetails[])
{
    return FACTION:LogAction(factionId, actorId, targetId, actionName, actionDetails);
}

stock bool:FACTION:HasPermission(playerid, permission)
{
    if(!FACTION:IsPlayerInFaction(playerid))
    {
        return false;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    new rankNumber = GetPlayerData(playerid, PLAYER_FACTION_RANK);

    if(!FACTION:IsValidRank(factionId, rankNumber))
    {
        return false;
    }

    new rankPermissions = GetFactionRankData(factionId, rankNumber, FACTION_RANK_PERMISSIONS);
    return bool:((rankPermissions & permission) != 0);
}

stock bool:FACTION:RequireMembership(playerid)
{
    if(FACTION:IsPlayerInFaction(playerid))
    {
        return true;
    }
    SendClientMessage(playerid, -1, "Вы не состоите во фракции.");
    return false;
}

stock bool:FACTION:RequirePermission(playerid, permission)
{
    if(!FACTION:RequireMembership(playerid))
    {
        return false;
    }

    if(FACTION:HasPermission(playerid, permission))
    {
        return true;
    }

    SendClientMessage(playerid, -1, "Недостаточно прав для действия.");
    return false;
}

stock FACTION:BuildDateTime(output[], outputSize)
{
    new yearValue;
    new monthValue;
    new dayValue;
    new hourValue;
    new minuteValue;
    new secondValue;

    getdate(yearValue, monthValue, dayValue);
    gettime(hourValue, minuteValue, secondValue);

    format(
        output, outputSize,
        "%04d-%02d-%02d %02d:%02d:%02d",
        yearValue, monthValue, dayValue, hourValue, minuteValue, secondValue
    );
    return 1;
}

stock FACTION:SaveFactionState(factionIndex)
{
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return 0;
    }

    new factionStaticId = FACTION:GetFactionStaticId(factionIndex);
    if(factionStaticId <= 0)
    {
        return 0;
    }

    new saveQuery[196];
    mysql_format(
        mysql, saveQuery, sizeof saveQuery,
        "UPDATE "DB_FACTIONS" SET `balance` = %d, `materials` = %d WHERE `faction_id` = %d LIMIT 1",
        GetFactionData(factionIndex, FACTION_BALANCE),
        GetFactionData(factionIndex, FACTION_MATERIALS),
        factionStaticId
    );
    mysql_tquery(mysql, saveQuery);
    return 1;
}

stock FACTION:LogAction(factionIndex, actorId, targetId, const actionName[], const actionDetails[])
{
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return 0;
    }

    new factionStaticId = FACTION:GetFactionStaticId(factionIndex);
    if(factionStaticId <= 0)
    {
        return 0;
    }

    new logQuery[356];
    mysql_format(
        mysql, logQuery, sizeof logQuery,
        "INSERT INTO "DB_FACTION_LOGS" (`faction_id`, `actor_id`, `target_id`, `action`, `details`) VALUES (%d, %d, %d, '%e', '%e')",
        factionStaticId,
        actorId,
        targetId,
        actionName,
        actionDetails
    );
    mysql_tquery(mysql, logQuery);
    return 1;
}

stock FACTION:SendFactionMessage(factionIndex, colorCode, const messageText[])
{
    for(new targetPlayerId = 0; targetPlayerId < MAX_PLAYERS; targetPlayerId++)
    {
        if(!IsPlayerConnected(targetPlayerId))
        {
            continue;
        }

        if(GetPlayerData(targetPlayerId, PLAYER_FACTION_ID) != factionIndex)
        {
            continue;
        }

        SendClientMessage(targetPlayerId, colorCode, messageText);
    }
    return 1;
}

stock FACTION:ApplyFactionSkin(playerid)
{
    if(!FACTION:IsPlayerInFaction(playerid))
    {
        return 0;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    new rankNumber = GetPlayerData(playerid, PLAYER_FACTION_RANK);
    if(!FACTION:IsValidRank(factionId, rankNumber))
    {
        return 0;
    }

    new skinId = GetFactionRankData(factionId, rankNumber, FACTION_RANK_SKIN);
    if(skinId > 0)
    {
        SetPlayerSkin(playerid, skinId);
    }
    return 1;
}

stock FACTION:SetPlayerFactionData(playerid, factionIndex, rankNumber, const joinedAt[])
{
    SetPlayerData(playerid, PLAYER_FACTION_ID, factionIndex);
    SetPlayerData(playerid, PLAYER_FACTION_RANK, rankNumber);
    format(GetPlayerData(playerid, PLAYER_FACTION_JOINED_AT), 20, "%s", joinedAt);
    return 1;
}

stock FACTION:RemovePlayerFromFaction(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 0;
    }

    if(GetPlayerData(playerid, PLAYER_ID) > 0)
    {
        new removeQuery[128];
        mysql_format(
            mysql, removeQuery, sizeof removeQuery,
            "DELETE FROM "DB_FACTION_MEMBERS" WHERE `player_id` = %d LIMIT 1",
            GetPlayerData(playerid, PLAYER_ID)
        );
        mysql_tquery(mysql, removeQuery);
    }

    FACTION:SetPlayerFactionData(playerid, INVALID_FACTION_INDEX, 0, "");
    return 1;
}

stock FACTION:AssignPlayerToFaction(playerid, factionIndex, rankNumber)
{
    if(!IsPlayerConnected(playerid))
    {
        return 0;
    }

    if(!FACTION:IsValidFaction(factionIndex) || !FACTION:IsValidRank(factionIndex, rankNumber))
    {
        return 0;
    }

    new factionStaticId = FACTION:GetFactionStaticId(factionIndex);
    if(factionStaticId <= 0)
    {
        return 0;
    }

    new dateTimeString[20];
    FACTION:BuildDateTime(dateTimeString, sizeof dateTimeString);
    FACTION:SetPlayerFactionData(playerid, factionIndex, rankNumber, dateTimeString);

    new memberQuery[256];
    mysql_format(
        mysql, memberQuery, sizeof memberQuery,
        "INSERT INTO "DB_FACTION_MEMBERS" (`player_id`, `faction_id`, `rank_number`, `joined_at`) VALUES (%d, %d, %d, '%e') ON DUPLICATE KEY UPDATE `faction_id` = VALUES(`faction_id`), `rank_number` = VALUES(`rank_number`), `joined_at` = VALUES(`joined_at`)",
        GetPlayerData(playerid, PLAYER_ID),
        factionStaticId,
        rankNumber,
        dateTimeString
    );
    mysql_tquery(mysql, memberQuery);

    FACTION:ApplyFactionSkin(playerid);
    return 1;
}

stock FACTION:AppendBlacklistEntry(factionIndex, playerDbId, const reasonText[])
{
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return 0;
    }

    new factionStaticId = FACTION:GetFactionStaticId(factionIndex);
    if(factionStaticId <= 0)
    {
        return 0;
    }

    for(new blacklistIndex = 0; blacklistIndex < MAX_FACTION_BLACKLIST_ENTRIES; blacklistIndex++)
    {
        if(!g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_EXISTS])
        {
            g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_EXISTS] = true;
            g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_FACTION_ID] = factionStaticId;
            g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_PLAYER_ID] = playerDbId;
            format(g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_REASON], 64, "%s", reasonText);
            return 1;
        }

        if(
            g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_FACTION_ID] == factionStaticId
            && g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_PLAYER_ID] == playerDbId
        )
        {
            format(g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_REASON], 64, "%s", reasonText);
            return 1;
        }
    }
    return 0;
}

stock bool:FACTION:IsBlacklisted(factionIndex, playerDbId)
{
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return false;
    }

    new factionStaticId = FACTION:GetFactionStaticId(factionIndex);
    if(factionStaticId <= 0)
    {
        return false;
    }

    if(playerDbId <= 0)
    {
        return false;
    }

    for(new blacklistIndex = 0; blacklistIndex < MAX_FACTION_BLACKLIST_ENTRIES; blacklistIndex++)
    {
        if(!g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_EXISTS])
        {
            continue;
        }

        if(
            g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_FACTION_ID] == factionStaticId
            && g_FactionBlacklistData[blacklistIndex][FACTION_BLACKLIST_PLAYER_ID] == playerDbId
        )
        {
            return true;
        }
    }
    return false;
}

stock FACTION:LoadPlayerData(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 0;
    }

    if(GetPlayerData(playerid, PLAYER_ID) <= 0)
    {
        return 0;
    }

    new memberQuery[156];
    mysql_format(
        mysql, memberQuery, sizeof memberQuery,
        "SELECT `faction_id`, `rank_number`, `joined_at` FROM "DB_FACTION_MEMBERS" WHERE `player_id` = %d LIMIT 1",
        GetPlayerData(playerid, PLAYER_ID)
    );
    mysql_tquery(mysql, memberQuery, FACTION_TEXT(FACTION:OnPlayerFactionLoaded), "d", playerid);
    return 1;
}

public: FACTION:OnPlayerFactionLoaded(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    FACTION:SetPlayerFactionData(playerid, INVALID_FACTION_INDEX, 0, "");

    if(!cache_num_rows())
    {
        return 1;
    }

    new factionStaticId;
    new factionIndex;
    new rankNumber;
    cache_get_value_name_int(0, "faction_id", factionStaticId);
    cache_get_value_name_int(0, "rank_number", rankNumber);

    factionIndex = FACTION:GetFactionIndexByStaticId(factionStaticId);
    if(!FACTION:IsValidFaction(factionIndex) || !FACTION:IsValidRank(factionIndex, rankNumber))
    {
        FACTION:RemovePlayerFromFaction(playerid);
        return 1;
    }

    new joinedAt[20];
    cache_get_value_name(0, "joined_at", joinedAt, sizeof joinedAt);
    FACTION:SetPlayerFactionData(playerid, factionIndex, rankNumber, joinedAt);
    SetPlayerData(playerid, PLAYER_FACTION_LOADED, true);
    FACTION:ApplyFactionSkin(playerid);
    return 1;
}

public: FACTION:OnCreateTableFactions()
{
    static const createFactionRanksTableQuery[] =
        "CREATE TABLE IF NOT EXISTS "DB_FACTION_RANKS" ("
        "`sql_id` INT NOT NULL AUTO_INCREMENT,"
        "`faction_id` INT NOT NULL,"
        "`rank_number` TINYINT NOT NULL,"
        "`name` VARCHAR(32) NOT NULL,"
        "`permissions` INT NOT NULL DEFAULT 0,"
        "`skin` INT NOT NULL DEFAULT 0,"
        "PRIMARY KEY (`sql_id`),"
        "UNIQUE KEY `uq_faction_rank` (`faction_id`, `rank_number`)"
        ") ENGINE=InnoDB DEFAULT CHARSET=cp1251 COLLATE=cp1251_general_ci";

    mysql_tquery(mysql, createFactionRanksTableQuery, FACTION_TEXT(FACTION:OnCreateTableFactionRanks));
    return 1;
}

public: FACTION:OnCreateTableFactionRanks()
{
    static const createFactionMembersTableQuery[] =
        "CREATE TABLE IF NOT EXISTS "DB_FACTION_MEMBERS" ("
        "`player_id` INT NOT NULL,"
        "`faction_id` INT NOT NULL,"
        "`rank_number` TINYINT NOT NULL,"
        "`joined_at` DATETIME NOT NULL,"
        "PRIMARY KEY (`player_id`),"
        "KEY `idx_members_faction_id` (`faction_id`)"
        ") ENGINE=InnoDB DEFAULT CHARSET=cp1251 COLLATE=cp1251_general_ci";

    mysql_tquery(mysql, createFactionMembersTableQuery, FACTION_TEXT(FACTION:OnCreateTableFactionMembers));
    return 1;
}

public: FACTION:OnCreateTableFactionMembers()
{
    static const createFactionBlacklistTableQuery[] =
        "CREATE TABLE IF NOT EXISTS "DB_FACTION_BLACKLIST" ("
        "`sql_id` INT NOT NULL AUTO_INCREMENT,"
        "`faction_id` INT NOT NULL,"
        "`player_id` INT NOT NULL,"
        "`reason` VARCHAR(64) NOT NULL,"
        "`created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,"
        "PRIMARY KEY (`sql_id`),"
        "UNIQUE KEY `uq_blacklist_faction_player` (`faction_id`, `player_id`)"
        ") ENGINE=InnoDB DEFAULT CHARSET=cp1251 COLLATE=cp1251_general_ci";

    mysql_tquery(mysql, createFactionBlacklistTableQuery, FACTION_TEXT(FACTION:OnCreateTableFactionBlacklist));
    return 1;
}

public: FACTION:OnCreateTableFactionBlacklist()
{
    static const createFactionLogsTableQuery[] =
        "CREATE TABLE IF NOT EXISTS "DB_FACTION_LOGS" ("
        "`sql_id` BIGINT NOT NULL AUTO_INCREMENT,"
        "`faction_id` INT NOT NULL,"
        "`actor_id` INT NOT NULL,"
        "`target_id` INT NOT NULL,"
        "`action` VARCHAR(32) NOT NULL,"
        "`details` VARCHAR(128) NOT NULL,"
        "`created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,"
        "PRIMARY KEY (`sql_id`),"
        "KEY `idx_logs_faction_id` (`faction_id`)"
        ") ENGINE=InnoDB DEFAULT CHARSET=cp1251 COLLATE=cp1251_general_ci";

    mysql_tquery(mysql, createFactionLogsTableQuery, FACTION_TEXT(FACTION:OnCreateTableFactionLogs));
    return 1;
}

public: FACTION:OnCreateTableFactionLogs()
{
    static const seedFactionsQuery[] =
        "INSERT IGNORE INTO "DB_FACTIONS" (`faction_id`, `type`, `name`, `balance`, `materials`) VALUES "
        "(1, 1, 'Government', 500000, 1000),"
        "(2, 1, 'MVD', 250000, 700),"
        "(3, 1, 'GIBDD', 200000, 600),"
        "(4, 1, 'Army', 300000, 1200),"
        "(5, 1, 'FSB', 300000, 900),"
        "(6, 1, 'FSIN', 180000, 500),"
        "(7, 2, 'OPG', 150000, 500),"
        "(8, 3, 'Media', 100000, 200),"
        "(9, 4, 'Hospital', 220000, 400)";

    mysql_tquery(mysql, seedFactionsQuery, FACTION_TEXT(FACTION:OnSeedFactionsDone));
    return 1;
}

public: FACTION:OnSeedFactionsDone()
{
    new selectFactionsQuery[96];
    mysql_format(
        mysql, selectFactionsQuery, sizeof selectFactionsQuery,
        "SELECT `sql_id`, `faction_id`, `type`, `name`, `balance`, `materials` FROM "DB_FACTIONS" ORDER BY `faction_id` ASC"
    );
    mysql_tquery(mysql, selectFactionsQuery, FACTION_TEXT(FACTION:OnLoadFactions));
    return 1;
}

public: FACTION:OnLoadFactions()
{
    for(new rowIndex = 0; rowIndex < cache_num_rows(); rowIndex++)
    {
        if(rowIndex >= MAX_FACTIONS)
        {
            continue;
        }

        cache_get_value_name_int(rowIndex, "sql_id", g_FactionData[rowIndex][FACTION_SQL_ID]);
        cache_get_value_name_int(rowIndex, "faction_id", g_FactionData[rowIndex][FACTION_STATIC_ID]);
        cache_get_value_name_int(rowIndex, "type", g_FactionData[rowIndex][FACTION_TYPE]);
        cache_get_value_name(rowIndex, "name", GetFactionData(rowIndex, FACTION_NAME), MAX_FACTION_NAME);
        cache_get_value_name_int(rowIndex, "balance", g_FactionData[rowIndex][FACTION_BALANCE]);
        cache_get_value_name_int(rowIndex, "materials", g_FactionData[rowIndex][FACTION_MATERIALS]);
        SetFactionData(rowIndex, FACTION_EXISTS, true);
    }

    new ranksQuery[128];
    mysql_format(
        mysql, ranksQuery, sizeof ranksQuery,
        "INSERT IGNORE INTO "DB_FACTION_RANKS" (`faction_id`, `rank_number`, `name`, `permissions`, `skin`) VALUES %s",
        FACTION:BuildDefaultRanksSeed()
    );
    mysql_tquery(mysql, ranksQuery, FACTION_TEXT(FACTION:OnSeedRanksDone));
    return 1;
}

stock FACTION:BuildDefaultRanksSeed()
{
    static rankSeedQuery[2048];
    format(rankSeedQuery, sizeof rankSeedQuery, "");

    new bool:hasRows = false;
    for(new factionIndex = 0; factionIndex < MAX_FACTIONS; factionIndex++)
    {
        if(!FACTION:IsValidFaction(factionIndex))
        {
            continue;
        }

        new factionStaticId = FACTION:GetFactionStaticId(factionIndex);
        if(factionStaticId <= 0)
        {
            continue;
        }

        for(new rankNumber = 1; rankNumber <= 5; rankNumber++)
        {
            new rankName[32];
            format(rankName, sizeof rankName, "Rank %d", rankNumber);

            new rowChunk[128];
            mysql_format(
                mysql, rowChunk, sizeof rowChunk,
                "%s(%d, %d, '%e', %d, %d)",
                hasRows ? "," : "",
                factionStaticId,
                rankNumber,
                rankName,
                FACTION:GetDefaultRankPermissions(rankNumber),
                0
            );
            format(rankSeedQuery, sizeof rankSeedQuery, "%s%s", rankSeedQuery, rowChunk);
            hasRows = true;
        }
    }

    if(!hasRows)
    {
        format(rankSeedQuery, sizeof rankSeedQuery, "(1, 1, 'Rank 1', 0, 0)");
    }
    return rankSeedQuery;
}

public: FACTION:OnSeedRanksDone()
{
    new selectRanksQuery[128];
    mysql_format(
        mysql, selectRanksQuery, sizeof selectRanksQuery,
        "SELECT `faction_id`, `rank_number`, `name`, `permissions`, `skin` FROM "DB_FACTION_RANKS" ORDER BY `faction_id`, `rank_number`"
    );
    mysql_tquery(mysql, selectRanksQuery, FACTION_TEXT(FACTION:OnLoadRanks));
    return 1;
}

public: FACTION:OnLoadRanks()
{
    for(new rowIndex = 0; rowIndex < cache_num_rows(); rowIndex++)
    {
        new factionStaticId;
        new factionIndex;
        new rankNumber;
        cache_get_value_name_int(rowIndex, "faction_id", factionStaticId);
        cache_get_value_name_int(rowIndex, "rank_number", rankNumber);

        factionIndex = FACTION:GetFactionIndexByStaticId(factionStaticId);
        if(!FACTION:IsValidFaction(factionIndex))
        {
            continue;
        }
        if(rankNumber < 1 || rankNumber > MAX_FACTION_RANKS)
        {
            continue;
        }

        SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NUMBER, rankNumber);
        cache_get_value_name(rowIndex, "name", GetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NAME), MAX_FACTION_RANK_NAME);
        cache_get_value_name_int(rowIndex, "permissions", g_FactionRankData[factionIndex][rankNumber][FACTION_RANK_PERMISSIONS]);
        cache_get_value_name_int(rowIndex, "skin", g_FactionRankData[factionIndex][rankNumber][FACTION_RANK_SKIN]);
    }

    mysql_tquery(
        mysql,
        "SELECT `faction_id`, `player_id`, `reason` FROM "DB_FACTION_BLACKLIST,
        FACTION_TEXT(FACTION:OnLoadBlacklist)
    );
    return 1;
}

public: FACTION:OnLoadBlacklist()
{
    for(new rowIndex = 0; rowIndex < cache_num_rows(); rowIndex++)
    {
        new factionStaticId;
        new factionIndex;
        new playerDbId;
        new reasonText[64];

        cache_get_value_name_int(rowIndex, "faction_id", factionStaticId);
        cache_get_value_name_int(rowIndex, "player_id", playerDbId);
        cache_get_value_name(rowIndex, "reason", reasonText, sizeof reasonText);

        factionIndex = FACTION:GetFactionIndexByStaticId(factionStaticId);
        if(!FACTION:IsValidFaction(factionIndex))
        {
            continue;
        }

        FACTION:AppendBlacklistEntry(factionIndex, playerDbId, reasonText);
    }

    printf("[Factions] Загружено фракций: %d", cache_num_rows());
    return 1;
}

stock FACTION:Init()
{
    FACTION:ResetFactionData();

    static const createFactionsTableQuery[] =
        "CREATE TABLE IF NOT EXISTS "DB_FACTIONS" ("
        "`sql_id` INT NOT NULL AUTO_INCREMENT,"
        "`faction_id` INT NOT NULL,"
        "`type` TINYINT NOT NULL,"
        "`name` VARCHAR(48) NOT NULL,"
        "`balance` INT NOT NULL DEFAULT 0,"
        "`materials` INT NOT NULL DEFAULT 0,"
        "PRIMARY KEY (`sql_id`),"
        "UNIQUE KEY `uq_factions_faction_id` (`faction_id`)"
        ") ENGINE=InnoDB DEFAULT CHARSET=cp1251 COLLATE=cp1251_general_ci";

    mysql_tquery(mysql, createFactionsTableQuery, FACTION_TEXT(FACTION:OnCreateTableFactions));
    SetTimer(FACTION_TEXT(FACTION:OnFactionTick), 1000, true);
    return 1;
}

public: FACTION:OnFactionTick()
{
    for(new playerId = 0; playerId < MAX_PLAYERS; playerId++)
    {
        if(!IsPlayerConnected(playerId))
        {
            continue;
        }

        if(g_PlayerJailTime[playerId] > 0)
        {
            g_PlayerJailTime[playerId]--;
            if(g_PlayerJailTime[playerId] == 0)
            {
                SetPlayerInterior(playerId, 0);
                SetPlayerPos(playerId, FACTION_JAIL_RELEASE_POS[0], FACTION_JAIL_RELEASE_POS[1], FACTION_JAIL_RELEASE_POS[2]);
                SendClientMessage(playerId, -1, "Срок ареста завершен.");
            }
        }

        if(g_PlayerEscortBy[playerId] != INVALID_PLAYER_ID)
        {
            new officerId = g_PlayerEscortBy[playerId];
            if(!IsPlayerConnected(officerId))
            {
                g_PlayerEscortBy[playerId] = INVALID_PLAYER_ID;
                continue;
            }

            if(g_PlayerEscortTarget[officerId] != playerId)
            {
                g_PlayerEscortBy[playerId] = INVALID_PLAYER_ID;
                continue;
            }

            if(!IsPlayerInRangeOfPoint(playerId, 25.0, FACTION_JAIL_POS[0], FACTION_JAIL_POS[1], FACTION_JAIL_POS[2]))
            {
                new Float:officerX;
                new Float:officerY;
                new Float:officerZ;
                GetPlayerPos(officerId, officerX, officerY, officerZ);
                SetPlayerPos(playerId, officerX + 1.0, officerY, officerZ);
            }
        }
    }
    return 1;
}

CMD:fstats(playerid, params[])
{
    if(!FACTION:RequireMembership(playerid))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    new rankNumber = GetPlayerData(playerid, PLAYER_FACTION_RANK);

    new factionTypeText[24];
    FACTION:GetFactionTypeText(GetFactionData(factionId, FACTION_TYPE), factionTypeText, sizeof factionTypeText);

    SendFormattedMessage(playerid, -1, "Фракция: %s (ID: %d)", GetFactionData(factionId, FACTION_NAME), factionId);
    SendFormattedMessage(playerid, -1, "Тип: %s | Ранг: %d (%s)", factionTypeText, rankNumber, GetFactionRankData(factionId, rankNumber, FACTION_RANK_NAME));
    SendFormattedMessage(playerid, -1, "Баланс: %d | Материалы: %d", GetFactionData(factionId, FACTION_BALANCE), GetFactionData(factionId, FACTION_MATERIALS));
    SendFormattedMessage(playerid, -1, "Личные материалы: %d | Медкиты: %d", GetPlayerData(playerid, PLAYER_MATERIALS), GetPlayerData(playerid, PLAYER_MEDKITS));
    return 1;
}

CMD:franks(playerid, params[])
{
    if(!FACTION:RequireMembership(playerid))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    SendClientMessage(playerid, -1, "------ Ранги фракции ------");
    for(new rankNumber = 1; rankNumber <= MAX_FACTION_RANKS; rankNumber++)
    {
        if(!FACTION:IsValidRank(factionId, rankNumber))
        {
            continue;
        }

        SendFormattedMessage(
            playerid,
            -1,
            "#%d: %s | Права: %d | Скин: %d",
            rankNumber,
            GetFactionRankData(factionId, rankNumber, FACTION_RANK_NAME),
            GetFactionRankData(factionId, rankNumber, FACTION_RANK_PERMISSIONS),
            GetFactionRankData(factionId, rankNumber, FACTION_RANK_SKIN)
        );
    }
    return 1;
}

CMD:f(playerid, params[])
{
    if(!FACTION:RequireMembership(playerid))
    {
        return 1;
    }

    if(!strlen(params))
    {
        return SendClientMessage(playerid, -1, "Использование: /f [сообщение]");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);

    new messageBuffer[164];
    format(
        messageBuffer, sizeof messageBuffer,
        "[F] %s[%d]: %s",
        GetPlayerData(playerid, PLAYER_NAME),
        GetPlayerData(playerid, PLAYER_FACTION_RANK),
        params
    );
    FACTION:SendFactionMessage(factionId, 0x76B4FFFF, messageBuffer);
    return 1;
}

CMD:fm(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_MEGAPHONE))
    {
        return 1;
    }

    if(!strlen(params))
    {
        return SendClientMessage(playerid, -1, "Использование: /fm [сообщение]");
    }

    new Float:playerX;
    new Float:playerY;
    new Float:playerZ;
    GetPlayerPos(playerid, playerX, playerY, playerZ);

    new messageBuffer[170];
    format(messageBuffer, sizeof messageBuffer, "[MEGAPHONE] %s: %s", GetPlayerData(playerid, PLAYER_NAME), params);

    for(new targetPlayerId = 0; targetPlayerId < MAX_PLAYERS; targetPlayerId++)
    {
        if(!IsPlayerConnected(targetPlayerId))
        {
            continue;
        }

        if(!IsPlayerInRangeOfPoint(targetPlayerId, 35.0, playerX, playerY, playerZ))
        {
            continue;
        }

        SendClientMessage(targetPlayerId, 0xFFD54FFF, messageBuffer);
    }
    return 1;
}

CMD:finvite(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_MANAGE_MEMBERS))
    {
        return 1;
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /finvite [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(targetPlayerId == playerid)
    {
        return SendClientMessage(playerid, -1, "Нельзя пригласить себя.");
    }

    if(FACTION:IsPlayerInFaction(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок уже состоит во фракции.");
    }

    new factionIndex = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(FACTION:IsBlacklisted(factionIndex, GetPlayerData(targetPlayerId, PLAYER_ID)))
    {
        return SendClientMessage(playerid, -1, "Игрок находится в blacklist этой фракции.");
    }

    g_PlayerFactionInvite[targetPlayerId] = factionIndex;
    g_PlayerFactionInviteBy[targetPlayerId] = playerid;

    SendFormattedMessage(playerid, -1, "Приглашение отправлено игроку %s.", GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendFormattedMessage(
        targetPlayerId, -1,
        "Вы получили приглашение во фракцию %s. Используйте /faccept.",
        GetFactionData(factionIndex, FACTION_NAME)
    );
    return 1;
}

CMD:faccept(playerid, params[])
{
    if(g_PlayerFactionInvite[playerid] == INVALID_FACTION_INDEX)
    {
        return SendClientMessage(playerid, -1, "У вас нет активных приглашений.");
    }

    if(FACTION:IsPlayerInFaction(playerid))
    {
        g_PlayerFactionInvite[playerid] = INVALID_FACTION_INDEX;
        g_PlayerFactionInviteBy[playerid] = INVALID_PLAYER_ID;
        return SendClientMessage(playerid, -1, "Вы уже состоите во фракции.");
    }

    new factionIndex = g_PlayerFactionInvite[playerid];
    if(!FACTION:IsValidFaction(factionIndex))
    {
        g_PlayerFactionInvite[playerid] = INVALID_FACTION_INDEX;
        g_PlayerFactionInviteBy[playerid] = INVALID_PLAYER_ID;
        return SendClientMessage(playerid, -1, "Фракция приглашения недоступна.");
    }

    if(FACTION:IsBlacklisted(factionIndex, GetPlayerData(playerid, PLAYER_ID)))
    {
        g_PlayerFactionInvite[playerid] = INVALID_FACTION_INDEX;
        g_PlayerFactionInviteBy[playerid] = INVALID_PLAYER_ID;
        return SendClientMessage(playerid, -1, "Вы в blacklist этой фракции.");
    }

    FACTION:AssignPlayerToFaction(playerid, factionIndex, 1);
    FACTION:LogAction(
        factionIndex,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(playerid, PLAYER_ID),
        "join",
        "Игрок принял приглашение"
    );

    SendFormattedMessage(playerid, -1, "Вы вступили во фракцию %s.", GetFactionData(factionIndex, FACTION_NAME));

    g_PlayerFactionInvite[playerid] = INVALID_FACTION_INDEX;
    g_PlayerFactionInviteBy[playerid] = INVALID_PLAYER_ID;
    return 1;
}

CMD:fkick(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_MANAGE_MEMBERS))
    {
        return 1;
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fkick [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(GetPlayerData(targetPlayerId, PLAYER_FACTION_ID) != factionId)
    {
        return SendClientMessage(playerid, -1, "Игрок не в вашей фракции.");
    }

    if(GetPlayerData(targetPlayerId, PLAYER_FACTION_RANK) >= GetPlayerData(playerid, PLAYER_FACTION_RANK))
    {
        return SendClientMessage(playerid, -1, "Нельзя уволить игрока с равным/высшим рангом.");
    }

    FACTION:RemovePlayerFromFaction(targetPlayerId);
    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(targetPlayerId, PLAYER_ID),
        "kick",
        "Игрок исключен из фракции"
    );

    SendFormattedMessage(playerid, -1, "Игрок %s исключен.", GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendClientMessage(targetPlayerId, -1, "Вы исключены из фракции.");
    return 1;
}

CMD:frankset(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_MANAGE_MEMBERS))
    {
        return 1;
    }

    new targetPlayerId;
    new rankNumber;
    if(sscanf(params, "ud", targetPlayerId, rankNumber))
    {
        return SendClientMessage(playerid, -1, "Использование: /frankset [playerid] [rank]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(GetPlayerData(targetPlayerId, PLAYER_FACTION_ID) != factionId)
    {
        return SendClientMessage(playerid, -1, "Игрок не в вашей фракции.");
    }

    if(!FACTION:IsValidRank(factionId, rankNumber))
    {
        return SendClientMessage(playerid, -1, "Такого ранга нет.");
    }

    if(rankNumber >= GetPlayerData(playerid, PLAYER_FACTION_RANK))
    {
        return SendClientMessage(playerid, -1, "Нельзя выдать равный/высший ранг.");
    }

    SetPlayerData(targetPlayerId, PLAYER_FACTION_RANK, rankNumber);
    FACTION:ApplyFactionSkin(targetPlayerId);

    new updateQuery[196];
    mysql_format(
        mysql, updateQuery, sizeof updateQuery,
        "UPDATE "DB_FACTION_MEMBERS" SET `rank_number` = %d WHERE `player_id` = %d LIMIT 1",
        rankNumber,
        GetPlayerData(targetPlayerId, PLAYER_ID)
    );
    mysql_tquery(mysql, updateQuery);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(targetPlayerId, PLAYER_ID),
        "rank_set",
        "Изменение ранга"
    );
    SendFormattedMessage(playerid, -1, "Игроку %s выдан ранг %d.", GetPlayerData(targetPlayerId, PLAYER_NAME), rankNumber);
    return 1;
}

CMD:frankperm(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_EDIT_RANKS))
    {
        return 1;
    }

    new rankNumber;
    new permissionMask;
    if(sscanf(params, "dd", rankNumber, permissionMask))
    {
        return SendClientMessage(playerid, -1, "Использование: /frankperm [rank] [permissions]");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsValidRank(factionId, rankNumber))
    {
        return SendClientMessage(playerid, -1, "Такого ранга нет.");
    }

    SetFactionRankData(factionId, rankNumber, FACTION_RANK_PERMISSIONS, permissionMask);

    new updateQuery[192];
    mysql_format(
        mysql, updateQuery, sizeof updateQuery,
        "UPDATE "DB_FACTION_RANKS" SET `permissions` = %d WHERE `faction_id` = %d AND `rank_number` = %d LIMIT 1",
        permissionMask, factionId, rankNumber
    );
    mysql_tquery(mysql, updateQuery);

    FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "rank_perm", "Редактирование прав ранга");
    SendFormattedMessage(playerid, -1, "Права ранга %d обновлены.", rankNumber);
    return 1;
}

CMD:frankname(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_EDIT_RANKS))
    {
        return 1;
    }

    new rankNumber;
    new rankName[MAX_FACTION_RANK_NAME];
    if(sscanf(params, "ds[32]", rankNumber, rankName))
    {
        return SendClientMessage(playerid, -1, "Использование: /frankname [rank] [name]");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsValidRank(factionId, rankNumber))
    {
        return SendClientMessage(playerid, -1, "Такого ранга нет.");
    }

    format(GetFactionRankData(factionId, rankNumber, FACTION_RANK_NAME), MAX_FACTION_RANK_NAME, "%s", rankName);

    new updateQuery[192];
    mysql_format(
        mysql, updateQuery, sizeof updateQuery,
        "UPDATE "DB_FACTION_RANKS" SET `name` = '%e' WHERE `faction_id` = %d AND `rank_number` = %d LIMIT 1",
        rankName, factionId, rankNumber
    );
    mysql_tquery(mysql, updateQuery);

    FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "rank_name", "Редактирование названия ранга");
    SendFormattedMessage(playerid, -1, "Название ранга %d обновлено.", rankNumber);
    return 1;
}

CMD:frankskin(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_EDIT_RANKS))
    {
        return 1;
    }

    new rankNumber;
    new skinId;
    if(sscanf(params, "dd", rankNumber, skinId))
    {
        return SendClientMessage(playerid, -1, "Использование: /frankskin [rank] [skinId]");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsValidRank(factionId, rankNumber))
    {
        return SendClientMessage(playerid, -1, "Такого ранга нет.");
    }

    SetFactionRankData(factionId, rankNumber, FACTION_RANK_SKIN, skinId);

    new updateQuery[192];
    mysql_format(
        mysql, updateQuery, sizeof updateQuery,
        "UPDATE "DB_FACTION_RANKS" SET `skin` = %d WHERE `faction_id` = %d AND `rank_number` = %d LIMIT 1",
        skinId, factionId, rankNumber
    );
    mysql_tquery(mysql, updateQuery);

    FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "rank_skin", "Редактирование скина ранга");
    SendFormattedMessage(playerid, -1, "Скин ранга %d обновлен.", rankNumber);
    return 1;
}

CMD:fblacklist(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_BLACKLIST))
    {
        return 1;
    }

    new targetPlayerId;
    new reasonText[64];
    if(sscanf(params, "us[64]", targetPlayerId, reasonText))
    {
        return SendClientMessage(playerid, -1, "Использование: /fblacklist [playerid] [reason]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(targetPlayerId == playerid)
    {
        return SendClientMessage(playerid, -1, "Нельзя добавить себя.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    new targetDbId = GetPlayerData(targetPlayerId, PLAYER_ID);
    if(targetDbId <= 0)
    {
        return SendClientMessage(playerid, -1, "У игрока нет ID аккаунта.");
    }

    FACTION:AppendBlacklistEntry(factionId, targetDbId, reasonText);

    new blacklistQuery[256];
    mysql_format(
        mysql, blacklistQuery, sizeof blacklistQuery,
        "INSERT INTO "DB_FACTION_BLACKLIST" (`faction_id`, `player_id`, `reason`) VALUES (%d, %d, '%e') ON DUPLICATE KEY UPDATE `reason` = VALUES(`reason`)",
        factionId, targetDbId, reasonText
    );
    mysql_tquery(mysql, blacklistQuery);

    if(GetPlayerData(targetPlayerId, PLAYER_FACTION_ID) == factionId)
    {
        FACTION:RemovePlayerFromFaction(targetPlayerId);
        SendClientMessage(targetPlayerId, -1, "Вы были добавлены в blacklist и исключены из фракции.");
    }

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        targetDbId,
        "blacklist_add",
        reasonText
    );
    SendFormattedMessage(playerid, -1, "Игрок %s добавлен в blacklist.", GetPlayerData(targetPlayerId, PLAYER_NAME));
    return 1;
}

CMD:fdeposit(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_FINANCE))
    {
        return 1;
    }

    new amount;
    if(sscanf(params, "d", amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /fdeposit [amount]");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Сумма должна быть положительной.");
    }

    if(GetPlayerMoney(playerid) < amount)
    {
        return SendClientMessage(playerid, -1, "Недостаточно денег.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    GivePlayerMoney(playerid, -amount);
    SetFactionData(factionId, FACTION_BALANCE, GetFactionData(factionId, FACTION_BALANCE) + amount);
    FACTION:SaveFactionState(factionId);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        0,
        "finance_deposit",
        "Пополнение счета фракции"
    );
    SendFormattedMessage(playerid, -1, "Вы пополнили счет фракции на %d.", amount);
    return 1;
}

CMD:fwithdraw(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_FINANCE))
    {
        return 1;
    }

    new amount;
    if(sscanf(params, "d", amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /fwithdraw [amount]");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Сумма должна быть положительной.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(GetFactionData(factionId, FACTION_BALANCE) < amount)
    {
        return SendClientMessage(playerid, -1, "Недостаточно средств на счете фракции.");
    }

    SetFactionData(factionId, FACTION_BALANCE, GetFactionData(factionId, FACTION_BALANCE) - amount);
    GivePlayerMoney(playerid, amount);
    FACTION:SaveFactionState(factionId);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        0,
        "finance_withdraw",
        "Списание со счета фракции"
    );
    SendFormattedMessage(playerid, -1, "Вы сняли со счета фракции %d.", amount);
    return 1;
}

CMD:fsalary(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_FINANCE))
    {
        return 1;
    }

    new targetPlayerId;
    new amount;
    if(sscanf(params, "ud", targetPlayerId, amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /fsalary [playerid] [amount]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Сумма должна быть положительной.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(GetPlayerData(targetPlayerId, PLAYER_FACTION_ID) != factionId)
    {
        return SendClientMessage(playerid, -1, "Игрок не в вашей фракции.");
    }

    if(GetFactionData(factionId, FACTION_BALANCE) < amount)
    {
        return SendClientMessage(playerid, -1, "Недостаточно средств фракции.");
    }

    SetFactionData(factionId, FACTION_BALANCE, GetFactionData(factionId, FACTION_BALANCE) - amount);
    GivePlayerMoney(targetPlayerId, amount);
    FACTION:SaveFactionState(factionId);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(targetPlayerId, PLAYER_ID),
        "salary",
        "Выдача зарплаты"
    );

    SendFormattedMessage(playerid, -1, "Зарплата %d выдана игроку %s.", amount, GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendFormattedMessage(targetPlayerId, -1, "Вы получили зарплату %d.", amount);
    return 1;
}

CMD:fmaterials(playerid, params[])
{
    if(!FACTION:RequireMembership(playerid))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    SendFormattedMessage(playerid, -1, "Материалы склада: %d.", GetFactionData(factionId, FACTION_MATERIALS));
    SendFormattedMessage(playerid, -1, "Личные материалы: %d.", GetPlayerData(playerid, PLAYER_MATERIALS));
    return 1;
}

CMD:fwarehouse(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_WAREHOUSE))
    {
        return 1;
    }

    new actionName[12];
    new amount;
    if(sscanf(params, "s[12]d", actionName, amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /fwarehouse [deposit/take] [amount]");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Количество должно быть положительным.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!strcmp(actionName, "deposit", true))
    {
        if(GetPlayerData(playerid, PLAYER_MATERIALS) < amount)
        {
            return SendClientMessage(playerid, -1, "У вас недостаточно материалов.");
        }

        SetPlayerData(playerid, PLAYER_MATERIALS, GetPlayerData(playerid, PLAYER_MATERIALS) - amount);
        SetFactionData(factionId, FACTION_MATERIALS, GetFactionData(factionId, FACTION_MATERIALS) + amount);
        FACTION:SaveFactionState(factionId);

        FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "warehouse_deposit", "Пополнение склада");
        SendFormattedMessage(playerid, -1, "На склад добавлено %d материалов.", amount);
        return 1;
    }

    if(!strcmp(actionName, "take", true))
    {
        if(GetFactionData(factionId, FACTION_MATERIALS) < amount)
        {
            return SendClientMessage(playerid, -1, "На складе недостаточно материалов.");
        }

        SetFactionData(factionId, FACTION_MATERIALS, GetFactionData(factionId, FACTION_MATERIALS) - amount);
        SetPlayerData(playerid, PLAYER_MATERIALS, GetPlayerData(playerid, PLAYER_MATERIALS) + amount);
        FACTION:SaveFactionState(factionId);

        FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "warehouse_take", "Выдача со склада");
        SendFormattedMessage(playerid, -1, "Со склада взято %d материалов.", amount);
        return 1;
    }

    SendClientMessage(playerid, -1, "Доступные действия: deposit, take.");
    return 1;
}

CMD:fdelivery(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_WAREHOUSE))
    {
        return 1;
    }

    new actionName[12];
    new amount;
    if(sscanf(params, "s[12]d", actionName, amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /fdelivery [request/complete] [amount]");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!strcmp(actionName, "request", true))
    {
        if(amount <= 0)
        {
            return SendClientMessage(playerid, -1, "Количество должно быть положительным.");
        }

        g_FactionDeliveryRequested[factionId] = amount;
        g_FactionDeliveryInTransit[factionId] = true;

        FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "delivery_request", "Создание заявки на поставку");
        SendFormattedMessage(playerid, -1, "Заявка на поставку %d материалов создана.", amount);
        return 1;
    }

    if(!strcmp(actionName, "complete", true))
    {
        if(!g_FactionDeliveryInTransit[factionId])
        {
            return SendClientMessage(playerid, -1, "Нет активной поставки.");
        }

        if(amount <= 0)
        {
            return SendClientMessage(playerid, -1, "Количество должно быть положительным.");
        }

        if(amount > g_FactionDeliveryRequested[factionId])
        {
            amount = g_FactionDeliveryRequested[factionId];
        }

        SetFactionData(factionId, FACTION_MATERIALS, GetFactionData(factionId, FACTION_MATERIALS) + amount);
        g_FactionDeliveryRequested[factionId] -= amount;

        if(g_FactionDeliveryRequested[factionId] <= 0)
        {
            g_FactionDeliveryRequested[factionId] = 0;
            g_FactionDeliveryInTransit[factionId] = false;
        }

        FACTION:SaveFactionState(factionId);
        FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "delivery_complete", "Зачисление поставки");
        SendFormattedMessage(playerid, -1, "Поставка завершена, зачислено %d материалов.", amount);
        return 1;
    }

    SendClientMessage(playerid, -1, "Доступные действия: request, complete.");
    return 1;
}

CMD:fcraft(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new itemName[16];
    new craftCount;
    if(sscanf(params, "s[16]d", itemName, craftCount))
    {
        return SendClientMessage(playerid, -1, "Использование: /fcraft [armor/pistol/medkit] [count]");
    }

    if(craftCount <= 0)
    {
        return SendClientMessage(playerid, -1, "Количество должно быть положительным.");
    }

    new materialCost = 0;
    if(!strcmp(itemName, "armor", true))
    {
        materialCost = 30 * craftCount;
    }
    else if(!strcmp(itemName, "pistol", true))
    {
        materialCost = 40 * craftCount;
    }
    else if(!strcmp(itemName, "medkit", true))
    {
        materialCost = 20 * craftCount;
    }
    else
    {
        return SendClientMessage(playerid, -1, "Неизвестный предмет.");
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(GetFactionData(factionId, FACTION_MATERIALS) < materialCost)
    {
        return SendClientMessage(playerid, -1, "На складе недостаточно материалов.");
    }

    SetFactionData(factionId, FACTION_MATERIALS, GetFactionData(factionId, FACTION_MATERIALS) - materialCost);
    FACTION:SaveFactionState(factionId);

    if(!strcmp(itemName, "armor", true))
    {
        new Float:armorValue;
        GetPlayerArmour(playerid, armorValue);
        armorValue += 20.0 * float(craftCount);
        if(armorValue > 100.0)
        {
            armorValue = 100.0;
        }
        SetPlayerArmour(playerid, armorValue);
    }
    else if(!strcmp(itemName, "pistol", true))
    {
        GivePlayerWeapon(playerid, 22, craftCount * 24);
    }
    else
    {
        SetPlayerData(playerid, PLAYER_MEDKITS, GetPlayerData(playerid, PLAYER_MEDKITS) + craftCount);
    }

    FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "craft", itemName);
    SendFormattedMessage(playerid, -1, "Крафт предмета %s x%d завершен.", itemName, craftCount);
    return 1;
}

CMD:medkit(playerid, params[])
{
    if(GetPlayerData(playerid, PLAYER_MEDKITS) <= 0)
    {
        return SendClientMessage(playerid, -1, "У вас нет медкитов.");
    }

    new Float:healthValue;
    GetPlayerHealth(playerid, healthValue);
    if(healthValue >= 100.0)
    {
        return SendClientMessage(playerid, -1, "HP уже максимальный.");
    }

    SetPlayerData(playerid, PLAYER_MEDKITS, GetPlayerData(playerid, PLAYER_MEDKITS) - 1);
    healthValue += 30.0;
    if(healthValue > 100.0)
    {
        healthValue = 100.0;
    }
    SetPlayerHealth(playerid, healthValue);
    SendClientMessage(playerid, -1, "Вы использовали медкит.");
    return 1;
}

CMD:givemats(playerid, params[])
{
    if(!IsPlayerAdmin(playerid))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только администратору сервера.");
    }

    new targetPlayerId;
    new amount;
    if(sscanf(params, "ud", targetPlayerId, amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /givemats [playerid] [amount]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Количество должно быть положительным.");
    }

    SetPlayerData(targetPlayerId, PLAYER_MATERIALS, GetPlayerData(targetPlayerId, PLAYER_MATERIALS) + amount);
    SendFormattedMessage(playerid, -1, "Вы выдали %d материалов игроку %s.", amount, GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendFormattedMessage(targetPlayerId, -1, "Вам выдано %d материалов.", amount);
    return 1;
}

CMD:call(playerid, params[])
{
    new serviceType[12];
    new callMessage[96];
    if(sscanf(params, "s[12]s[96]", serviceType, callMessage))
    {
        return SendClientMessage(playerid, -1, "Использование: /call [police/medic] [сообщение]");
    }

    new tickCount = GetTickCount();
    if(tickCount - g_PlayerLastCallTick[playerid] < 15000)
    {
        return SendClientMessage(playerid, -1, "Подождите перед следующим вызовом.");
    }
    g_PlayerLastCallTick[playerid] = tickCount;

    new targetFactionType = FACTION_TYPE_NONE;
    if(!strcmp(serviceType, "police", true))
    {
        targetFactionType = FACTION_TYPE_GOVERNMENT;
    }
    else if(!strcmp(serviceType, "medic", true))
    {
        targetFactionType = FACTION_TYPE_MEDICAL;
    }
    else
    {
        return SendClientMessage(playerid, -1, "Доступные сервисы: police, medic.");
    }

    new Float:playerX;
    new Float:playerY;
    new Float:playerZ;
    GetPlayerPos(playerid, playerX, playerY, playerZ);

    new messageBuffer[196];
    format(
        messageBuffer, sizeof messageBuffer,
        "[CALL] %s: %s | Координаты: %.1f %.1f %.1f",
        GetPlayerData(playerid, PLAYER_NAME),
        callMessage,
        playerX, playerY, playerZ
    );

    for(new targetPlayerId = 0; targetPlayerId < MAX_PLAYERS; targetPlayerId++)
    {
        if(!IsPlayerConnected(targetPlayerId))
        {
            continue;
        }

        new factionId = GetPlayerData(targetPlayerId, PLAYER_FACTION_ID);
        if(!FACTION:IsValidFaction(factionId))
        {
            continue;
        }

        if(GetFactionData(factionId, FACTION_TYPE) != targetFactionType)
        {
            continue;
        }

        if(!FACTION:HasPermission(targetPlayerId, FACTION_PERMISSION_CALLS))
        {
            continue;
        }

        SendClientMessage(targetPlayerId, 0xFFB74DFF, messageBuffer);
    }

    SendClientMessage(playerid, -1, "Вызов отправлен.");
    return 1;
}

CMD:farrest(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_GOVERNMENT))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только силовым структурам.");
    }

    new targetPlayerId;
    new jailMinutes;
    if(sscanf(params, "ud", targetPlayerId, jailMinutes))
    {
        return SendClientMessage(playerid, -1, "Использование: /farrest [playerid] [minutes]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(jailMinutes < 1 || jailMinutes > 120)
    {
        return SendClientMessage(playerid, -1, "Срок должен быть от 1 до 120 минут.");
    }

    g_PlayerJailTime[targetPlayerId] = jailMinutes * 60;
    g_PlayerWantedLevel[targetPlayerId] = 0;
    SetPlayerWantedLevel(targetPlayerId, 0);

    SetPlayerInterior(targetPlayerId, 6);
    SetPlayerPos(targetPlayerId, FACTION_JAIL_POS[0], FACTION_JAIL_POS[1], FACTION_JAIL_POS[2]);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(targetPlayerId, PLAYER_ID),
        "arrest",
        "Арест игрока"
    );

    SendFormattedMessage(playerid, -1, "Игрок %s арестован на %d минут.", GetPlayerData(targetPlayerId, PLAYER_NAME), jailMinutes);
    SendFormattedMessage(targetPlayerId, -1, "Вы арестованы на %d минут.", jailMinutes);
    return 1;
}

CMD:fbail(playerid, params[])
{
    if(g_PlayerJailTime[playerid] <= 0)
    {
        return SendClientMessage(playerid, -1, "Вы не находитесь под арестом.");
    }

    new bailCost = g_PlayerJailTime[playerid] * 2;
    if(GetPlayerMoney(playerid) < bailCost)
    {
        return SendFormattedMessage(playerid, -1, "Для залога нужно %d.", bailCost);
    }

    GivePlayerMoney(playerid, -bailCost);
    g_PlayerJailTime[playerid] = 0;
    SetPlayerInterior(playerid, 0);
    SetPlayerPos(playerid, FACTION_JAIL_RELEASE_POS[0], FACTION_JAIL_RELEASE_POS[1], FACTION_JAIL_RELEASE_POS[2]);
    SendFormattedMessage(playerid, -1, "Вы оплатили залог %d и освобождены.", bailCost);
    return 1;
}

CMD:ffine(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_GOVERNMENT))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только силовым структурам.");
    }

    new targetPlayerId;
    new amount;
    if(sscanf(params, "ud", targetPlayerId, amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /ffine [playerid] [amount]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Сумма должна быть положительной.");
    }

    if(GetPlayerMoney(targetPlayerId) < amount)
    {
        amount = GetPlayerMoney(targetPlayerId);
    }

    GivePlayerMoney(targetPlayerId, -amount);
    SetFactionData(factionId, FACTION_BALANCE, GetFactionData(factionId, FACTION_BALANCE) + amount);
    FACTION:SaveFactionState(factionId);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(targetPlayerId, PLAYER_ID),
        "fine",
        "Выписан штраф"
    );

    SendFormattedMessage(playerid, -1, "Игроку %s выписан штраф %d.", GetPlayerData(targetPlayerId, PLAYER_NAME), amount);
    SendFormattedMessage(targetPlayerId, -1, "Вам выписан штраф %d.", amount);
    return 1;
}

CMD:fwanted(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_GOVERNMENT))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только силовым структурам.");
    }

    new targetPlayerId;
    new wantedLevel;
    if(sscanf(params, "ud", targetPlayerId, wantedLevel))
    {
        return SendClientMessage(playerid, -1, "Использование: /fwanted [playerid] [0-6]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(wantedLevel < 0 || wantedLevel > 6)
    {
        return SendClientMessage(playerid, -1, "Уровень должен быть от 0 до 6.");
    }

    g_PlayerWantedLevel[targetPlayerId] = wantedLevel;
    SetPlayerWantedLevel(targetPlayerId, wantedLevel);
    SendFormattedMessage(playerid, -1, "Уровень розыска игрока %s: %d.", GetPlayerData(targetPlayerId, PLAYER_NAME), wantedLevel);
    SendFormattedMessage(targetPlayerId, -1, "Ваш уровень розыска изменен: %d.", wantedLevel);
    return 1;
}

CMD:fsearch(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_GOVERNMENT))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только силовым структурам.");
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fsearch [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(!IsPlayerInRangeOfPoint(targetPlayerId, 4.0, FACTION_JAIL_POS[0], FACTION_JAIL_POS[1], FACTION_JAIL_POS[2]))
    {
        new Float:playerX;
        new Float:playerY;
        new Float:playerZ;
        GetPlayerPos(playerid, playerX, playerY, playerZ);
        if(!IsPlayerInRangeOfPoint(targetPlayerId, 4.0, playerX, playerY, playerZ))
        {
            return SendClientMessage(playerid, -1, "Игрок слишком далеко.");
        }
    }

    SendFormattedMessage(playerid, -1, "Проверка %s:", GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendFormattedMessage(playerid, -1, "Деньги: %d | Материалы: %d", GetPlayerMoney(targetPlayerId), GetPlayerData(targetPlayerId, PLAYER_MATERIALS));
    SendFormattedMessage(playerid, -1, "Розыск: %d | Связан: %s", g_PlayerWantedLevel[targetPlayerId], g_PlayerIsTied[targetPlayerId] ? "Да" : "Нет");
    SendFormattedMessage(playerid, -1, "Мед.справка: %s", g_PlayerHasMedicalCertificate[targetPlayerId] ? "Есть" : "Нет");
    return 1;
}

CMD:fdrag(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_GOVERNMENT))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только силовым структурам.");
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fdrag [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(g_PlayerEscortTarget[playerid] == targetPlayerId)
    {
        g_PlayerEscortTarget[playerid] = INVALID_PLAYER_ID;
        g_PlayerEscortBy[targetPlayerId] = INVALID_PLAYER_ID;
        SendClientMessage(playerid, -1, "Конвоирование остановлено.");
        SendClientMessage(targetPlayerId, -1, "Вас перестали конвоировать.");
        return 1;
    }

    g_PlayerEscortTarget[playerid] = targetPlayerId;
    g_PlayerEscortBy[targetPlayerId] = playerid;
    SendClientMessage(playerid, -1, "Конвоирование начато.");
    SendClientMessage(targetPlayerId, -1, "Вас конвоируют.");
    return 1;
}

CMD:fgps(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_GOVERNMENT))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только силовым структурам.");
    }

    new vehicleId;
    if(sscanf(params, "d", vehicleId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fgps [vehicleid]");
    }

    if(!IsValidVehicle(vehicleId))
    {
        return SendClientMessage(playerid, -1, "Транспорт не найден.");
    }

    new Float:vehicleX;
    new Float:vehicleY;
    new Float:vehicleZ;
    GetVehiclePos(vehicleId, vehicleX, vehicleY, vehicleZ);
    SetPlayerCheckpoint(playerid, vehicleX, vehicleY, vehicleZ, 5.0);
    SendFormattedMessage(playerid, -1, "GPS метка на транспорт %d установлена.", vehicleId);
    return 1;
}

CMD:fheal(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_MEDICAL))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только EMS.");
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fheal [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    SetPlayerHealth(targetPlayerId, 100.0);
    FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), GetPlayerData(targetPlayerId, PLAYER_ID), "heal", "Лечение игрока");
    SendFormattedMessage(playerid, -1, "Игрок %s вылечен.", GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendClientMessage(targetPlayerId, -1, "Вам оказана мед. помощь.");
    return 1;
}

CMD:frevive(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_MEDICAL))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только EMS.");
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /frevive [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    new Float:healthValue;
    GetPlayerHealth(targetPlayerId, healthValue);
    if(healthValue > 20.0)
    {
        return SendClientMessage(playerid, -1, "Игрок не нуждается в стабилизации.");
    }

    SetPlayerHealth(targetPlayerId, 50.0);
    SendFormattedMessage(playerid, -1, "Игрок %s стабилизирован.", GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendClientMessage(targetPlayerId, -1, "Вас стабилизировали медики.");
    return 1;
}

CMD:fmedcert(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_MEDICAL))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только EMS.");
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fmedcert [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    g_PlayerHasMedicalCertificate[targetPlayerId] = true;
    SendFormattedMessage(playerid, -1, "Игроку %s выдана мед. справка.", GetPlayerData(targetPlayerId, PLAYER_NAME));
    SendClientMessage(targetPlayerId, -1, "Вам выдана медицинская справка.");
    return 1;
}

CMD:ftie(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_CRIMINAL))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только ОПГ.");
    }

    new targetPlayerId;
    if(sscanf(params, "u", targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Использование: /ftie [playerid]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    g_PlayerIsTied[targetPlayerId] = !g_PlayerIsTied[targetPlayerId];
    TogglePlayerControllable(targetPlayerId, !g_PlayerIsTied[targetPlayerId]);

    SendFormattedMessage(
        playerid,
        -1,
        "Игрок %s %s.",
        GetPlayerData(targetPlayerId, PLAYER_NAME),
        g_PlayerIsTied[targetPlayerId] ? "связан" : "развязан"
    );
    SendClientMessage(targetPlayerId, -1, g_PlayerIsTied[targetPlayerId] ? "Вы связаны." : "Вы освобождены.");
    return 1;
}

CMD:frob(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_CRIMINAL))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только ОПГ.");
    }

    new targetPlayerId;
    new amount;
    if(sscanf(params, "ud", targetPlayerId, amount))
    {
        return SendClientMessage(playerid, -1, "Использование: /frob [playerid] [amount]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    if(!g_PlayerIsTied[targetPlayerId])
    {
        return SendClientMessage(playerid, -1, "Игрок должен быть связан.");
    }

    if(amount <= 0)
    {
        return SendClientMessage(playerid, -1, "Сумма должна быть положительной.");
    }

    if(GetPlayerMoney(targetPlayerId) < amount)
    {
        amount = GetPlayerMoney(targetPlayerId);
    }

    GivePlayerMoney(targetPlayerId, -amount);
    GivePlayerMoney(playerid, amount);

    FACTION:LogAction(
        factionId,
        GetPlayerData(playerid, PLAYER_ID),
        GetPlayerData(targetPlayerId, PLAYER_ID),
        "robbery",
        "Ограбление игрока"
    );
    SendFormattedMessage(playerid, -1, "Вы ограбили %s на %d.", GetPlayerData(targetPlayerId, PLAYER_NAME), amount);
    SendFormattedMessage(targetPlayerId, -1, "Вас ограбили на %d.", amount);
    return 1;
}

CMD:fcarjack(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_CRIMINAL))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только ОПГ.");
    }

    new vehicleId;
    if(sscanf(params, "d", vehicleId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fcarjack [vehicleid]");
    }

    if(!IsValidVehicle(vehicleId))
    {
        return SendClientMessage(playerid, -1, "Транспорт не найден.");
    }

    SetVehicleParamsForPlayer(vehicleId, playerid, 0, 0);
    PutPlayerInVehicle(playerid, vehicleId, 0);
    SendFormattedMessage(playerid, -1, "Угон транспорта %d выполнен.", vehicleId);
    return 1;
}

CMD:fbroadcast(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_MEDIA))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только СМИ.");
    }

    if(!strlen(params))
    {
        return SendClientMessage(playerid, -1, "Использование: /fbroadcast [текст]");
    }

    new messageBuffer[196];
    format(messageBuffer, sizeof messageBuffer, "[LIVE] %s: %s", GetPlayerData(playerid, PLAYER_NAME), params);
    SendClientMessageToAll(0x81C784FF, messageBuffer);

    FACTION:LogAction(factionId, GetPlayerData(playerid, PLAYER_ID), 0, "broadcast", params);
    return 1;
}

CMD:fmark(playerid, params[])
{
    if(!FACTION:RequirePermission(playerid, FACTION_PERMISSION_SPECIAL_ACTIONS))
    {
        return 1;
    }

    new factionId = GetPlayerData(playerid, PLAYER_FACTION_ID);
    if(!FACTION:IsFactionType(factionId, FACTION_TYPE_MEDIA))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только СМИ.");
    }

    new Float:playerX;
    new Float:playerY;
    new Float:playerZ;
    GetPlayerPos(playerid, playerX, playerY, playerZ);

    for(new targetPlayerId = 0; targetPlayerId < MAX_PLAYERS; targetPlayerId++)
    {
        if(!IsPlayerConnected(targetPlayerId))
        {
            continue;
        }

        SetPlayerMapIcon(targetPlayerId, g_NewsMapIconSlot, playerX, playerY, playerZ, 19, 0x81C784FF, MAPICON_LOCAL);
    }

    SendClientMessageToAll(0x81C784FF, "[MEDIA] На карте опубликована новая точка события.");
    return 1;
}

CMD:fcreate(playerid, params[])
{
    if(!IsPlayerAdmin(playerid))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только администратору сервера.");
    }

    new factionId;
    new factionType;
    new factionName[MAX_FACTION_NAME];
    if(sscanf(params, "dds[48]", factionId, factionType, factionName))
    {
        return SendClientMessage(playerid, -1, "Использование: /fcreate [faction_id] [type 1-4] [name]");
    }

    if(factionId <= 0)
    {
        return SendClientMessage(playerid, -1, "faction_id должен быть в диапазоне 1-128.");
    }

    if(FACTION:GetFactionIndexByStaticId(factionId) != INVALID_FACTION_INDEX)
    {
        return SendClientMessage(playerid, -1, "Фракция с таким faction_id уже существует.");
    }

    if(factionType < FACTION_TYPE_GOVERNMENT || factionType > FACTION_TYPE_MEDICAL)
    {
        return SendClientMessage(playerid, -1, "Тип фракции должен быть 1-4.");
    }

    new createFactionQuery[192];
    mysql_format(
        mysql, createFactionQuery, sizeof createFactionQuery,
        "INSERT INTO "DB_FACTIONS" (`faction_id`, `type`, `name`, `balance`, `materials`) VALUES (%d, %d, '%e', 0, 0)",
        factionId, factionType, factionName
    );
    mysql_tquery(mysql, createFactionQuery, FACTION_TEXT(FACTION:OnCreateFactionDone), "ddds", playerid, factionId, factionType, factionName);
    return 1;
}

public: FACTION:OnCreateFactionDone(playerid, factionId, factionType, factionName[])
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    new factionIndex = FACTION:GetFreeFactionIndex();
    if(factionIndex == INVALID_FACTION_INDEX)
    {
        SendClientMessage(playerid, -1, "Нет свободного слота индекса фракции.");
        return 1;
    }

    SetFactionData(factionIndex, FACTION_EXISTS, true);
    SetFactionData(factionIndex, FACTION_SQL_ID, cache_insert_id());
    SetFactionData(factionIndex, FACTION_STATIC_ID, factionId);
    SetFactionData(factionIndex, FACTION_TYPE, factionType);
    format(GetFactionData(factionIndex, FACTION_NAME), MAX_FACTION_NAME, "%s", factionName);
    SetFactionData(factionIndex, FACTION_BALANCE, 0);
    SetFactionData(factionIndex, FACTION_MATERIALS, 0);

    for(new rankNumber = 1; rankNumber <= 5; rankNumber++)
    {
        SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NUMBER, rankNumber);
        format(GetFactionRankData(factionIndex, rankNumber, FACTION_RANK_NAME), MAX_FACTION_RANK_NAME, "Rank %d", rankNumber);
        SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_PERMISSIONS, FACTION:GetDefaultRankPermissions(rankNumber));
        SetFactionRankData(factionIndex, rankNumber, FACTION_RANK_SKIN, 0);

        new rankInsertQuery[224];
        mysql_format(
            mysql, rankInsertQuery, sizeof rankInsertQuery,
            "INSERT INTO "DB_FACTION_RANKS" (`faction_id`, `rank_number`, `name`, `permissions`, `skin`) VALUES (%d, %d, 'Rank %d', %d, 0)",
            factionId, rankNumber, rankNumber, FACTION:GetDefaultRankPermissions(rankNumber)
        );
        mysql_tquery(mysql, rankInsertQuery);
    }

    SendFormattedMessage(playerid, -1, "Фракция %s создана (ID: %d, index: %d).", factionName, factionId, factionIndex);
    return 1;
}

CMD:fsetleader(playerid, params[])
{
    if(!IsPlayerAdmin(playerid))
    {
        return SendClientMessage(playerid, -1, "Команда доступна только администратору сервера.");
    }

    new targetPlayerId;
    new factionId;
    new factionIndex;
    if(sscanf(params, "ud", targetPlayerId, factionId))
    {
        return SendClientMessage(playerid, -1, "Использование: /fsetleader [playerid] [factionId]");
    }

    if(!IsPlayerConnected(targetPlayerId))
    {
        return SendClientMessage(playerid, -1, "Игрок не найден.");
    }

    factionIndex = FACTION:GetFactionIndexByStaticId(factionId);
    if(!FACTION:IsValidFaction(factionIndex))
    {
        return SendClientMessage(playerid, -1, "Фракция не найдена.");
    }

    if(!FACTION:IsValidRank(factionIndex, 5))
    {
        return SendClientMessage(playerid, -1, "Во фракции отсутствует ранг лидера.");
    }

    FACTION:AssignPlayerToFaction(targetPlayerId, factionIndex, 5);
    SendFormattedMessage(
        playerid,
        -1,
        "Игрок %s назначен лидером фракции %s.",
        GetPlayerData(targetPlayerId, PLAYER_NAME),
        GetFactionData(factionIndex, FACTION_NAME)
    );
    SendClientMessage(targetPlayerId, -1, "Вы назначены лидером фракции.");
    return 1;
}

public OnPlayerConnect(playerid)
{
    g_PlayerFactionInvite[playerid] = INVALID_FACTION_INDEX;
    g_PlayerFactionInviteBy[playerid] = INVALID_PLAYER_ID;
    g_PlayerEscortTarget[playerid] = INVALID_PLAYER_ID;
    g_PlayerEscortBy[playerid] = INVALID_PLAYER_ID;
    g_PlayerIsTied[playerid] = false;
    g_PlayerJailTime[playerid] = 0;
    g_PlayerWantedLevel[playerid] = 0;
    g_PlayerHasMedicalCertificate[playerid] = false;
    g_PlayerLastCallTick[playerid] = 0;

    #if defined Faction_OnPlayerConnect
        return Faction_OnPlayerConnect(playerid);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerConnect
    #undef OnPlayerConnect
#else
    #define _ALS_OnPlayerConnect
#endif
#define OnPlayerConnect Faction_OnPlayerConnect
#if defined Faction_OnPlayerConnect
    forward Faction_OnPlayerConnect(playerid);
#endif

public OnPlayerDisconnect(playerid, reason)
{
    if(g_PlayerEscortTarget[playerid] != INVALID_PLAYER_ID)
    {
        g_PlayerEscortBy[g_PlayerEscortTarget[playerid]] = INVALID_PLAYER_ID;
        g_PlayerEscortTarget[playerid] = INVALID_PLAYER_ID;
    }

    if(g_PlayerEscortBy[playerid] != INVALID_PLAYER_ID)
    {
        g_PlayerEscortTarget[g_PlayerEscortBy[playerid]] = INVALID_PLAYER_ID;
        g_PlayerEscortBy[playerid] = INVALID_PLAYER_ID;
    }

    if(g_PlayerIsTied[playerid])
    {
        g_PlayerIsTied[playerid] = false;
        TogglePlayerControllable(playerid, true);
    }

    g_PlayerFactionInvite[playerid] = INVALID_FACTION_INDEX;
    g_PlayerFactionInviteBy[playerid] = INVALID_PLAYER_ID;

    #if defined Faction_OnPlayerDisconnect
        return Faction_OnPlayerDisconnect(playerid, reason);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerDisconnect
    #undef OnPlayerDisconnect
#else
    #define _ALS_OnPlayerDisconnect
#endif
#define OnPlayerDisconnect Faction_OnPlayerDisconnect
#if defined Faction_OnPlayerDisconnect
    forward Faction_OnPlayerDisconnect(playerid, reason);
#endif

public OnPlayerSpawn(playerid)
{
    FACTION:ApplyFactionSkin(playerid);
    if(g_PlayerJailTime[playerid] > 0)
    {
        SetPlayerInterior(playerid, 6);
        SetPlayerPos(playerid, FACTION_JAIL_POS[0], FACTION_JAIL_POS[1], FACTION_JAIL_POS[2]);
    }

    if(g_PlayerIsTied[playerid])
    {
        TogglePlayerControllable(playerid, false);
    }

    #if defined Faction_OnPlayerSpawn
        return Faction_OnPlayerSpawn(playerid);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerSpawn
    #undef OnPlayerSpawn
#else
    #define _ALS_OnPlayerSpawn
#endif
#define OnPlayerSpawn Faction_OnPlayerSpawn
#if defined Faction_OnPlayerSpawn
    forward Faction_OnPlayerSpawn(playerid);
#endif

public OnGameModeInit()
{
    FACTION:Init();

    #if defined Faction_OnGameModeInit
        return Faction_OnGameModeInit();
    #else
        return 1;
    #endif
}
#if defined _ALS_OnGameModeInit
    #undef OnGameModeInit
#else
    #define _ALS_OnGameModeInit
#endif
#define OnGameModeInit Faction_OnGameModeInit
#if defined Faction_OnGameModeInit
    forward Faction_OnGameModeInit();
#endif
