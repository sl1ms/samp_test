#define DB_INVENTORIES                  "`inventories`"
#define DB_INVENTORY_ITEMS              "`inventory_items`"
#define DB_ITEM_TEMPLATES               "`item_templates`"
#define DB_INVENTORY_LOGS               "`inventory_logs`"
#define DB_INVENTORY_QUICK_SLOTS        "`inventory_quick_slots`"

#define MAX_INVENTORY_TYPES             (5)
#define MAX_PLAYER_ITEMS_CACHE          (512)
#define MAX_ITEM_TEMPLATES_CACHE        (2048)
#define MAX_INVENTORY_SEARCH_RESULTS    (32)
#define MAX_QUICK_SLOTS                 (5)
#define INVENTORY_MAX_NAME_LENGTH       (64)
#define INVENTORY_MAX_HASH_LENGTH       (64)

#define INVENTORY_TYPE_PLAYER_MAIN      (0)
#define INVENTORY_TYPE_VEHICLE_TRUNK    (1)
#define INVENTORY_TYPE_HOUSE_STORAGE    (2)
#define INVENTORY_TYPE_FRACTION_STORAGE (3)
#define INVENTORY_TYPE_BUILDING_STORAGE (4)

#define INVENTORY_ACTION_ADD            (0)
#define INVENTORY_ACTION_REMOVE         (1)
#define INVENTORY_ACTION_USE            (2)
#define INVENTORY_ACTION_MOVE           (3)
#define INVENTORY_ACTION_SPLIT          (4)
#define INVENTORY_ACTION_MERGE          (5)
#define INVENTORY_ACTION_DROP           (6)
#define INVENTORY_ACTION_TRANSFER       (7)
#define INVENTORY_ACTION_ADMIN_GIVE     (8)
#define INVENTORY_ACTION_ADMIN_REMOVE   (9)
#define MAX_INVENTORY_ACTIONS           (10)

#define INVENTORY_ERROR_OK              (0)
#define INVENTORY_ERROR_NOT_LOADED      (1)
#define INVENTORY_ERROR_NOT_FOUND       (2)
#define INVENTORY_ERROR_NOT_ALLOWED     (3)
#define INVENTORY_ERROR_NOT_ENOUGH_QTY  (4)
#define INVENTORY_ERROR_SLOT_BUSY       (5)
#define INVENTORY_ERROR_SLOT_INVALID    (6)
#define INVENTORY_ERROR_NO_SPACE        (7)
#define INVENTORY_ERROR_WEIGHT_LIMIT    (8)
#define INVENTORY_ERROR_TARGET_OFFLINE  (9)
#define INVENTORY_ERROR_TARGET_FAR      (10)
#define INVENTORY_ERROR_BUSY            (11)

#define INVENTORY_USE_COOLDOWN_MS       (1200)
#define INVENTORY_TRANSFER_DISTANCE     (3.0)

new const g_InventoryTypeDbName[MAX_INVENTORY_TYPES][24] = {
    "PLAYER_MAIN",
    "VEHICLE_TRUNK",
    "HOUSE_STORAGE",
    "FRACTION_STORAGE",
    "BUILDING_STORAGE"
};

new const g_InventoryTypeLabel[MAX_INVENTORY_TYPES][32] = {
    "Основной инвентарь",
    "Багажник",
    "Склад дома",
    "Склад фракции",
    "Склад здания"
};

new const g_InventoryActionDbName[MAX_INVENTORY_ACTIONS][16] = {
    "ADD",
    "REMOVE",
    "USE",
    "MOVE",
    "SPLIT",
    "MERGE",
    "DROP",
    "TRANSFER",
    "ADMIN_GIVE",
    "ADMIN_REMOVE"
};

new bool:g_InventoryTemplatesLoaded;

new g_ItemTemplateCount;
new g_ItemTemplateId[MAX_ITEM_TEMPLATES_CACHE];
new g_ItemTemplateCode[MAX_ITEM_TEMPLATES_CACHE][INVENTORY_MAX_NAME_LENGTH];
new g_ItemTemplateName[MAX_ITEM_TEMPLATES_CACHE][INVENTORY_MAX_NAME_LENGTH];
new g_ItemTemplateCategory[MAX_ITEM_TEMPLATES_CACHE];
new g_ItemTemplateRarity[MAX_ITEM_TEMPLATES_CACHE];
new bool:g_ItemTemplateStackable[MAX_ITEM_TEMPLATES_CACHE];
new g_ItemTemplateMaxStack[MAX_ITEM_TEMPLATES_CACHE];
new Float:g_ItemTemplateWeight[MAX_ITEM_TEMPLATES_CACHE];
new bool:g_ItemTemplateCanDrop[MAX_ITEM_TEMPLATES_CACHE];
new bool:g_ItemTemplateCanTransfer[MAX_ITEM_TEMPLATES_CACHE];
new bool:g_ItemTemplateCanUse[MAX_ITEM_TEMPLATES_CACHE];

new bool:g_PlayerInventoryLoaded[MAX_PLAYERS];
new bool:g_PlayerInventoryBusy[MAX_PLAYERS];
new g_PlayerInventoryLastUseTick[MAX_PLAYERS];
new g_PlayerTempItemId[MAX_PLAYERS];

new g_PlayerInvDbId[MAX_PLAYERS][MAX_INVENTORY_TYPES];
new g_PlayerInvSlotLimit[MAX_PLAYERS][MAX_INVENTORY_TYPES];
new g_PlayerInvSlotsUsed[MAX_PLAYERS][MAX_INVENTORY_TYPES];
new Float:g_PlayerInvWeightNow[MAX_PLAYERS][MAX_INVENTORY_TYPES];
new Float:g_PlayerInvWeightMax[MAX_PLAYERS][MAX_INVENTORY_TYPES];
new g_PlayerInvRevision[MAX_PLAYERS][MAX_INVENTORY_TYPES];
new bool:g_PlayerInvDirty[MAX_PLAYERS][MAX_INVENTORY_TYPES];

new g_PlayerItemCount[MAX_PLAYERS];
new g_PlayerItemId[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemInvType[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemSlot[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemTplId[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemQty[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemFlags[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemExpires[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemVersion[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new g_PlayerItemHash[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE][INVENTORY_MAX_HASH_LENGTH + 1];
new bool:g_PlayerItemDeleted[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];
new bool:g_PlayerItemDirty[MAX_PLAYERS][MAX_PLAYER_ITEMS_CACHE];

new g_PlayerQuickSlotItemId[MAX_PLAYERS][MAX_QUICK_SLOTS];

new g_PlayerInvSearchCount[MAX_PLAYERS];
new g_PlayerInvSearchIndex[MAX_PLAYERS][MAX_INVENTORY_SEARCH_RESULTS];

forward InventoryOnFlushTimer();
forward DB_LoadInventoryTemplates();
forward DB_InventoryMainEnsured(playerid);
forward DB_InventoryLoadInventories(playerid);
forward DB_InventoryLoadItems(playerid);
forward DB_InventoryLoadQuickSlots(playerid);
forward DB_InventoryInsertedItem(playerid, itemIndex, tempItemId);
