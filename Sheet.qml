import QtQuick

Item {
    id: root

    property var popup: null
    property var pair: null
    property int place: 1
    property real angle: 0
    readonly property var plugin: popup.plugin
    readonly property var spread: pair.spread
    readonly property bool opening: place === (plugin.shell.rtl ? 1 : -1)
    readonly property real sine: Math.sin(angle * Math.PI / 180) * place / plugin.s(5000)
    readonly property real spine: place === 1 ? 0 : width

    layer.enabled: angle !== 0
    layer.smooth: true
    transform: Matrix4x4 {
        matrix: {
            const cosine = Math.cos(root.angle * Math.PI / 180);
            const depth = 1 + root.spine * root.sine;
            const middle = root.height / 2;
            return Qt.matrix4x4(
                cosine - root.spine * root.sine, 0, 0, root.spine * (depth - cosine),
                -middle * root.sine, 1, 0, middle * (depth - 1),
                0, 0, 1, 0,
                -root.sine, 0, 0, depth
            );
        }
    }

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
        visible: root.pair.centre !== null && root.angle !== 0 || root.pair.centre !== null && (root.pair.leaving || root.pair.coming)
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

    Rectangle {
        anchors.fill: sheet
        topLeftRadius: sheet.topLeftRadius
        bottomLeftRadius: sheet.bottomLeftRadius
        topRightRadius: sheet.topRightRadius
        bottomRightRadius: sheet.bottomRightRadius
        color: root.plugin.theme.crust
        opacity: Math.sin(root.angle * Math.PI / 180) * 0.45
        visible: root.angle !== 0
    }
}
