import QtQuick
import qs.sdk

LauncherProvider {
    function query(text) {
        const needle = text.trim().toLowerCase();
        const found = plugin.name.toLowerCase().includes(needle) || plugin.manifest.tags.some(tag => (" " + tag).includes(" " + needle));
        return found ? [{ id: "open", title: plugin.name, subtitle: plugin.t("description") }] : [];
    }

    function activate(item) {
        plugin.popups.open("news");
        return true;
    }
}
