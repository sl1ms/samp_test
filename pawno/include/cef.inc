#if defined _CEF_PLUGIN_INCLUDED
    #endinput
#endif
#define _CEF_PLUGIN_INCLUDED

native cef_create_browser(playerId, browserId, const url[], bool:hidden = false, bool:focused = false);
native cef_destroy_browser(playerId, browserId);
native cef_hide_browser(playerId, browserId, bool:hide);
native cef_emit_event(playerId, const eventName[], ...);
native cef_subscribe(const eventName[], const callbackName[]);
native bool:cef_player_has_plugin(playerId);
native cef_focus_browser(playerId, browserId, bool:focused);
native cef_load_url(playerId, browserId, const url[]);

forward OnCefInitialize(playerId, success);
forward OnCefBrowserCreated(playerId, browserId, statusCode);
