import QtQuick

Item {
    id: root

    property var popup: null
    property var pair: null
    property int place: 1
    readonly property var plugin: popup.plugin
    readonly property var spread: pair.spread
    readonly property bool opening: place === (plugin.shell.rtl ? 1 : -1)

    Rectangle {
        id: sheet

        anchors.fill: parent
        color: root.plugin.theme.surface0
        topLeftRadius: root.place === -1 ? root.plugin.theme.borderRadius : 0
        bottomLeftRadius: topLeftRadius
        topRightRadius: root.place === 1 ? root.plugin.theme.borderRadius : 0
        bottomRightRadius: topRightRadius
    }

    ShaderEffectSource {
        anchors.fill: parent
        visible: root.pair.centre !== null && (root.pair.leaving || root.pair.coming)
        sourceItem: visible ? root.pair.centre : null
        sourceRect: root.pair.centre ? Qt.rect(root.place === -1 ? 0 : root.pair.centre.width - root.width, 0, root.width, root.height) : Qt.rect(0, 0, 0, 0)
    }

    Loader {
        id: content

        readonly property string kind: root.spread ? root.spread.kind : ""

        anchors.fill: parent
        anchors.margins: root.plugin.s(16)
        anchors.bottomMargin: root.plugin.s(16)
        function fill() {
            const file = {
                "news": "NewsPage.qml",
                "article": root.opening ? "ArticleHead.qml" : "ArticleText.qml",
                "sources": root.opening ? "MyPapers.qml" : "Newsstand.qml"
            }[kind];
            if (file) setSource(file, { "popup": root.popup, "opening": root.opening, "spread": root.spread });
            else source = "";
        }

        onKindChanged: fill()
        onLoaded: item.spread = Qt.binding(() => root.spread)
        Component.onCompleted: fill()
    }
}
