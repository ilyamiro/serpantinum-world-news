import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Layouts.js" as Layouts

Popup {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var sections: ["top", "map"].concat(main ? main.topics : [])
    readonly property var icons: ({
        "top": "󰎕", "map": "󰍎", "world": "󰇧", "business": "󰄨", "technology": "󰍛", "science": "󰂓", "health": "󰋑",
        "sport": "󰒸", "culture": "󰏘", "saved": "󰃀", "search": "󰍉"
    })
    property var spread: null
    property var trail: []
    property var articles: ({})
    property bool searching: false
    readonly property alias turning: paper.turning
    readonly property string section: spread ? spread.section : ""
    readonly property string base: trail.length > 0 ? trail[0].section : section
    readonly property bool aside: trail.some(one => one.section === "saved" || one.section === "sources") || section === "saved" || section === "sources"
    readonly property real depth: Math.max(0, sections.indexOf(base)) / (sections.length - 1)

    property real introMain: 0
    property var exitCallback: null

    function s(value) { return plugin.s(value); }

    function page(next, number, extra) {
        const kind = next === "map" || next === "sources" || next === "article" ? next : "news";
        return Object.assign({ "section": next, "number": number, "kind": kind, "query": "", "story": null, "key": next + " " + number }, extra);
    }

    function turnTo(next, way) {
        spread = next;
        paper.open(next, way, false);
    }

    function go(next) {
        if (searching) closeSearch();
        const same = section === next && spread.number === 0;
        const before = sections.indexOf(base);
        const after = sections.indexOf(next);
        const way = after < 0 || after > before || after === before && trail.length === 0 && spread.number === 0 ? 1 : -1;
        const from = trail.length > 0 ? trail[0] : spread;
        trail = after < 0 && from && !same ? [from] : [];
        if (!same) turnTo(page(next, 0), way);
    }

    function visit(next, extra) {
        trail = trail.concat([spread]);
        turnTo(page(next, 0, extra), 1);
    }

    function back() {
        if (trail.length === 0) return false;
        const last = trail[trail.length - 1];
        trail = trail.slice(0, -1);
        turnTo(last, -1);
        return true;
    }

    function beside(way) {
        if (!spread) return null;
        if (spread.kind === "news") {
            const number = spread.number + way;
            if (number >= 0 && number < spreadsOf(section, spread.query).length) return page(section, number, { "query": spread.query });
        }
        if (trail.length > 0) return way < 0 ? trail[trail.length - 1] : null;
        const at = sections.indexOf(section) + way;
        if (at < 0 || at >= sections.length) return null;
        return page(sections[at], way < 0 && sections[at] !== "map" ? spreadsOf(sections[at], "").length - 1 : 0);
    }

    function settle(next) {
        if (next === trail[trail.length - 1]) trail = trail.slice(0, -1);
        spread = next;
    }

    function step(way) {
        const next = paper.turning ? null : beside(way);
        if (!next) return;
        settle(next);
        paper.open(next, way, false);
    }

    function read(story) {
        main.markRead(story);
        if (spread.kind !== "article") trail = trail.concat([spread]);
        turnTo(page("article", 0, { "story": story, "key": story.link }), 1);
        load(story);
    }

    function swap(next) {
        const story = spread.story;
        const all = [story].concat(story.others).filter(one => one.link !== next.link);
        read(Object.assign({}, story, next, { "others": all.map(one => ({ "id": one.id, "source": one.source, "title": one.title, "text": one.text, "link": one.link, "picture": one.picture, "lang": one.lang, "time": one.time })) }));
    }

    function load(story) {
        if (articles[story.link] && !articles[story.link].error) return;
        put(story.link, null);
        if (!main.article(story, reply => put(story.link, reply))) put(story.link, { "error": "offline" });
    }

    function put(link, reply) {
        articles = Object.assign({}, articles, { [link]: reply });
    }

    function spreadsOf(name, query) {
        if (!main || name === "") return [];
        const stories = name === "search" ? main.search(query) : main.list(name);
        return Layouts.compose(stories, name === "search" || name === "saved" ? 20 : 5);
    }

    function titleOf(one) {
        return one.section === "search" ? plugin.t("results", "Search results") : main.sectionName(one.section);
    }

    function iconOf(name) {
        return icons[name] || (name.startsWith("source:") ? "󰎕" : "󰍎");
    }

    function dateline(one) {
        if (one.section === "search") return "“" + one.query + "”";
        if (one.section === "saved") return main.storyCount(main.saved.length);
        const parts = one.section === "top" ? [new Date(main.now).toLocaleDateString(Qt.locale(plugin.shell.locale), Locale.LongFormat)] : [];
        if (main.unreachable) parts.push(plugin.t("no_connection", "No connection"));
        if (main.updated > 0) parts.push(plugin.t("updated", "Updated {time}").replace("{time}", main.clockText(main.updated)));
        return parts.join("  ·  ");
    }

    function isMirrored(story) {
        return ["ar", "fa", "he"].includes(story.lang);
    }

    function languageName(code) {
        const known = { "en": "English", "es": "Español", "pt": "Português", "az": "Azərbaycan", "zh": "简体中文", "zh_TW": "繁體中文" };
        if (known[code]) return known[code];
        const name = Qt.locale(code).nativeLanguageName;
        return name === "" ? code : name.charAt(0).toUpperCase() + name.slice(1).replace(/\s*\(.*\)/, "");
    }

    function find(text) {
        const query = text.trim();
        if (query === "") {
            if (section === "search") back();
            return;
        }
        const next = page("search", 0, { "query": query, "key": "search " + query });
        if (section === "search") {
            spread = next;
            paper.replace(next);
        } else visit("search", next);
    }

    function openSearch() {
        searching = true;
        search.forceInputFocus();
    }

    function closeSearch() {
        searching = false;
        search.clear();
        search.text = "";
    }

    function handleEscape() {
        if (searching && section !== "article") {
            closeSearch();
            if (section === "search") back();
            return true;
        }
        return back();
    }

    function wanted() {
        if (!main) return;
        const at = sections.indexOf(section);
        const near = at < 0 ? [section] : [sections[at - 1], section, sections[at + 1]];
        main.want("popup", !shown ? [] : (section === "map" ? main.regions.concat(["world"]) : near.filter(one => main.topics.includes(one) || main.regions.includes(one))));
    }

    function take() {
        if (!main || !shown) return;
        if (!spread) {
            spread = page("top", 0);
            paper.replace(spread);
        }
        if (!main.opening && main.place === "") return;
        const story = main.opening;
        const place = main.place;
        main.opening = null;
        main.place = "";
        if (place !== "") visit(place);
        if (story) read(story);
    }

    function startExit(done) {
        exitCallback = done;
        introAnim.stop();
        exitAnim.restart();
    }

    function finishExit() {
        exitCallback();
        if (visible) introAnim.restart();
    }

    onVisibleChanged: {
        introAnim.stop();
        exitAnim.stop();
        introMain = 0;
        if (visible) introAnim.restart();
    }
    onSectionChanged: wanted()
    onMainChanged: {
        wanted();
        take();
    }
    onShownChanged: {
        wanted();
        take();
        if (shown) return;
        closeSearch();
        trail = [];
        articles = {};
        spread = null;
    }
    Component.onDestruction: if (main) main.want("popup", [])

    Connections {
        target: root.main

        function onOpeningChanged() { root.take(); }
        function onPlaceChanged() { root.take(); }
        function onAllowedChanged() {
            if (root.main.allowed) return;
            root.articles = {};
            if (root.spread && root.section !== "top") root.go("top");
        }
    }

    Binding {
        target: root.main
        property: "popupShown"
        value: root.shown
        when: root.main !== null
    }

    Shortcut {
        enabled: root.shown
        sequences: ["Ctrl+F"]
        onActivated: root.openSearch()
    }

    Shortcut {
        enabled: root.shown && !search.hasFocus
        sequences: ["Right", "PgDown"]
        onActivated: root.step(root.plugin.shell.rtl ? -1 : 1)
    }

    Shortcut {
        enabled: root.shown && !search.hasFocus
        sequences: ["Left", "PgUp"]
        onActivated: root.step(root.plugin.shell.rtl ? 1 : -1)
    }

    NumberAnimation { id: introAnim; target: root; property: "introMain"; to: 1; duration: 700; easing.type: Easing.OutExpo }

    SequentialAnimation {
        id: exitAnim

        NumberAnimation { target: root; property: "introMain"; to: 0; duration: 180; easing.type: Easing.InCubic }
        ScriptAction { script: root.finishExit() }
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin.theme.base
        opacity: root.introMain
        scale: 0.95 + 0.05 * root.introMain
        clip: true
        transform: Translate { y: root.s(20) * (1 - root.introMain) }

        RowLayout {
            id: bar

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: root.s(21)
            anchors.rightMargin: root.s(21)
            height: root.s(54)
            layoutDirection: root.plugin.shell.layoutDirection
            spacing: root.s(8)

            PluginIconButton {
                icon: root.searching ? "󰅖" : "󰍉"
                accentColor: root.plugin.theme.surface0
                onClicked: root.searching ? root.handleEscape() : root.openSearch()
            }

            PluginIconButton {
                icon: root.section === "saved" ? "󰃀" : "󰃃"
                accentColor: root.plugin.theme.surface0
                textColor: root.section === "saved" ? root.plugin.theme.mauve : root.plugin.theme.text
                onClicked: root.section === "saved" ? root.back() : root.go("saved")
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                IndexTabs {
                    anchors.fill: parent
                    visible: opacity > 0
                    opacity: root.searching ? 0 : 1
                    popup: root
                    items: root.sections
                    current: root.aside ? "" : root.base
                    onChosen: section => root.go(section)

                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }

                PluginInput {
                    id: search

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    visible: root.searching || opacity > 0
                    opacity: root.searching ? 1 : 0
                    baseColor: root.plugin.theme.surface0
                    leadingIcon: "󰍉"
                    showClearButton: true
                    placeholderText: root.plugin.t("search", "Search the news")
                    onTextEdited: text => root.find(text)
                    onCleared: if (root.searching) root.find("")

                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }
            }

            PluginIconButton {
                icon: "󰑐"
                accentColor: root.plugin.theme.surface0
                enabled: root.main !== null && root.main.allowed && !root.main.loading
                opacity: enabled ? 1 : 0.5
                onClicked: root.main.refresh()
            }

            PluginButton {
                icon: "󱉟"
                text: root.plugin.t("sources", "Sources")
                accentColor: root.section === "sources" ? root.plugin.theme.mauve : root.plugin.theme.surface0
                textColor: root.section === "sources" ? root.plugin.theme.base : root.plugin.theme.text
                onClicked: root.section === "sources" ? root.back() : root.go("sources")
            }
        }

        Paper {
            id: paper

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: bar.top
            anchors.margins: root.s(12)
            anchors.bottomMargin: 0
            visible: root.main !== null
            popup: root

            WheelHandler {
                property real sum: 0

                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                enabled: root.shown && root.spread !== null && root.spread.kind === "news"
                onWheel: event => {
                    if (paper.turning) return;
                    sum += event.angleDelta.y || event.angleDelta.x;
                    if (Math.abs(sum) < 120) return;
                    root.step(sum < 0 ? 1 : -1);
                    sum = 0;
                }
            }
        }
    }
}
