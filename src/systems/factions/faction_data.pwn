#define FACTION:%0(%1)                       FCT__%0(%1)
#define FACTION_TEXT(FACTION:%0)             #FCT__%0

#define MAX_FACTIONS                         (128)
#define MAX_FACTION_RANKS                    (15)
#define MAX_FACTION_NAME                     (48)
#define MAX_FACTION_RANK_NAME                (32)
#define MAX_FACTION_LOG_ACTION               (32)
#define MAX_FACTION_LOG_DETAILS              (128)
#define MAX_FACTION_BLACKLIST_ENTRIES        (2048)
#define INVALID_FACTION_INDEX                (-1)

#define DB_FACTIONS                          "`factions`"
#define DB_FACTION_RANKS                     "`faction_ranks`"
#define DB_FACTION_MEMBERS                   "`faction_members`"
#define DB_FACTION_BLACKLIST                 "`faction_blacklist`"
#define DB_FACTION_LOGS                      "`faction_logs`"

#define SetFactionData(%0,%1,%2)             g_FactionData[%0][%1] = %2
#define GetFactionData(%0,%1)                g_FactionData[%0][%1]

#define SetFactionRankData(%0,%1,%2,%3)      g_FactionRankData[%0][%1][%2] = %3
#define GetFactionRankData(%0,%1,%2)         g_FactionRankData[%0][%1][%2]

#define FACTION_PERMISSION_MANAGE_MEMBERS    (1 << 0)
#define FACTION_PERMISSION_EDIT_RANKS        (1 << 1)
#define FACTION_PERMISSION_BLACKLIST         (1 << 2)
#define FACTION_PERMISSION_WAREHOUSE         (1 << 3)
#define FACTION_PERMISSION_VEHICLES          (1 << 4)
#define FACTION_PERMISSION_FINANCE           (1 << 5)
#define FACTION_PERMISSION_SPECIAL_ACTIONS   (1 << 6)
#define FACTION_PERMISSION_MEGAPHONE         (1 << 7)
#define FACTION_PERMISSION_CALLS             (1 << 8)

enum _:E_FACTION_TYPE
{
    FACTION_TYPE_NONE = 0,
    FACTION_TYPE_GOVERNMENT = 1,
    FACTION_TYPE_CRIMINAL = 2,
    FACTION_TYPE_MEDIA = 3,
    FACTION_TYPE_MEDICAL = 4
};

enum E_FACTION_DATA
{
    bool:FACTION_EXISTS,
    FACTION_SQL_ID,
    FACTION_STATIC_ID,
    FACTION_TYPE,
    FACTION_NAME[MAX_FACTION_NAME],
    FACTION_BALANCE,
    FACTION_MATERIALS
};

enum E_FACTION_RANK_DATA
{
    FACTION_RANK_NUMBER,
    FACTION_RANK_NAME[MAX_FACTION_RANK_NAME],
    FACTION_RANK_PERMISSIONS,
    FACTION_RANK_SKIN
};

enum E_FACTION_BLACKLIST_DATA
{
    bool:FACTION_BLACKLIST_EXISTS,
    FACTION_BLACKLIST_FACTION_ID,
    FACTION_BLACKLIST_PLAYER_ID,
    FACTION_BLACKLIST_REASON[64]
};

new g_FactionData[MAX_FACTIONS + 1][E_FACTION_DATA];
new g_FactionRankData[MAX_FACTIONS + 1][MAX_FACTION_RANKS + 1][E_FACTION_RANK_DATA];
new g_FactionBlacklistData[MAX_FACTION_BLACKLIST_ENTRIES][E_FACTION_BLACKLIST_DATA];
