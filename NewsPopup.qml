import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables

Popup {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var pages: ["top", "map"].concat(main ? main.topics : [])
    readonly property var kept: ["saved", "sources"]
    property string page: "top"
    property string place: ""
    property string query: ""
    property var story: null
    readonly property bool reading: story !== null

    readonly property string blocked: main && (page !== "saved" || !main.allowed) && !(page === "sources" && main.allowed && !main.missing) ? main.notice : ""
    readonly property var stories: {
        if (!main || page === "map" || page === "sources") return [];
        return query !== "" ? main.search(query) : main.list(page);
    }

    property real introMain: 0
    property real introContent: 0
    property var exitCallback: null

    function s(value) { return plugin.s(value); }

    function show(next) {
        story = null;
        search.clear();
        query = "";
        place = "";
        if (next === page) return feedToTop();
        page = next;
        change.restart();
    }

    function feedToTop() {
        if (pageLoader.item && pageLoader.item.toTop) pageLoader.item.toTop();
    }

    function read(next) {
        main.markRead(next);
        story = next;
    }

    function swap(next) {
        const all = [story].concat(story.others).filter(one => one.link !== next.link);
        read(Object.assign({}, story, next, { "others": all.map(one => ({ "id": one.id, "source": one.source, "title": one.title, "text": one.text, "link": one.link, "picture": one.picture, "lang": one.lang, "time": one.time })) }));
    }

    function back() {
        story = null;
    }

    function handleEscape() {
        if (reading) back();
        else if (query !== "") {
            search.clear();
            query = "";
        } else if (place !== "") place = "";
        else if (page.startsWith("source:")) show("sources");
        else return false;
        return true;
    }

    function languageName(code) {
        const known = { "en": "English", "es": "Español", "pt": "Português", "az": "Azərbaycan", "zh": "简体中文", "zh_TW": "繁體中文" };
        if (known[code]) return known[code];
        const name = Qt.locale(code).nativeLanguageName;
        return name === "" ? code : name.charAt(0).toUpperCase() + name.slice(1).replace(/\s*\(.*\)/, "");
    }

    function wanted() {
        if (!main) return;
        const map = page === "map" ? main.regions : [];
        main.want("popup", shown ? (main.topics.includes(page) ? [page] : map) : []);
    }

    function take() {
        if (!main || !shown || !main.opening && main.place === "") return;
        const wantedStory = main.opening;
        const wantedPlace = main.place;
        main.opening = null;
        main.place = "";
        if (wantedPlace !== "") {
            show("map");
            place = wantedPlace;
        }
        if (wantedStory) read(wantedStory);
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
        introContent = 0;
        if (visible) introAnim.restart();
    }
    onPageChanged: wanted()
    onMainChanged: {
        wanted();
        take();
    }
    onShownChanged: {
        wanted();
        take();
        if (shown) return;
        story = null;
        place = "";
        search.clear();
        query = "";
        if (page.startsWith("source:")) page = "top";
    }
    Component.onDestruction: if (main) main.want("popup", [])

    Connections {
        target: root.main

        function onOpeningChanged() { root.take(); }
        function onPlaceChanged() { root.take(); }
        function onAllowedChanged() { if (!root.main.allowed) root.story = null; }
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
        onActivated: search.forceActiveFocus()
    }

    ParallelAnimation {
        id: introAnim

        NumberAnimation { target: root; property: "introMain"; to: 1; duration: 700; easing.type: Easing.OutExpo }
        SequentialAnimation {
            PauseAnimation { duration: 80 }
            NumberAnimation { target: root; property: "introContent"; to: 1; duration: 600; easing.type: Easing.OutExpo }
        }
    }

    SequentialAnimation {
        id: exitAnim

        ParallelAnimation {
            NumberAnimation { target: root; property: "introContent"; to: 0; duration: 150; easing.type: Easing.InCubic }
            SequentialAnimation {
                PauseAnimation { duration: 50 }
                NumberAnimation { target: root; property: "introMain"; to: 0; duration: 150; easing.type: Easing.InQuart }
            }
        }
        ScriptAction { script: root.finishExit() }
    }

    ParallelAnimation {
        id: change

        NumberAnimation { target: holder; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: holder; property: "lift"; from: root.main ? root.s(14) : 0; to: 0; duration: 320; easing.type: Easing.OutCubic }
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin.theme.base
        opacity: root.introMain
        scale: 0.95 + 0.05 * root.introMain
        clip: true
        transform: Translate { y: root.s(20) * (1 - root.introMain) }

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.s(16)
            visible: root.main !== null
            layoutDirection: root.plugin.shell.layoutDirection
            spacing: root.s(16)

            PluginCard {
                Layout.preferredWidth: root.s(184)
                Layout.fillHeight: true

                Rectangle {
                    readonly property string at: root.page.startsWith("source:") ? "sources" : root.page
                    readonly property int upper: root.pages.indexOf(at)
                    readonly property int lower: root.kept.indexOf(at)
                    readonly property real step: root.s(38) + tabs.spacing

                    x: tabs.x
                    y: lower < 0 ? tabs.y + upper * step : below.y + lower * step
                    width: tabs.width
                    height: root.s(38)
                    radius: root.plugin.theme.borderRadius
                    color: Qt.alpha(root.plugin.theme.mauve, 0.16)
                    opacity: root.introContent

                    Behavior on y { Spring {} }
                }

                Column {
                    id: tabs

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: root.s(8)
                    spacing: root.s(4)

                    Repeater {
                        model: root.pages

                        delegate: SideTab {
                            width: tabs.width
                            popup: root
                        }
                    }
                }

                Column {
                    id: below

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: root.s(8)
                    spacing: tabs.spacing

                    Repeater {
                        model: root.kept

                        delegate: SideTab {
                            width: tabs.width
                            popup: root
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Item {
                    id: front

                    anchors.fill: parent
                    opacity: root.introContent * (1 - reader.progress)
                    visible: opacity > 0
                    enabled: !root.reading
                    transform: Translate { y: root.s(15) * (1 - root.introContent); x: -root.s(24) * reader.progress }

                    RowLayout {
                        id: head

                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: root.s(36)
                        layoutDirection: root.plugin.shell.layoutDirection
                        spacing: root.s(8)

                        PluginIconButton {
                            visible: root.page.startsWith("source:")
                            icon: root.plugin.shell.rtl ? "󰁔" : "󰁍"
                            accentColor: root.plugin.theme.surface0
                            onClicked: root.show("sources")
                        }

                        Words {
                            Layout.fillWidth: true
                            plugin: root.plugin
                            text: !root.main ? "" : root.query !== "" && root.page !== "sources" ? root.plugin.t("results", "Search results") : (root.page === "map" && root.place !== "" ? root.main.sectionName(root.place) : root.main.sectionName(root.page))
                            font.pixelSize: root.s(18)
                            font.bold: true
                        }

                        Words {
                            visible: root.main !== null && root.main.updated > 0 && root.page !== "sources" && root.page !== "saved"
                            plugin: root.plugin
                            text: !root.main ? "" : (root.main.unreachable ? root.plugin.t("no_connection", "No connection") + "  ·  " : "") + root.plugin.t("updated", "Updated {time}").replace("{time}", root.main.clockText(root.main.updated))
                            color: root.plugin.theme.subtext0
                            font.pixelSize: root.s(12)
                        }

                        PluginInput {
                            id: search

                            visible: root.page !== "map"
                            implicitWidth: root.s(230)
                            baseColor: root.plugin.theme.surface0
                            leadingIcon: "󰍉"
                            showClearButton: true
                            placeholderText: root.page === "sources" ? root.plugin.t("search_sources", "Search sources") : root.plugin.t("search", "Search the news")
                            onTextEdited: text => root.query = text.trim()
                            onCleared: root.query = ""
                        }

                        PluginIconButton {
                            visible: root.page !== "sources" && root.page !== "saved"
                            icon: "󰑐"
                            accentColor: root.plugin.theme.surface0
                            enabled: root.main !== null && root.main.allowed && !root.main.loading
                            opacity: enabled ? 1 : 0.5
                            onClicked: root.main.refresh()
                        }
                    }

                    Item {
                        id: holder

                        property real lift: 0

                        anchors.fill: parent
                        anchors.topMargin: head.height + root.s(12)
                        transform: Translate { y: holder.lift }

                        Loader {
                            id: pageLoader

                            anchors.fill: parent
                            active: root.main !== null && root.blocked === ""
                            sourceComponent: root.page === "map" ? mapPage : (root.page === "sources" ? sourcesPage : feedPage)
                        }

                        Notice {
                            anchors.centerIn: parent
                            visible: root.blocked !== "" || text !== "" && !waiting.running
                            plugin: root.plugin
                            icon: root.blocked !== "" && !root.main.allowed ? "󰌾" : (root.page === "saved" ? "󰃃" : "󰎕")
                            text: {
                                if (!root.main || root.blocked !== "") return root.blocked;
                                if (root.page === "map" || root.page === "sources" || root.stories.length > 0) return "";
                                if (root.query !== "") return root.plugin.t("nothing_found", "Nothing found");
                                if (root.page === "saved") return root.plugin.t("nothing_saved", "Save a story to keep it here");
                                return root.main.started ? root.plugin.t("no_stories", "Your sources have nothing here right now") : "";
                            }
                            button: root.main && root.main.allowed && !root.main.missing && root.blocked !== "" ? (root.main.chosen.length === 0 ? root.plugin.t("sources", "Sources") : root.plugin.t("try_again", "Try again")) : ""
                            onPressed: {
                                if (root.main.chosen.length === 0) root.show("sources");
                                else root.main.refresh();
                            }
                        }

                        LoaderIcon {
                            id: waiting

                            anchors.centerIn: parent
                            width: root.s(64)
                            height: root.s(64)
                            visible: running
                            running: root.shown && root.main !== null && root.main.loading && root.blocked === "" && root.stories.length === 0 && root.query === "" && !["map", "sources", "saved"].includes(root.page)
                            accentColor: root.plugin.theme.mauve
                        }
                    }
                }

                Loader {
                    id: reader

                    property real progress: root.reading ? 1 : 0

                    anchors.fill: parent
                    active: root.main !== null && (root.reading || progress > 0)
                    opacity: progress * root.introContent
                    enabled: root.reading
                    transform: Translate { x: root.s(40) * (1 - reader.progress) * (root.plugin.shell.rtl ? -1 : 1) }

                    Behavior on progress { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                    sourceComponent: Reader {
                        property var latest: root.story

                        popup: root
                        story: null
                        onLatestChanged: if (latest) story = latest
                        Component.onCompleted: story = latest
                    }
                }
            }
        }
    }

    Component {
        id: feedPage

        FeedPage {
            popup: root
            stories: root.stories
        }
    }

    Component {
        id: mapPage

        MapPage { popup: root }
    }

    Component {
        id: sourcesPage

        SourcesPage { popup: root }
    }
}
