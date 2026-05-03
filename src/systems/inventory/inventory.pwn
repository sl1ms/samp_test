stock InventoryTypeFromDb(const inventoryTypeName[])
{
    for(new inventoryTypeIndex; inventoryTypeIndex < MAX_INVENTORY_TYPES; inventoryTypeIndex++)
    {
        if(!strcmp(g_InventoryTypeDbName[inventoryTypeIndex], inventoryTypeName))
        {
            return inventoryTypeIndex;
        }
    }
    return -1;
}

stock bool:InventoryTypeValid(inventoryType)
{
    return (0 <= inventoryType && inventoryType < MAX_INVENTORY_TYPES);
}

stock InventoryTemplateIndex(itemTemplateId)
{
    for(new templateIndex; templateIndex < g_ItemTemplateCount; templateIndex++)
    {
        if(g_ItemTemplateId[templateIndex] == itemTemplateId)
        {
            return templateIndex;
        }
    }
    return -1;
}

stock InventoryItemIndexById(playerid, itemInstanceId)
{
    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            continue;
        }

        if(g_PlayerItemId[playerid][itemIndex] == itemInstanceId)
        {
            return itemIndex;
        }
    }
    return -1;
}

stock InventoryItemIndexBySlot(playerid, inventoryType, slotIndex)
{
    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            continue;
        }

        if(g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
        {
            continue;
        }

        if(g_PlayerItemSlot[playerid][itemIndex] == slotIndex)
        {
            return itemIndex;
        }
    }
    return -1;
}

stock InventoryNextTempId(playerid)
{
    if(g_PlayerTempItemId[playerid] >= 0)
    {
        g_PlayerTempItemId[playerid] = -1;
    }

    return g_PlayerTempItemId[playerid]--;
}

stock InventoryFreeSlot(playerid, inventoryType)
{
    for(new slotIndex; slotIndex < g_PlayerInvSlotLimit[playerid][inventoryType]; slotIndex++)
    {
        if(InventoryItemIndexBySlot(playerid, inventoryType, slotIndex) == -1)
        {
            return slotIndex;
        }
    }
    return -1;
}

stock Float:InventoryItemWeight(itemTemplateId, quantity)
{
    new templateIndex = InventoryTemplateIndex(itemTemplateId);
    if(templateIndex == -1)
    {
        return 0.0;
    }

    return floatmul(g_ItemTemplateWeight[templateIndex], float(quantity));
}

stock InventoryMarkInvDirty(playerid, inventoryType)
{
    g_PlayerInvDirty[playerid][inventoryType] = true;
    return 1;
}

stock InventoryMarkItemDirty(playerid, itemIndex)
{
    g_PlayerItemDirty[playerid][itemIndex] = true;
    return 1;
}

stock InventoryPersistDelete(itemInstanceId)
{
    if(itemInstanceId <= 0)
    {
        return 1;
    }

    new deleteQuery[256];
    mysql_format(
        mysql,
        deleteQuery,
        sizeof deleteQuery,
        "UPDATE "DB_INVENTORY_ITEMS" SET `deleted_at`=NOW(),`updated_at`=NOW() WHERE `id`=%d AND `deleted_at` IS NULL LIMIT 1",
        itemInstanceId
    );
    mysql_tquery(mysql, deleteQuery);
    return 1;
}

stock InventoryCompactDeleted(playerid)
{
    new writeIndex;

    for(new readIndex; readIndex < g_PlayerItemCount[playerid]; readIndex++)
    {
        if(g_PlayerItemDeleted[playerid][readIndex])
        {
            continue;
        }

        if(writeIndex != readIndex)
        {
            g_PlayerItemId[playerid][writeIndex] = g_PlayerItemId[playerid][readIndex];
            g_PlayerItemInvType[playerid][writeIndex] = g_PlayerItemInvType[playerid][readIndex];
            g_PlayerItemSlot[playerid][writeIndex] = g_PlayerItemSlot[playerid][readIndex];
            g_PlayerItemTplId[playerid][writeIndex] = g_PlayerItemTplId[playerid][readIndex];
            g_PlayerItemQty[playerid][writeIndex] = g_PlayerItemQty[playerid][readIndex];
            g_PlayerItemFlags[playerid][writeIndex] = g_PlayerItemFlags[playerid][readIndex];
            g_PlayerItemExpires[playerid][writeIndex] = g_PlayerItemExpires[playerid][readIndex];
            g_PlayerItemVersion[playerid][writeIndex] = g_PlayerItemVersion[playerid][readIndex];
            format(g_PlayerItemHash[playerid][writeIndex], INVENTORY_MAX_HASH_LENGTH + 1, "%s", g_PlayerItemHash[playerid][readIndex]);
            g_PlayerItemDirty[playerid][writeIndex] = g_PlayerItemDirty[playerid][readIndex];
            g_PlayerItemDeleted[playerid][writeIndex] = false;
        }

        writeIndex++;
    }

    for(new cleanIndex = writeIndex; cleanIndex < g_PlayerItemCount[playerid]; cleanIndex++)
    {
        g_PlayerItemId[playerid][cleanIndex] = 0;
        g_PlayerItemInvType[playerid][cleanIndex] = INVENTORY_TYPE_PLAYER_MAIN;
        g_PlayerItemSlot[playerid][cleanIndex] = 0;
        g_PlayerItemTplId[playerid][cleanIndex] = 0;
        g_PlayerItemQty[playerid][cleanIndex] = 0;
        g_PlayerItemFlags[playerid][cleanIndex] = 0;
        g_PlayerItemExpires[playerid][cleanIndex] = 0;
        g_PlayerItemVersion[playerid][cleanIndex] = 0;
        g_PlayerItemHash[playerid][cleanIndex][0] = '\0';
        g_PlayerItemDirty[playerid][cleanIndex] = false;
        g_PlayerItemDeleted[playerid][cleanIndex] = false;
    }

    g_PlayerItemCount[playerid] = writeIndex;
    return 1;
}

stock InventoryRecalc(playerid, inventoryType)
{
    new usedSlots;
    new Float:weightNow;

    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            continue;
        }

        if(g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
        {
            continue;
        }

        usedSlots++;
        weightNow += InventoryItemWeight(g_PlayerItemTplId[playerid][itemIndex], g_PlayerItemQty[playerid][itemIndex]);
    }

    g_PlayerInvSlotsUsed[playerid][inventoryType] = usedSlots;
    g_PlayerInvWeightNow[playerid][inventoryType] = weightNow;
    InventoryMarkInvDirty(playerid, inventoryType);
    return 1;
}

stock bool:InventoryCanAddWeight(playerid, inventoryType, itemTemplateId, quantity)
{
    new Float:nextWeight = g_PlayerInvWeightNow[playerid][inventoryType] + InventoryItemWeight(itemTemplateId, quantity);
    return (nextWeight <= g_PlayerInvWeightMax[playerid][inventoryType]);
}

stock InventoryValidateQuickSlots(playerid)
{
    for(new quickSlotIndex; quickSlotIndex < MAX_QUICK_SLOTS; quickSlotIndex++)
    {
        if(g_PlayerQuickSlotItemId[playerid][quickSlotIndex] == 0)
        {
            continue;
        }

        if(InventoryItemIndexById(playerid, g_PlayerQuickSlotItemId[playerid][quickSlotIndex]) == -1)
        {
            g_PlayerQuickSlotItemId[playerid][quickSlotIndex] = 0;
        }
    }
    return 1;
}

stock InventoryBuildStateJson(playerid, itemIndex, itemJson[], itemJsonLength)
{
    new JsonNode:itemNode = JSON_Object();

    JSON_SetInt(itemNode, "itemInstanceId", g_PlayerItemId[playerid][itemIndex]);
    JSON_SetInt(itemNode, "inventoryType", g_PlayerItemInvType[playerid][itemIndex]);
    JSON_SetInt(itemNode, "slotIndex", g_PlayerItemSlot[playerid][itemIndex]);
    JSON_SetInt(itemNode, "templateId", g_PlayerItemTplId[playerid][itemIndex]);
    JSON_SetInt(itemNode, "quantity", g_PlayerItemQty[playerid][itemIndex]);
    JSON_SetInt(itemNode, "flags", g_PlayerItemFlags[playerid][itemIndex]);
    JSON_SetInt(itemNode, "expiresAt", g_PlayerItemExpires[playerid][itemIndex]);
    JSON_SetInt(itemNode, "version", g_PlayerItemVersion[playerid][itemIndex]);
    JSON_SetString(itemNode, "stateHash", g_PlayerItemHash[playerid][itemIndex]);

    JSON_Stringify(itemNode, itemJson, itemJsonLength);
    JSON_Cleanup(itemNode);
    return 1;
}

stock InventoryLogAction(playerid, actionType, sourceInventoryType, targetInventoryType, itemInstanceId, itemTemplateId, quantity, const beforeState[], const afterState[])
{
    new sourceInventoryDbId;
    new targetInventoryDbId;

    if(InventoryTypeValid(sourceInventoryType))
    {
        sourceInventoryDbId = g_PlayerInvDbId[playerid][sourceInventoryType];
    }

    if(InventoryTypeValid(targetInventoryType))
    {
        targetInventoryDbId = g_PlayerInvDbId[playerid][targetInventoryType];
    }

    new query[1024];
    mysql_format(
        mysql,
        query,
        sizeof query,
        "INSERT INTO "DB_INVENTORY_LOGS" (`player_id`,`action_type`,`source_inventory_id`,`target_inventory_id`,`item_instance_id`,`item_template_id`,`quantity`,`before_state`,`after_state`,`created_at`) VALUES (%d,'%e',%d,%d,%d,%d,%d,'%e','%e',NOW())",
        GetPlayerData(playerid, PLAYER_ID),
        g_InventoryActionDbName[actionType],
        sourceInventoryDbId,
        targetInventoryDbId,
        itemInstanceId,
        itemTemplateId,
        quantity,
        beforeState,
        afterState
    );
    mysql_tquery(mysql, query);
    return 1;
}

stock InventorySendDelta(playerid, inventoryType, const reason[])
{
    new JsonNode:rootNode = JSON_Object();
    new JsonNode:itemArrayNode = JSON_Array();

    JSON_SetInt(rootNode, "inventoryType", inventoryType);
    JSON_SetString(rootNode, "inventoryTypeName", g_InventoryTypeDbName[inventoryType]);
    JSON_SetString(rootNode, "inventoryLabel", g_InventoryTypeLabel[inventoryType]);
    JSON_SetInt(rootNode, "slotLimit", g_PlayerInvSlotLimit[playerid][inventoryType]);
    JSON_SetInt(rootNode, "usedSlots", g_PlayerInvSlotsUsed[playerid][inventoryType]);
    JSON_SetFloat(rootNode, "weightNow", g_PlayerInvWeightNow[playerid][inventoryType]);
    JSON_SetFloat(rootNode, "weightMax", g_PlayerInvWeightMax[playerid][inventoryType]);
    JSON_SetInt(rootNode, "revision", g_PlayerInvRevision[playerid][inventoryType]);

    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            continue;
        }

        if(g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
        {
            continue;
        }

        new JsonNode:itemNode = JSON_Object();
        JSON_SetInt(itemNode, "itemInstanceId", g_PlayerItemId[playerid][itemIndex]);
        JSON_SetInt(itemNode, "slotIndex", g_PlayerItemSlot[playerid][itemIndex]);
        JSON_SetInt(itemNode, "templateId", g_PlayerItemTplId[playerid][itemIndex]);
        JSON_SetInt(itemNode, "quantity", g_PlayerItemQty[playerid][itemIndex]);
        JSON_SetInt(itemNode, "flags", g_PlayerItemFlags[playerid][itemIndex]);
        JSON_SetInt(itemNode, "expiresAt", g_PlayerItemExpires[playerid][itemIndex]);
        JSON_SetString(itemNode, "stateHash", g_PlayerItemHash[playerid][itemIndex]);
        JSON_ArrayAppendEx(itemArrayNode, itemNode);
    }

    JSON_SetArray(rootNode, "items", itemArrayNode);

    new payload[4096];
    JSON_Stringify(rootNode, payload, sizeof payload);
    printf("[Inventory] delta player=%d reason=%s payload=%s", playerid, reason, payload);

    JSON_Cleanup(rootNode);
    return 1;
}

stock InventoryResetPlayer(playerid)
{
    g_PlayerInventoryLoaded[playerid] = false;
    g_PlayerInventoryBusy[playerid] = false;
    g_PlayerInventoryLastUseTick[playerid] = 0;
    g_PlayerTempItemId[playerid] = -1;
    g_PlayerItemCount[playerid] = 0;
    g_PlayerInvSearchCount[playerid] = 0;

    for(new inventoryType; inventoryType < MAX_INVENTORY_TYPES; inventoryType++)
    {
        g_PlayerInvDbId[playerid][inventoryType] = 0;
        g_PlayerInvSlotLimit[playerid][inventoryType] = 0;
        g_PlayerInvSlotsUsed[playerid][inventoryType] = 0;
        g_PlayerInvWeightNow[playerid][inventoryType] = 0.0;
        g_PlayerInvWeightMax[playerid][inventoryType] = 0.0;
        g_PlayerInvRevision[playerid][inventoryType] = 0;
        g_PlayerInvDirty[playerid][inventoryType] = false;
    }

    for(new itemIndex; itemIndex < MAX_PLAYER_ITEMS_CACHE; itemIndex++)
    {
        g_PlayerItemId[playerid][itemIndex] = 0;
        g_PlayerItemInvType[playerid][itemIndex] = INVENTORY_TYPE_PLAYER_MAIN;
        g_PlayerItemSlot[playerid][itemIndex] = 0;
        g_PlayerItemTplId[playerid][itemIndex] = 0;
        g_PlayerItemQty[playerid][itemIndex] = 0;
        g_PlayerItemFlags[playerid][itemIndex] = 0;
        g_PlayerItemExpires[playerid][itemIndex] = 0;
        g_PlayerItemVersion[playerid][itemIndex] = 0;
        g_PlayerItemHash[playerid][itemIndex][0] = '\0';
        g_PlayerItemDirty[playerid][itemIndex] = false;
        g_PlayerItemDeleted[playerid][itemIndex] = false;
    }

    for(new quickSlotIndex; quickSlotIndex < MAX_QUICK_SLOTS; quickSlotIndex++)
    {
        g_PlayerQuickSlotItemId[playerid][quickSlotIndex] = 0;
    }

    return 1;
}

stock InventoryLoadTemplates()
{
    new query[256];
    mysql_format(
        mysql,
        query,
        sizeof query,
        "SELECT `id`,`code`,`name`,`category`,`rarity`,`is_stackable`,`max_stack`,`base_weight`,`can_drop`,`can_transfer`,`can_use` FROM "DB_ITEM_TEMPLATES" ORDER BY `id` ASC LIMIT %d",
        MAX_ITEM_TEMPLATES_CACHE
    );
    mysql_tquery(mysql, query, "DB_LoadInventoryTemplates");
    return 1;
}

public DB_LoadInventoryTemplates()
{
    g_ItemTemplateCount = 0;
    g_InventoryTemplatesLoaded = false;

    new rowCount = cache_num_rows();
    for(new rowIndex; rowIndex < rowCount; rowIndex++)
    {
        if(g_ItemTemplateCount >= MAX_ITEM_TEMPLATES_CACHE)
        {
            break;
        }

        cache_get_value_name_int(rowIndex, "id", g_ItemTemplateId[g_ItemTemplateCount]);
        cache_get_value_name(rowIndex, "code", g_ItemTemplateCode[g_ItemTemplateCount], INVENTORY_MAX_NAME_LENGTH);
        cache_get_value_name(rowIndex, "name", g_ItemTemplateName[g_ItemTemplateCount], INVENTORY_MAX_NAME_LENGTH);
        cache_get_value_name_int(rowIndex, "category", g_ItemTemplateCategory[g_ItemTemplateCount]);
        cache_get_value_name_int(rowIndex, "rarity", g_ItemTemplateRarity[g_ItemTemplateCount]);
        cache_get_value_name_int(rowIndex, "is_stackable", g_ItemTemplateStackable[g_ItemTemplateCount]);
        cache_get_value_name_int(rowIndex, "max_stack", g_ItemTemplateMaxStack[g_ItemTemplateCount]);
        cache_get_value_name_float(rowIndex, "base_weight", g_ItemTemplateWeight[g_ItemTemplateCount]);
        cache_get_value_name_int(rowIndex, "can_drop", g_ItemTemplateCanDrop[g_ItemTemplateCount]);
        cache_get_value_name_int(rowIndex, "can_transfer", g_ItemTemplateCanTransfer[g_ItemTemplateCount]);
        cache_get_value_name_int(rowIndex, "can_use", g_ItemTemplateCanUse[g_ItemTemplateCount]);
        g_ItemTemplateCount++;
    }

    g_InventoryTemplatesLoaded = true;
    printf("[Inventory] templates loaded: %d", g_ItemTemplateCount);
    return 1;
}

stock InventoryEnsureMainInventory(playerid)
{
    if(!g_InventoryTemplatesLoaded)
    {
        SendClientMessage(playerid, -1, "Инвентарь недоступен: шаблоны еще не загружены.");
        return 0;
    }

    new query[512];
    mysql_format(
        mysql,
        query,
        sizeof query,
        "INSERT INTO "DB_INVENTORIES" (`owner_id`,`owner_type`,`inventory_type`,`slot_limit`,`used_slots`,`current_weight`,`max_weight`,`revision`,`created_at`,`updated_at`) VALUES (%d,'PLAYER','PLAYER_MAIN',64,0,0.000,120.000,1,NOW(),NOW()) ON DUPLICATE KEY UPDATE `owner_id`=`owner_id`",
        GetPlayerData(playerid, PLAYER_ID)
    );
    mysql_tquery(mysql, query, "DB_InventoryMainEnsured", "d", playerid);
    return 1;
}

public DB_InventoryMainEnsured(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    InventoryResetPlayer(playerid);

    new query[512];
    mysql_format(
        mysql,
        query,
        sizeof query,
        "SELECT `id`,`inventory_type`,`slot_limit`,`used_slots`,`current_weight`,`max_weight`,`revision` FROM "DB_INVENTORIES" WHERE `owner_type`='PLAYER' AND `owner_id`=%d",
        GetPlayerData(playerid, PLAYER_ID)
    );
    mysql_tquery(mysql, query, "DB_InventoryLoadInventories", "d", playerid);
    return 1;
}

public DB_InventoryLoadInventories(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    new rowCount = cache_num_rows();
    for(new rowIndex; rowIndex < rowCount; rowIndex++)
    {
        new inventoryTypeName[24];
        cache_get_value_name(rowIndex, "inventory_type", inventoryTypeName, sizeof inventoryTypeName);

        new inventoryType = InventoryTypeFromDb(inventoryTypeName);
        if(!InventoryTypeValid(inventoryType))
        {
            continue;
        }

        cache_get_value_name_int(rowIndex, "id", g_PlayerInvDbId[playerid][inventoryType]);
        cache_get_value_name_int(rowIndex, "slot_limit", g_PlayerInvSlotLimit[playerid][inventoryType]);
        cache_get_value_name_int(rowIndex, "used_slots", g_PlayerInvSlotsUsed[playerid][inventoryType]);
        cache_get_value_name_float(rowIndex, "current_weight", g_PlayerInvWeightNow[playerid][inventoryType]);
        cache_get_value_name_float(rowIndex, "max_weight", g_PlayerInvWeightMax[playerid][inventoryType]);
        cache_get_value_name_int(rowIndex, "revision", g_PlayerInvRevision[playerid][inventoryType]);
    }

    new query[768];
    mysql_format(
        mysql,
        query,
        sizeof query,
        "SELECT ii.`id`,ii.`inventory_id`,ii.`slot_index`,ii.`item_template_id`,ii.`quantity`,ii.`flags_state`,ii.`version`,COALESCE(UNIX_TIMESTAMP(ii.`expires_at`),0) AS `expires_at_ts`,COALESCE(ii.`state_hash`,'') AS `state_hash` FROM "DB_INVENTORY_ITEMS" ii INNER JOIN "DB_INVENTORIES" inv ON inv.`id`=ii.`inventory_id` WHERE inv.`owner_type`='PLAYER' AND inv.`owner_id`=%d AND ii.`deleted_at` IS NULL ORDER BY ii.`slot_index` ASC",
        GetPlayerData(playerid, PLAYER_ID)
    );
    mysql_tquery(mysql, query, "DB_InventoryLoadItems", "d", playerid);
    return 1;
}

stock InventoryTypeByDbId(playerid, inventoryDbId)
{
    for(new inventoryType; inventoryType < MAX_INVENTORY_TYPES; inventoryType++)
    {
        if(g_PlayerInvDbId[playerid][inventoryType] == inventoryDbId)
        {
            return inventoryType;
        }
    }
    return -1;
}

public DB_InventoryLoadItems(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    new rowCount = cache_num_rows();
    for(new rowIndex; rowIndex < rowCount; rowIndex++)
    {
        if(g_PlayerItemCount[playerid] >= MAX_PLAYER_ITEMS_CACHE)
        {
            break;
        }

        new inventoryDbId;
        cache_get_value_name_int(rowIndex, "inventory_id", inventoryDbId);

        new inventoryType = InventoryTypeByDbId(playerid, inventoryDbId);
        if(!InventoryTypeValid(inventoryType))
        {
            continue;
        }

        new itemIndex = g_PlayerItemCount[playerid]++;
        cache_get_value_name_int(rowIndex, "id", g_PlayerItemId[playerid][itemIndex]);
        g_PlayerItemInvType[playerid][itemIndex] = inventoryType;
        cache_get_value_name_int(rowIndex, "slot_index", g_PlayerItemSlot[playerid][itemIndex]);
        cache_get_value_name_int(rowIndex, "item_template_id", g_PlayerItemTplId[playerid][itemIndex]);
        cache_get_value_name_int(rowIndex, "quantity", g_PlayerItemQty[playerid][itemIndex]);
        cache_get_value_name_int(rowIndex, "flags_state", g_PlayerItemFlags[playerid][itemIndex]);
        cache_get_value_name_int(rowIndex, "version", g_PlayerItemVersion[playerid][itemIndex]);
        cache_get_value_name_int(rowIndex, "expires_at_ts", g_PlayerItemExpires[playerid][itemIndex]);
        cache_get_value_name(rowIndex, "state_hash", g_PlayerItemHash[playerid][itemIndex], INVENTORY_MAX_HASH_LENGTH + 1);
        g_PlayerItemDeleted[playerid][itemIndex] = false;
        g_PlayerItemDirty[playerid][itemIndex] = false;
    }

    new query[256];
    mysql_format(
        mysql,
        query,
        sizeof query,
        "SELECT `quick_slot_index`,`item_instance_id` FROM "DB_INVENTORY_QUICK_SLOTS" WHERE `player_id`=%d",
        GetPlayerData(playerid, PLAYER_ID)
    );
    mysql_tquery(mysql, query, "DB_InventoryLoadQuickSlots", "d", playerid);
    return 1;
}

public DB_InventoryLoadQuickSlots(playerid)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    new rowCount = cache_num_rows();
    for(new rowIndex; rowIndex < rowCount; rowIndex++)
    {
        new quickSlotIndex;
        cache_get_value_name_int(rowIndex, "quick_slot_index", quickSlotIndex);
        if(quickSlotIndex < 0 || quickSlotIndex >= MAX_QUICK_SLOTS)
        {
            continue;
        }

        cache_get_value_name_int(rowIndex, "item_instance_id", g_PlayerQuickSlotItemId[playerid][quickSlotIndex]);
    }

    InventoryValidateQuickSlots(playerid);

    for(new inventoryType; inventoryType < MAX_INVENTORY_TYPES; inventoryType++)
    {
        if(g_PlayerInvDbId[playerid][inventoryType] == 0)
        {
            continue;
        }

        InventoryRecalc(playerid, inventoryType);
        g_PlayerInvDirty[playerid][inventoryType] = false;
    }

    g_PlayerInventoryLoaded[playerid] = true;
    SendClientMessage(playerid, -1, "Инвентарь синхронизирован.");
    InventorySendDelta(playerid, INVENTORY_TYPE_PLAYER_MAIN, "initial");
    return 1;
}

stock InventoryOpen(playerid, inventoryType)
{
    if(!g_PlayerInventoryLoaded[playerid])
    {
        return INVENTORY_ERROR_NOT_LOADED;
    }

    if(!InventoryTypeValid(inventoryType))
    {
        return INVENTORY_ERROR_SLOT_INVALID;
    }

    if(g_PlayerInvDbId[playerid][inventoryType] == 0)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    new unixNow = gettime();
    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            continue;
        }

        if(g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
        {
            continue;
        }

        if(g_PlayerItemExpires[playerid][itemIndex] == 0 || g_PlayerItemExpires[playerid][itemIndex] > unixNow)
        {
            continue;
        }

        new beforeState[256];
        InventoryBuildStateJson(playerid, itemIndex, beforeState, sizeof beforeState);
        InventoryPersistDelete(g_PlayerItemId[playerid][itemIndex]);
        g_PlayerItemDeleted[playerid][itemIndex] = true;
        InventoryMarkItemDirty(playerid, itemIndex);
        InventoryLogAction(
            playerid,
            INVENTORY_ACTION_REMOVE,
            inventoryType,
            -1,
            g_PlayerItemId[playerid][itemIndex],
            g_PlayerItemTplId[playerid][itemIndex],
            g_PlayerItemQty[playerid][itemIndex],
            beforeState,
            "{\"expired\":true}"
        );
    }

    InventoryCompactDeleted(playerid);
    InventoryRecalc(playerid, inventoryType);
    InventorySendDelta(playerid, inventoryType, "open");
    return INVENTORY_ERROR_OK;
}

stock InventoryFindByName(playerid, const itemNamePart[])
{
    g_PlayerInvSearchCount[playerid] = 0;

    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            continue;
        }

        new templateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][itemIndex]);
        if(templateIndex == -1)
        {
            continue;
        }

        if(strfind(g_ItemTemplateName[templateIndex], itemNamePart, true) == -1)
        {
            continue;
        }

        if(g_PlayerInvSearchCount[playerid] >= MAX_INVENTORY_SEARCH_RESULTS)
        {
            break;
        }

        g_PlayerInvSearchIndex[playerid][g_PlayerInvSearchCount[playerid]++] = itemIndex;
    }
    return 1;
}

stock InventoryFilterType(playerid, inventoryType, itemCategory)
{
    new resultCount;

    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex] || g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
        {
            continue;
        }

        new templateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][itemIndex]);
        if(templateIndex == -1)
        {
            continue;
        }

        if(g_ItemTemplateCategory[templateIndex] == itemCategory)
        {
            resultCount++;
        }
    }

    SendFormattedMessage(playerid, -1, "Фильтр категории %d: найдено %d предметов.", itemCategory, resultCount);
    return 1;
}

stock InventorySort(playerid, inventoryType, sortMode)
{
    new itemIndexes[MAX_PLAYER_ITEMS_CACHE];
    new itemCount;

    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(g_PlayerItemDeleted[playerid][itemIndex] || g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
        {
            continue;
        }

        itemIndexes[itemCount++] = itemIndex;
    }

    for(new outerIndex; outerIndex < itemCount; outerIndex++)
    {
        for(new innerIndex; innerIndex < itemCount - 1; innerIndex++)
        {
            new leftIndex = itemIndexes[innerIndex];
            new rightIndex = itemIndexes[innerIndex + 1];
            new shouldSwap;

            if(sortMode == 0)
            {
                new leftTemplateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][leftIndex]);
                new rightTemplateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][rightIndex]);
                if(leftTemplateIndex != -1 && rightTemplateIndex != -1)
                {
                    shouldSwap = strcmp(g_ItemTemplateName[leftTemplateIndex], g_ItemTemplateName[rightTemplateIndex], true) > 0;
                }
            }
            else if(sortMode == 1)
            {
                new leftTemplateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][leftIndex]);
                new rightTemplateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][rightIndex]);
                if(leftTemplateIndex != -1 && rightTemplateIndex != -1)
                {
                    shouldSwap = g_ItemTemplateRarity[leftTemplateIndex] < g_ItemTemplateRarity[rightTemplateIndex];
                }
            }
            else
            {
                shouldSwap = g_PlayerItemQty[playerid][leftIndex] < g_PlayerItemQty[playerid][rightIndex];
            }

            if(shouldSwap)
            {
                new tempIndex = itemIndexes[innerIndex];
                itemIndexes[innerIndex] = itemIndexes[innerIndex + 1];
                itemIndexes[innerIndex + 1] = tempIndex;
            }
        }
    }

    for(new sortedIndex; sortedIndex < itemCount; sortedIndex++)
    {
        new itemIndex = itemIndexes[sortedIndex];
        g_PlayerItemSlot[playerid][itemIndex] = sortedIndex;
        g_PlayerItemVersion[playerid][itemIndex]++;
        InventoryMarkItemDirty(playerid, itemIndex);
    }

    InventoryRecalc(playerid, inventoryType);
    InventorySendDelta(playerid, inventoryType, "sort");
    return 1;
}

stock InventoryUseItem(playerid, itemInstanceId)
{
    if(!g_PlayerInventoryLoaded[playerid])
    {
        return INVENTORY_ERROR_NOT_LOADED;
    }

    if(g_PlayerInventoryBusy[playerid])
    {
        return INVENTORY_ERROR_BUSY;
    }

    new nowTick = GetTickCount();
    if((nowTick - g_PlayerInventoryLastUseTick[playerid]) < INVENTORY_USE_COOLDOWN_MS)
    {
        return INVENTORY_ERROR_BUSY;
    }

    new itemIndex = InventoryItemIndexById(playerid, itemInstanceId);
    if(itemIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    new templateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][itemIndex]);
    if(templateIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    if(!g_ItemTemplateCanUse[templateIndex])
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    g_PlayerInventoryBusy[playerid] = true;

    new beforeState[256];
    InventoryBuildStateJson(playerid, itemIndex, beforeState, sizeof beforeState);

    if(g_PlayerItemQty[playerid][itemIndex] > 1)
    {
        g_PlayerItemQty[playerid][itemIndex]--;
        g_PlayerItemVersion[playerid][itemIndex]++;
    }
    else
    {
        InventoryPersistDelete(g_PlayerItemId[playerid][itemIndex]);
        g_PlayerItemDeleted[playerid][itemIndex] = true;
    }
    InventoryMarkItemDirty(playerid, itemIndex);

    new afterState[256];
    if(g_PlayerItemDeleted[playerid][itemIndex])
    {
        format(afterState, sizeof afterState, "{\"removed\":true}");
    }
    else
    {
        InventoryBuildStateJson(playerid, itemIndex, afterState, sizeof afterState);
    }

    new inventoryType = g_PlayerItemInvType[playerid][itemIndex];
    InventoryLogAction(
        playerid,
        INVENTORY_ACTION_USE,
        inventoryType,
        -1,
        itemInstanceId,
        g_PlayerItemTplId[playerid][itemIndex],
        1,
        beforeState,
        afterState
    );

    InventoryCompactDeleted(playerid);
    InventoryRecalc(playerid, inventoryType);
    InventorySendDelta(playerid, inventoryType, "use");

    g_PlayerInventoryLastUseTick[playerid] = nowTick;
    g_PlayerInventoryBusy[playerid] = false;
    return INVENTORY_ERROR_OK;
}

stock InventoryAddItemCache(playerid, inventoryType, slotIndex, itemTemplateId, quantity, const stateHash[])
{
    if(g_PlayerItemCount[playerid] >= MAX_PLAYER_ITEMS_CACHE)
    {
        return -1;
    }

    new itemIndex = g_PlayerItemCount[playerid]++;
    g_PlayerItemId[playerid][itemIndex] = InventoryNextTempId(playerid);
    g_PlayerItemInvType[playerid][itemIndex] = inventoryType;
    g_PlayerItemSlot[playerid][itemIndex] = slotIndex;
    g_PlayerItemTplId[playerid][itemIndex] = itemTemplateId;
    g_PlayerItemQty[playerid][itemIndex] = quantity;
    g_PlayerItemFlags[playerid][itemIndex] = 0;
    g_PlayerItemExpires[playerid][itemIndex] = 0;
    g_PlayerItemVersion[playerid][itemIndex] = 1;
    format(g_PlayerItemHash[playerid][itemIndex], INVENTORY_MAX_HASH_LENGTH + 1, "%s", stateHash);
    g_PlayerItemDeleted[playerid][itemIndex] = false;
    g_PlayerItemDirty[playerid][itemIndex] = true;
    return itemIndex;
}

stock InventoryCanReceive(playerid, inventoryType, itemTemplateId, quantity, const stateHash[])
{
    if(!InventoryCanAddWeight(playerid, inventoryType, itemTemplateId, quantity))
    {
        return INVENTORY_ERROR_WEIGHT_LIMIT;
    }

    new templateIndex = InventoryTemplateIndex(itemTemplateId);
    if(templateIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    new remainQuantity = quantity;

    if(g_ItemTemplateStackable[templateIndex])
    {
        for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
        {
            if(g_PlayerItemDeleted[playerid][itemIndex] || g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
            {
                continue;
            }

            if(g_PlayerItemTplId[playerid][itemIndex] != itemTemplateId)
            {
                continue;
            }

            if(strcmp(g_PlayerItemHash[playerid][itemIndex], stateHash))
            {
                continue;
            }

            new freeInStack = g_ItemTemplateMaxStack[templateIndex] - g_PlayerItemQty[playerid][itemIndex];
            if(freeInStack <= 0)
            {
                continue;
            }

            if(freeInStack >= remainQuantity)
            {
                remainQuantity = 0;
                break;
            }

            remainQuantity -= freeInStack;
        }
    }

    new needNewSlots;
    if(remainQuantity > 0)
    {
        if(g_ItemTemplateStackable[templateIndex])
        {
            needNewSlots = (remainQuantity + g_ItemTemplateMaxStack[templateIndex] - 1) / g_ItemTemplateMaxStack[templateIndex];
        }
        else
        {
            needNewSlots = remainQuantity;
        }
    }

    new freeSlots = g_PlayerInvSlotLimit[playerid][inventoryType] - g_PlayerInvSlotsUsed[playerid][inventoryType];
    if(needNewSlots > freeSlots)
    {
        return INVENTORY_ERROR_NO_SPACE;
    }

    return INVENTORY_ERROR_OK;
}

stock InventoryAddItemPlayer(playerid, inventoryType, itemTemplateId, quantity, const stateHash[])
{
    new checkResult = InventoryCanReceive(playerid, inventoryType, itemTemplateId, quantity, stateHash);
    if(checkResult != INVENTORY_ERROR_OK)
    {
        return checkResult;
    }

    new templateIndex = InventoryTemplateIndex(itemTemplateId);
    new remainQuantity = quantity;

    if(g_ItemTemplateStackable[templateIndex])
    {
        for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
        {
            if(g_PlayerItemDeleted[playerid][itemIndex] || g_PlayerItemInvType[playerid][itemIndex] != inventoryType)
            {
                continue;
            }

            if(g_PlayerItemTplId[playerid][itemIndex] != itemTemplateId || strcmp(g_PlayerItemHash[playerid][itemIndex], stateHash))
            {
                continue;
            }

            new freeInStack = g_ItemTemplateMaxStack[templateIndex] - g_PlayerItemQty[playerid][itemIndex];
            if(freeInStack <= 0)
            {
                continue;
            }

            new addAmount = remainQuantity;
            if(addAmount > freeInStack)
            {
                addAmount = freeInStack;
            }

            g_PlayerItemQty[playerid][itemIndex] += addAmount;
            g_PlayerItemVersion[playerid][itemIndex]++;
            InventoryMarkItemDirty(playerid, itemIndex);
            remainQuantity -= addAmount;

            if(remainQuantity <= 0)
            {
                break;
            }
        }
    }

    while(remainQuantity > 0)
    {
        new addAmount = remainQuantity;
        if(g_ItemTemplateStackable[templateIndex] && addAmount > g_ItemTemplateMaxStack[templateIndex])
        {
            addAmount = g_ItemTemplateMaxStack[templateIndex];
        }

        new slotIndex = InventoryFreeSlot(playerid, inventoryType);
        if(slotIndex == -1)
        {
            return INVENTORY_ERROR_NO_SPACE;
        }

        if(InventoryAddItemCache(playerid, inventoryType, slotIndex, itemTemplateId, addAmount, stateHash) == -1)
        {
            return INVENTORY_ERROR_NO_SPACE;
        }
        remainQuantity -= addAmount;
    }

    InventoryRecalc(playerid, inventoryType);
    return INVENTORY_ERROR_OK;
}

stock InventorySplitStack(playerid, itemInstanceId, splitQuantity, targetSlotIndex)
{
    if(splitQuantity <= 0)
    {
        return INVENTORY_ERROR_NOT_ENOUGH_QTY;
    }

    new itemIndex = InventoryItemIndexById(playerid, itemInstanceId);
    if(itemIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    new templateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][itemIndex]);
    if(templateIndex == -1 || !g_ItemTemplateStackable[templateIndex])
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    if(g_PlayerItemQty[playerid][itemIndex] <= splitQuantity)
    {
        return INVENTORY_ERROR_NOT_ENOUGH_QTY;
    }

    new inventoryType = g_PlayerItemInvType[playerid][itemIndex];
    if(targetSlotIndex < 0 || targetSlotIndex >= g_PlayerInvSlotLimit[playerid][inventoryType])
    {
        return INVENTORY_ERROR_SLOT_INVALID;
    }

    if(InventoryItemIndexBySlot(playerid, inventoryType, targetSlotIndex) != -1)
    {
        return INVENTORY_ERROR_SLOT_BUSY;
    }

    if(g_PlayerInvSlotsUsed[playerid][inventoryType] >= g_PlayerInvSlotLimit[playerid][inventoryType])
    {
        return INVENTORY_ERROR_NO_SPACE;
    }

    new beforeState[256];
    InventoryBuildStateJson(playerid, itemIndex, beforeState, sizeof beforeState);

    g_PlayerItemQty[playerid][itemIndex] -= splitQuantity;
    g_PlayerItemVersion[playerid][itemIndex]++;
    InventoryMarkItemDirty(playerid, itemIndex);

    if(InventoryAddItemCache(playerid, inventoryType, targetSlotIndex, g_PlayerItemTplId[playerid][itemIndex], splitQuantity, g_PlayerItemHash[playerid][itemIndex]) == -1)
    {
        return INVENTORY_ERROR_NO_SPACE;
    }

    new afterState[256];
    InventoryBuildStateJson(playerid, itemIndex, afterState, sizeof afterState);
    InventoryLogAction(
        playerid,
        INVENTORY_ACTION_SPLIT,
        inventoryType,
        inventoryType,
        itemInstanceId,
        g_PlayerItemTplId[playerid][itemIndex],
        splitQuantity,
        beforeState,
        afterState
    );

    InventoryRecalc(playerid, inventoryType);
    InventorySendDelta(playerid, inventoryType, "split");
    return INVENTORY_ERROR_OK;
}

stock InventoryMergeStacks(playerid, fromItemId, toItemId)
{
    if(fromItemId == toItemId)
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    new fromIndex = InventoryItemIndexById(playerid, fromItemId);
    new toIndex = InventoryItemIndexById(playerid, toItemId);
    if(fromIndex == -1 || toIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    if(g_PlayerItemTplId[playerid][fromIndex] != g_PlayerItemTplId[playerid][toIndex])
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    if(strcmp(g_PlayerItemHash[playerid][fromIndex], g_PlayerItemHash[playerid][toIndex]))
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    new templateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][fromIndex]);
    if(templateIndex == -1 || !g_ItemTemplateStackable[templateIndex])
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    new freeInStack = g_ItemTemplateMaxStack[templateIndex] - g_PlayerItemQty[playerid][toIndex];
    if(freeInStack <= 0)
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    new moveQuantity = g_PlayerItemQty[playerid][fromIndex];
    if(moveQuantity > freeInStack)
    {
        moveQuantity = freeInStack;
    }

    new inventoryType = g_PlayerItemInvType[playerid][fromIndex];
    new beforeState[256];
    InventoryBuildStateJson(playerid, fromIndex, beforeState, sizeof beforeState);

    g_PlayerItemQty[playerid][fromIndex] -= moveQuantity;
    g_PlayerItemVersion[playerid][fromIndex]++;
    InventoryMarkItemDirty(playerid, fromIndex);

    g_PlayerItemQty[playerid][toIndex] += moveQuantity;
    g_PlayerItemVersion[playerid][toIndex]++;
    InventoryMarkItemDirty(playerid, toIndex);

    if(g_PlayerItemQty[playerid][fromIndex] <= 0)
    {
        InventoryPersistDelete(g_PlayerItemId[playerid][fromIndex]);
        g_PlayerItemDeleted[playerid][fromIndex] = true;
    }

    new afterState[256];
    InventoryBuildStateJson(playerid, toIndex, afterState, sizeof afterState);
    InventoryLogAction(
        playerid,
        INVENTORY_ACTION_MERGE,
        inventoryType,
        inventoryType,
        fromItemId,
        g_PlayerItemTplId[playerid][fromIndex],
        moveQuantity,
        beforeState,
        afterState
    );

    InventoryCompactDeleted(playerid);
    InventoryValidateQuickSlots(playerid);
    InventoryRecalc(playerid, inventoryType);
    InventorySendDelta(playerid, inventoryType, "merge");
    return INVENTORY_ERROR_OK;
}

stock InventoryMoveItem(playerid, itemInstanceId, targetInventoryType, targetSlotIndex)
{
    if(!InventoryTypeValid(targetInventoryType))
    {
        return INVENTORY_ERROR_SLOT_INVALID;
    }

    if(targetSlotIndex < 0 || targetSlotIndex >= g_PlayerInvSlotLimit[playerid][targetInventoryType])
    {
        return INVENTORY_ERROR_SLOT_INVALID;
    }

    new sourceIndex = InventoryItemIndexById(playerid, itemInstanceId);
    if(sourceIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    new sourceType = g_PlayerItemInvType[playerid][sourceIndex];
    if(sourceType != targetInventoryType)
    {
        if(!InventoryCanAddWeight(playerid, targetInventoryType, g_PlayerItemTplId[playerid][sourceIndex], g_PlayerItemQty[playerid][sourceIndex]))
        {
            return INVENTORY_ERROR_WEIGHT_LIMIT;
        }
    }

    new targetIndex = InventoryItemIndexBySlot(playerid, targetInventoryType, targetSlotIndex);
    new beforeState[256];
    InventoryBuildStateJson(playerid, sourceIndex, beforeState, sizeof beforeState);

    if(targetIndex == -1)
    {
        g_PlayerItemInvType[playerid][sourceIndex] = targetInventoryType;
        g_PlayerItemSlot[playerid][sourceIndex] = targetSlotIndex;
        g_PlayerItemVersion[playerid][sourceIndex]++;
        InventoryMarkItemDirty(playerid, sourceIndex);
    }
    else
    {
        if(sourceType != targetInventoryType)
        {
            return INVENTORY_ERROR_SLOT_BUSY;
        }

        new sourceSlot = g_PlayerItemSlot[playerid][sourceIndex];
        g_PlayerItemSlot[playerid][sourceIndex] = g_PlayerItemSlot[playerid][targetIndex];
        g_PlayerItemSlot[playerid][targetIndex] = sourceSlot;
        g_PlayerItemVersion[playerid][sourceIndex]++;
        g_PlayerItemVersion[playerid][targetIndex]++;
        InventoryMarkItemDirty(playerid, sourceIndex);
        InventoryMarkItemDirty(playerid, targetIndex);
    }

    new afterState[256];
    InventoryBuildStateJson(playerid, sourceIndex, afterState, sizeof afterState);
    InventoryLogAction(
        playerid,
        INVENTORY_ACTION_MOVE,
        sourceType,
        targetInventoryType,
        itemInstanceId,
        g_PlayerItemTplId[playerid][sourceIndex],
        g_PlayerItemQty[playerid][sourceIndex],
        beforeState,
        afterState
    );

    InventoryRecalc(playerid, sourceType);
    InventoryRecalc(playerid, targetInventoryType);
    InventorySendDelta(playerid, sourceType, "move_source");
    if(sourceType != targetInventoryType)
    {
        InventorySendDelta(playerid, targetInventoryType, "move_target");
    }
    return INVENTORY_ERROR_OK;
}

stock InventoryDropItem(playerid, itemInstanceId, quantity)
{
    if(quantity <= 0)
    {
        return INVENTORY_ERROR_NOT_ENOUGH_QTY;
    }

    new itemIndex = InventoryItemIndexById(playerid, itemInstanceId);
    if(itemIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    new templateIndex = InventoryTemplateIndex(g_PlayerItemTplId[playerid][itemIndex]);
    if(templateIndex == -1 || !g_ItemTemplateCanDrop[templateIndex])
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    if(quantity > g_PlayerItemQty[playerid][itemIndex])
    {
        return INVENTORY_ERROR_NOT_ENOUGH_QTY;
    }

    new inventoryType = g_PlayerItemInvType[playerid][itemIndex];
    new beforeState[256];
    InventoryBuildStateJson(playerid, itemIndex, beforeState, sizeof beforeState);

    if(quantity == g_PlayerItemQty[playerid][itemIndex])
    {
        InventoryPersistDelete(g_PlayerItemId[playerid][itemIndex]);
        g_PlayerItemDeleted[playerid][itemIndex] = true;
    }
    else
    {
        g_PlayerItemQty[playerid][itemIndex] -= quantity;
        g_PlayerItemVersion[playerid][itemIndex]++;
    }
    InventoryMarkItemDirty(playerid, itemIndex);

    new afterState[256];
    if(g_PlayerItemDeleted[playerid][itemIndex])
    {
        format(afterState, sizeof afterState, "{\"dropped\":true}");
    }
    else
    {
        InventoryBuildStateJson(playerid, itemIndex, afterState, sizeof afterState);
    }

    InventoryLogAction(
        playerid,
        INVENTORY_ACTION_DROP,
        inventoryType,
        -1,
        itemInstanceId,
        g_PlayerItemTplId[playerid][itemIndex],
        quantity,
        beforeState,
        afterState
    );

    InventoryCompactDeleted(playerid);
    InventoryValidateQuickSlots(playerid);
    InventoryRecalc(playerid, inventoryType);
    InventorySendDelta(playerid, inventoryType, "drop");
    return INVENTORY_ERROR_OK;
}

stock bool:InventoryPlayersNear(sourcePlayerId, targetPlayerId)
{
    new Float:sourceX;
    new Float:sourceY;
    new Float:sourceZ;
    new Float:targetX;
    new Float:targetY;
    new Float:targetZ;

    GetPlayerPos(sourcePlayerId, sourceX, sourceY, sourceZ);
    GetPlayerPos(targetPlayerId, targetX, targetY, targetZ);

    new Float:distance = floatsqroot(
        floatpower(sourceX - targetX, 2.0) +
        floatpower(sourceY - targetY, 2.0) +
        floatpower(sourceZ - targetZ, 2.0)
    );

    return (distance <= INVENTORY_TRANSFER_DISTANCE);
}

stock InventoryTransferItem(sourcePlayerId, targetPlayerId, itemInstanceId, quantity)
{
    if(!IsPlayerConnected(targetPlayerId))
    {
        return INVENTORY_ERROR_TARGET_OFFLINE;
    }

    if(!InventoryPlayersNear(sourcePlayerId, targetPlayerId))
    {
        return INVENTORY_ERROR_TARGET_FAR;
    }

    if(quantity <= 0)
    {
        return INVENTORY_ERROR_NOT_ENOUGH_QTY;
    }

    new sourceIndex = InventoryItemIndexById(sourcePlayerId, itemInstanceId);
    if(sourceIndex == -1)
    {
        return INVENTORY_ERROR_NOT_FOUND;
    }

    if(quantity > g_PlayerItemQty[sourcePlayerId][sourceIndex])
    {
        return INVENTORY_ERROR_NOT_ENOUGH_QTY;
    }

    new templateId = g_PlayerItemTplId[sourcePlayerId][sourceIndex];
    new templateIndex = InventoryTemplateIndex(templateId);
    if(templateIndex == -1 || !g_ItemTemplateCanTransfer[templateIndex])
    {
        return INVENTORY_ERROR_NOT_ALLOWED;
    }

    new targetCheck = InventoryCanReceive(targetPlayerId, INVENTORY_TYPE_PLAYER_MAIN, templateId, quantity, g_PlayerItemHash[sourcePlayerId][sourceIndex]);
    if(targetCheck != INVENTORY_ERROR_OK)
    {
        return targetCheck;
    }

    new addResult = InventoryAddItemPlayer(
        targetPlayerId,
        INVENTORY_TYPE_PLAYER_MAIN,
        templateId,
        quantity,
        g_PlayerItemHash[sourcePlayerId][sourceIndex]
    );
    if(addResult != INVENTORY_ERROR_OK)
    {
        return addResult;
    }

    new sourceType = g_PlayerItemInvType[sourcePlayerId][sourceIndex];
    new beforeState[256];
    InventoryBuildStateJson(sourcePlayerId, sourceIndex, beforeState, sizeof beforeState);

    if(quantity == g_PlayerItemQty[sourcePlayerId][sourceIndex])
    {
        InventoryPersistDelete(g_PlayerItemId[sourcePlayerId][sourceIndex]);
        g_PlayerItemDeleted[sourcePlayerId][sourceIndex] = true;
    }
    else
    {
        g_PlayerItemQty[sourcePlayerId][sourceIndex] -= quantity;
        g_PlayerItemVersion[sourcePlayerId][sourceIndex]++;
    }
    InventoryMarkItemDirty(sourcePlayerId, sourceIndex);

    new afterState[256];
    if(g_PlayerItemDeleted[sourcePlayerId][sourceIndex])
    {
        format(afterState, sizeof afterState, "{\"transferred\":true}");
    }
    else
    {
        InventoryBuildStateJson(sourcePlayerId, sourceIndex, afterState, sizeof afterState);
    }

    InventoryLogAction(
        sourcePlayerId,
        INVENTORY_ACTION_TRANSFER,
        sourceType,
        INVENTORY_TYPE_PLAYER_MAIN,
        itemInstanceId,
        templateId,
        quantity,
        beforeState,
        afterState
    );

    InventoryCompactDeleted(sourcePlayerId);
    InventoryValidateQuickSlots(sourcePlayerId);
    InventoryRecalc(sourcePlayerId, sourceType);
    InventoryRecalc(targetPlayerId, INVENTORY_TYPE_PLAYER_MAIN);
    InventorySendDelta(sourcePlayerId, sourceType, "transfer_source");
    InventorySendDelta(targetPlayerId, INVENTORY_TYPE_PLAYER_MAIN, "transfer_target");
    return INVENTORY_ERROR_OK;
}

stock InventoryErrorMessage(playerid, errorCode)
{
    switch(errorCode)
    {
        case INVENTORY_ERROR_NOT_LOADED: return SendClientMessage(playerid, -1, "Инвентарь еще не загружен.");
        case INVENTORY_ERROR_NOT_FOUND: return SendClientMessage(playerid, -1, "Предмет не найден или уже изменен.");
        case INVENTORY_ERROR_NOT_ALLOWED: return SendClientMessage(playerid, -1, "Предмет нельзя использовать/передать/выбросить.");
        case INVENTORY_ERROR_NOT_ENOUGH_QTY: return SendClientMessage(playerid, -1, "Недостаточное количество предмета.");
        case INVENTORY_ERROR_SLOT_BUSY: return SendClientMessage(playerid, -1, "Целевой слот занят.");
        case INVENTORY_ERROR_SLOT_INVALID: return SendClientMessage(playerid, -1, "Целевой слот недоступен.");
        case INVENTORY_ERROR_NO_SPACE: return SendClientMessage(playerid, -1, "Недостаточно места в инвентаре.");
        case INVENTORY_ERROR_WEIGHT_LIMIT: return SendClientMessage(playerid, -1, "Превышен лимит веса.");
        case INVENTORY_ERROR_TARGET_OFFLINE: return SendClientMessage(playerid, -1, "Игрок недоступен.");
        case INVENTORY_ERROR_TARGET_FAR: return SendClientMessage(playerid, -1, "Игрок слишком далеко.");
        case INVENTORY_ERROR_BUSY: return SendClientMessage(playerid, -1, "Действие временно недоступно.");
    }
    return 1;
}

stock InventoryFlushPlayer(playerid)
{
    if(!g_PlayerInventoryLoaded[playerid])
    {
        return 1;
    }

    for(new inventoryType; inventoryType < MAX_INVENTORY_TYPES; inventoryType++)
    {
        if(!g_PlayerInvDirty[playerid][inventoryType] || g_PlayerInvDbId[playerid][inventoryType] == 0)
        {
            continue;
        }

        new query[512];
        mysql_format(
            mysql,
            query,
            sizeof query,
            "UPDATE "DB_INVENTORIES" SET `used_slots`=%d,`current_weight`=%.3f,`revision`=`revision`+1,`updated_at`=NOW() WHERE `id`=%d LIMIT 1",
            g_PlayerInvSlotsUsed[playerid][inventoryType],
            g_PlayerInvWeightNow[playerid][inventoryType],
            g_PlayerInvDbId[playerid][inventoryType]
        );
        mysql_tquery(mysql, query);
        g_PlayerInvRevision[playerid][inventoryType]++;
        g_PlayerInvDirty[playerid][inventoryType] = false;
    }

    for(new itemIndex; itemIndex < g_PlayerItemCount[playerid]; itemIndex++)
    {
        if(!g_PlayerItemDirty[playerid][itemIndex])
        {
            continue;
        }

        if(g_PlayerItemDeleted[playerid][itemIndex])
        {
            InventoryPersistDelete(g_PlayerItemId[playerid][itemIndex]);
            g_PlayerItemDirty[playerid][itemIndex] = false;
            continue;
        }

        new inventoryType = g_PlayerItemInvType[playerid][itemIndex];
        new inventoryDbId = g_PlayerInvDbId[playerid][inventoryType];
        if(inventoryDbId == 0)
        {
            continue;
        }

        if(g_PlayerItemId[playerid][itemIndex] > 0)
        {
            new query[768];
            if(g_PlayerItemExpires[playerid][itemIndex] > 0)
            {
                mysql_format(
                    mysql,
                    query,
                    sizeof query,
                    "UPDATE "DB_INVENTORY_ITEMS" SET `inventory_id`=%d,`slot_index`=%d,`item_template_id`=%d,`quantity`=%d,`flags_state`=%d,`expires_at`=FROM_UNIXTIME(%d),`state_hash`='%e',`version`=`version`+1,`updated_at`=NOW() WHERE `id`=%d LIMIT 1",
                    inventoryDbId,
                    g_PlayerItemSlot[playerid][itemIndex],
                    g_PlayerItemTplId[playerid][itemIndex],
                    g_PlayerItemQty[playerid][itemIndex],
                    g_PlayerItemFlags[playerid][itemIndex],
                    g_PlayerItemExpires[playerid][itemIndex],
                    g_PlayerItemHash[playerid][itemIndex],
                    g_PlayerItemId[playerid][itemIndex]
                );
            }
            else
            {
                mysql_format(
                    mysql,
                    query,
                    sizeof query,
                    "UPDATE "DB_INVENTORY_ITEMS" SET `inventory_id`=%d,`slot_index`=%d,`item_template_id`=%d,`quantity`=%d,`flags_state`=%d,`expires_at`=NULL,`state_hash`='%e',`version`=`version`+1,`updated_at`=NOW() WHERE `id`=%d LIMIT 1",
                    inventoryDbId,
                    g_PlayerItemSlot[playerid][itemIndex],
                    g_PlayerItemTplId[playerid][itemIndex],
                    g_PlayerItemQty[playerid][itemIndex],
                    g_PlayerItemFlags[playerid][itemIndex],
                    g_PlayerItemHash[playerid][itemIndex],
                    g_PlayerItemId[playerid][itemIndex]
                );
            }
            mysql_tquery(mysql, query);
            g_PlayerItemDirty[playerid][itemIndex] = false;
        }
        else
        {
            new query[768];
            if(g_PlayerItemExpires[playerid][itemIndex] > 0)
            {
                mysql_format(
                    mysql,
                    query,
                    sizeof query,
                    "INSERT INTO "DB_INVENTORY_ITEMS" (`inventory_id`,`slot_index`,`item_template_id`,`quantity`,`flags_state`,`expires_at`,`state_hash`,`version`,`created_at`,`updated_at`) VALUES (%d,%d,%d,%d,%d,FROM_UNIXTIME(%d),'%e',%d,NOW(),NOW())",
                    inventoryDbId,
                    g_PlayerItemSlot[playerid][itemIndex],
                    g_PlayerItemTplId[playerid][itemIndex],
                    g_PlayerItemQty[playerid][itemIndex],
                    g_PlayerItemFlags[playerid][itemIndex],
                    g_PlayerItemExpires[playerid][itemIndex],
                    g_PlayerItemHash[playerid][itemIndex],
                    g_PlayerItemVersion[playerid][itemIndex]
                );
            }
            else
            {
                mysql_format(
                    mysql,
                    query,
                    sizeof query,
                    "INSERT INTO "DB_INVENTORY_ITEMS" (`inventory_id`,`slot_index`,`item_template_id`,`quantity`,`flags_state`,`expires_at`,`state_hash`,`version`,`created_at`,`updated_at`) VALUES (%d,%d,%d,%d,%d,NULL,'%e',%d,NOW(),NOW())",
                    inventoryDbId,
                    g_PlayerItemSlot[playerid][itemIndex],
                    g_PlayerItemTplId[playerid][itemIndex],
                    g_PlayerItemQty[playerid][itemIndex],
                    g_PlayerItemFlags[playerid][itemIndex],
                    g_PlayerItemHash[playerid][itemIndex],
                    g_PlayerItemVersion[playerid][itemIndex]
                );
            }
            mysql_tquery(mysql, query, "DB_InventoryInsertedItem", "ddd", playerid, itemIndex, g_PlayerItemId[playerid][itemIndex]);
            g_PlayerItemDirty[playerid][itemIndex] = false;
        }
    }

    InventoryCompactDeleted(playerid);
    return 1;
}

public DB_InventoryInsertedItem(playerid, itemIndex, tempItemId)
{
    if(!IsPlayerConnected(playerid))
    {
        return 1;
    }

    if(itemIndex < 0 || itemIndex >= g_PlayerItemCount[playerid])
    {
        return 1;
    }

    if(g_PlayerItemId[playerid][itemIndex] != tempItemId)
    {
        return 1;
    }

    g_PlayerItemId[playerid][itemIndex] = cache_insert_id();
    return 1;
}

public InventoryOnFlushTimer()
{
    for(new playerid; playerid < MAX_PLAYERS; playerid++)
    {
        if(!IsPlayerConnected(playerid))
        {
            continue;
        }

        InventoryFlushPlayer(playerid);
    }
    return 1;
}

CMD:inv(playerid, params[])
{
    new actionName[16];

    if(sscanf(params, "s[16]", actionName))
    {
        SendClientMessage(playerid, -1, "Использование: /inv [open|use|split|merge|move|drop|transfer|search|filter|sort]");
        return 1;
    }

    if(!strcmp(actionName, "open", true))
    {
        new inventoryType = INVENTORY_TYPE_PLAYER_MAIN;
        sscanf(params, "s[16]d", actionName, inventoryType);
        InventoryErrorMessage(playerid, InventoryOpen(playerid, inventoryType));
    }
    else if(!strcmp(actionName, "use", true))
    {
        new itemInstanceId;
        if(sscanf(params, "s[16]d", actionName, itemInstanceId))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv use [itemInstanceId]");
        }
        InventoryErrorMessage(playerid, InventoryUseItem(playerid, itemInstanceId));
    }
    else if(!strcmp(actionName, "split", true))
    {
        new itemInstanceId;
        new splitQuantity;
        new targetSlotIndex;
        if(sscanf(params, "s[16]ddd", actionName, itemInstanceId, splitQuantity, targetSlotIndex))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv split [itemInstanceId] [quantity] [targetSlot]");
        }
        InventoryErrorMessage(playerid, InventorySplitStack(playerid, itemInstanceId, splitQuantity, targetSlotIndex));
    }
    else if(!strcmp(actionName, "merge", true))
    {
        new fromItemId;
        new toItemId;
        if(sscanf(params, "s[16]dd", actionName, fromItemId, toItemId))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv merge [fromItemInstanceId] [toItemInstanceId]");
        }
        InventoryErrorMessage(playerid, InventoryMergeStacks(playerid, fromItemId, toItemId));
    }
    else if(!strcmp(actionName, "move", true))
    {
        new itemInstanceId;
        new inventoryType;
        new targetSlotIndex;
        if(sscanf(params, "s[16]ddd", actionName, itemInstanceId, inventoryType, targetSlotIndex))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv move [itemInstanceId] [inventoryType] [targetSlot]");
        }
        InventoryErrorMessage(playerid, InventoryMoveItem(playerid, itemInstanceId, inventoryType, targetSlotIndex));
    }
    else if(!strcmp(actionName, "drop", true))
    {
        new itemInstanceId;
        new quantity;
        if(sscanf(params, "s[16]dd", actionName, itemInstanceId, quantity))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv drop [itemInstanceId] [quantity]");
        }
        InventoryErrorMessage(playerid, InventoryDropItem(playerid, itemInstanceId, quantity));
    }
    else if(!strcmp(actionName, "transfer", true))
    {
        new targetPlayerId;
        new itemInstanceId;
        new quantity;
        if(sscanf(params, "s[16]ddd", actionName, targetPlayerId, itemInstanceId, quantity))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv transfer [targetPlayerId] [itemInstanceId] [quantity]");
        }

        if(targetPlayerId == playerid)
        {
            return SendClientMessage(playerid, -1, "Нельзя передавать предмет самому себе.");
        }

        InventoryErrorMessage(playerid, InventoryTransferItem(playerid, targetPlayerId, itemInstanceId, quantity));
    }
    else if(!strcmp(actionName, "search", true))
    {
        new searchText[64];
        if(sscanf(params, "s[16]s[64]", actionName, searchText))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv search [namePart]");
        }

        InventoryFindByName(playerid, searchText);
        SendFormattedMessage(playerid, -1, "Поиск '%s': найдено %d предметов.", searchText, g_PlayerInvSearchCount[playerid]);
    }
    else if(!strcmp(actionName, "filter", true))
    {
        new inventoryType;
        new itemCategory;
        if(sscanf(params, "s[16]dd", actionName, inventoryType, itemCategory))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv filter [inventoryType] [category]");
        }
        InventoryFilterType(playerid, inventoryType, itemCategory);
    }
    else if(!strcmp(actionName, "sort", true))
    {
        new inventoryType;
        new sortMode;
        if(sscanf(params, "s[16]dd", actionName, inventoryType, sortMode))
        {
            return SendClientMessage(playerid, -1, "Использование: /inv sort [inventoryType] [0-name|1-rarity|2-qty]");
        }
        InventorySort(playerid, inventoryType, sortMode);
    }
    else
    {
        SendClientMessage(playerid, -1, "Неизвестное действие /inv.");
    }

    return 1;
}

public OnGameModeInit()
{
    InventoryLoadTemplates();
    SetTimerEx("InventoryOnFlushTimer", 5000, true, "");

    #if defined Inventory_OnGameModeInit
        return Inventory_OnGameModeInit();
    #else
        return 1;
    #endif
}
#if defined _ALS_OnGameModeInit
    #undef OnGameModeInit
#else
    #define _ALS_OnGameModeInit
#endif
#define OnGameModeInit Inventory_OnGameModeInit
#if defined Inventory_OnGameModeInit
    forward Inventory_OnGameModeInit();
#endif

public OnPlayerConnect(playerid)
{
    InventoryResetPlayer(playerid);

    #if defined Inventory_OnPlayerConnect
        return Inventory_OnPlayerConnect(playerid);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerConnect
    #undef OnPlayerConnect
#else
    #define _ALS_OnPlayerConnect
#endif
#define OnPlayerConnect Inventory_OnPlayerConnect
#if defined Inventory_OnPlayerConnect
    forward Inventory_OnPlayerConnect(playerid);
#endif

public OnPlayerDisconnect(playerid, reason)
{
    InventoryFlushPlayer(playerid);
    InventoryResetPlayer(playerid);

    #if defined Inventory_OnPlayerDisconnect
        return Inventory_OnPlayerDisconnect(playerid, reason);
    #else
        return 1;
    #endif
}
#if defined _ALS_OnPlayerDisconnect
    #undef OnPlayerDisconnect
#else
    #define _ALS_OnPlayerDisconnect
#endif
#define OnPlayerDisconnect Inventory_OnPlayerDisconnect
#if defined Inventory_OnPlayerDisconnect
    forward Inventory_OnPlayerDisconnect(playerid, reason);
#endif
