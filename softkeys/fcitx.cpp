#include <fcitx/addonfactory.h>
#include <fcitx/addonmanager.h>
#include <fcitx/inputcontext.h>
#include <fcitx/instance.h>
#include <fcitx-utils/dbus/objectvtable.h>
#include <fcitx-module/dbus/dbus_public.h>

class SoftKeys : public fcitx::AddonInstance, public fcitx::dbus::ObjectVTable<SoftKeys> {
public:
    explicit SoftKeys(fcitx::Instance *instance) : instance_(instance) {
        auto *module = instance->addonManager().addon("dbus");
        if (!module) return;
        module->call<fcitx::IDBusModule::bus>()->addObjectVTable(
            "/yoga/keyboard", "org.yoga.SoftKeys1", *this);
    }

    bool press(uint32_t symbol, uint32_t code, uint32_t time) {
        auto *ic = instance_->mostRecentInputContext();
        if (!ic || !ic->hasFocus() || instance_->inputMethod(ic) != "rime")
            return false;
        const fcitx::Key key(static_cast<fcitx::KeySym>(symbol), fcitx::KeyStates(), code + 8);
        fcitx::KeyEvent down(ic, key, false, time);
        if (!ic->keyEvent(down))
            return false;
        fcitx::KeyEvent up(ic, key, true, time);
        ic->keyEvent(up);
        return true;
    }
    FCITX_OBJECT_VTABLE_METHOD(press, "Press", "uuu", "b");
private:
    fcitx::Instance *instance_;
};
class Factory : public fcitx::AddonFactory {
    fcitx::AddonInstance *create(fcitx::AddonManager *manager) override {
        return new SoftKeys(manager->instance());
    }
};
FCITX_ADDON_FACTORY_V2(yogasoftkeys, Factory)
