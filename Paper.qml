import QtQuick

Item {
    id: root

    property var popup: null
    property var spread: null
    property var next: null
    property real progress: 0
    property int side: 1
    property var front: first
    readonly property var back: front === first ? second : first
    readonly property var plugin: popup.plugin
    readonly property bool turning: turn.running
    readonly property real edge: plugin.s(9)
    readonly property real fold: plugin.s(2)
    readonly property real pageWidth: (width - edge * 2 - fold) / 2

    function open(wanted, way, fast) {
        if (turning) {
            next = [wanted, way];
            return;
        }
        spread = wanted;
        if (!front.spread) {
            front.spread = wanted;
            return;
        }
        back.spread = wanted;
        side = plugin.shell.rtl ? -way : way;
        turn.duration = fast ? 300 : 780;
        turn.restart();
    }

    function replace(wanted) {
        turn.stop();
        next = null;
        progress = 0;
        spread = wanted;
        front.spread = wanted;
        back.spread = null;
    }

    function done() {
        front = back;
        progress = 0;
        back.spread = null;
        if (!next) return;
        const waiting = next;
        next = null;
        if (waiting[0].key !== spread.key) open(waiting[0], waiting[1], true);
    }

    NumberAnimation {
        id: turn

        target: root
        property: "progress"
        from: 0
        to: 1
        easing.type: Easing.InOutSine
        onFinished: root.done()
    }

    component Edges: Repeater {
        id: edges

        property bool onLeft: false
        property real share: 0

        model: 3

        delegate: Rectangle {
            required property int index
            readonly property real reach: (index + 1) * root.edge / 3

            z: -1 - index
            x: edges.onLeft ? root.edge - reach : root.width - root.edge - root.plugin.s(30) + reach
            y: (index + 1) * root.plugin.s(3)
            width: root.plugin.s(30)
            height: root.height - y * 2
            radius: root.plugin.theme.borderRadius
            color: index % 2 === 0 ? root.plugin.theme.surface1 : root.plugin.theme.surface2
            opacity: edges.share * 3 > index ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }

    Edges {
        onLeft: true
        share: root.plugin.shell.rtl ? 1 - root.popup.depth : root.popup.depth
    }

    Edges { share: root.plugin.shell.rtl ? root.popup.depth : 1 - root.popup.depth }

    component Pair: Item {
        id: pair

        property var spread: null
        readonly property bool leaving: root.turning && root.front === pair
        readonly property bool coming: root.turning && root.front !== pair
        property alias leftSheet: leftSheet
        property alias rightSheet: rightSheet
        property alias centre: centre.item

        anchors.fill: parent
        visible: spread !== null
        z: coming ? 0 : 1

        Sheet {
            id: leftSheet

            popup: root.popup
            pair: pair
            place: -1
            x: root.edge
            width: root.pageWidth
            height: root.height
        }

        Sheet {
            id: rightSheet

            popup: root.popup
            pair: pair
            place: 1
            x: root.edge + root.pageWidth + root.fold
            width: root.pageWidth
            height: root.height
        }

        Loader {
            id: centre

            x: root.edge
            width: root.width - root.edge * 2
            height: parent.height
            active: pair.spread !== null && pair.spread.section === "map"
            visible: !root.turning
            sourceComponent: MapSpread {
                popup: root.popup
                fold: root.fold
            }
        }
    }

    Pair { id: first }
    Pair { id: second }

    ShaderEffectSource {
        id: frontLeaf

        visible: false
        hideSource: root.turning
        sourceItem: !root.turning ? null : (root.side === 1 ? root.front.rightSheet : root.front.leftSheet)
    }

    ShaderEffectSource {
        id: backLeaf

        visible: false
        hideSource: root.turning
        sourceItem: !root.turning ? null : (root.side === 1 ? root.back.leftSheet : root.back.rightSheet)
    }

    ShaderEffect {
        readonly property var frontPage: frontLeaf
        readonly property var backPage: backLeaf
        readonly property real progress: root.progress
        readonly property real side: root.side
        readonly property real gap: root.fold / 2
        readonly property size size: Qt.size(width / 2, height)

        x: root.edge
        z: 2
        width: root.width - root.edge * 2
        height: root.height
        visible: root.turning
        fragmentShader: "page.frag.qsb"
    }
}
