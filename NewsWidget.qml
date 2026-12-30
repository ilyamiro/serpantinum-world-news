import QtQuick
import qs.sdk

Widget {
    id: root

    property string section: "top"
    property string widgetId: ""
    readonly property var main: plugin ? plugin.main : null
    readonly property bool live: visible && !previewMode
    readonly property var stories: {
        const found = main ? main.list(section) : [];
        return found.length > 0 || !previewMode ? found : [1, 2, 3, 4, 5, 6].map(id => ({
            "id": String(id), "ids": [String(id)], "source": "bbc", "title": plugin.t("sample_title", "A headline from one of your sources"), "text": plugin.t("sample_text", "With the first lines of the story below it"),
            "link": "", "picture": "", "lang": "", "time": 0, "count": 1, "others": [], "places": []
        }));
    }
    readonly property string remark: stories.length > 0 || !main ? "" : (main.notice || (main.started ? plugin.t("no_stories", "Your sources have nothing here right now") : plugin.t("loading", "Loading the news…")))
    property bool counted: false
    property string wish: ""

    function open(story) {
        if (!editing && !previewMode && main) main.open(story);
    }

    function openPopup() {
        if (!editing && !previewMode) plugin.popups.open("news");
    }

    function follow() {
        if (!main) return;
        const on = live;
        if (on !== counted) main.faces += on ? 1 : -1;
        counted = on;
        const key = "widget " + widgetId;
        if (wish !== key) main.want(wish, []);
        wish = key;
        main.want(key, on ? [section] : []);
    }

    onLiveChanged: follow()
    onMainChanged: follow()
    onSectionChanged: follow()
    onWidgetIdChanged: follow()
    Component.onCompleted: follow()
    Component.onDestruction: {
        if (!main) return;
        if (counted) main.faces--;
        main.want(wish, []);
    }
}
