#include <gio/gio.h>
#include <xkbcommon/xkbcommon-keysyms.h>

/* Offer unmodified composition keys to Rime before Wayland delivers them
 * directly to the application. Keep shortcuts and other layouts untouched. */
static struct key *ime_press;

static gboolean send_to_rime(struct kbd *kb, struct key *k, uint32_t time) {
    if (k->type != Code || kb->mods || k->code_mod)
        return FALSE;
    guint symbol;
    switch (k->code) {
    case KEY_SPACE: symbol = XKB_KEY_space; break;
    case KEY_BACKSPACE: symbol = XKB_KEY_BackSpace; break;
    case KEY_ENTER: symbol = XKB_KEY_Return; break;
    case KEY_ESC: symbol = XKB_KEY_Escape; break;
    case KEY_LEFT: symbol = XKB_KEY_Left; break;
    case KEY_RIGHT: symbol = XKB_KEY_Right; break;
    case KEY_UP: symbol = XKB_KEY_Up; break;
    case KEY_DOWN: symbol = XKB_KEY_Down; break;
    default:
        if (!k->label || !g_ascii_isprint(k->label[0]) || k->label[1])
            return FALSE;
        symbol = (guchar)k->label[0];
    }
    static GDBusConnection *bus;
    if (!bus)
        bus = g_bus_get_sync(G_BUS_TYPE_SESSION, NULL, NULL);
    if (!bus)
        return FALSE;
    GVariant *reply = g_dbus_connection_call_sync(bus, "org.fcitx.Fcitx5",
        "/yoga/keyboard", "org.yoga.SoftKeys1", "Press",
        g_variant_new("(uuu)", symbol, k->code, time), G_VARIANT_TYPE("(b)"),
        G_DBUS_CALL_FLAGS_NO_AUTO_START, 250, NULL, NULL);
    if (!reply)
        return FALSE;
    gboolean handled;
    g_variant_get(reply, "(b)", &handled);
    g_variant_unref(reply);
    return handled;
}
