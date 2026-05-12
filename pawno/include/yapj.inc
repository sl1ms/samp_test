#if defined _YAPJ_INC
    #endinput
#endif
#define _YAPJ_INC

native yapj_player_has_plugin(playerid);
native yapj_create_browser(playerid, browserId, const url[], bool:hidden = false, bool:focused = false);
native yapj_destroy_browser(playerid, browserId);
native yapj_hide_browser(playerid, browserId, bool:hidden = true);
native yapj_set_focus(playerid, browserId, bool:focused = true);
native yapj_load_url(playerid, browserId, const url[]);
native yapj_emit_event(playerid, const eventName[], {Float, _}:...);
native yapj_subscribe(const eventName[], const callback[]);

#define YAPJ_INT(%0)        (%0)
#define YAPJ_FLOAT(%0)      (%0)
#define YAPJ_STRING(%0)     (%0)
