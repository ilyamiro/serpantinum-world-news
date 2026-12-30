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
        turn.duration = fast ? 260 : 620;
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
        easing.type: Easing.InOutCubic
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
        readonly property real angle: {
            if (leaving) return Math.min(90, root.progress * 180);
            if (coming) return Math.max(0, 180 - Math.max(0.5, root.progress) * 180);
            return 0;
        }
        readonly property int moving: leaving ? root.side : (coming ? -root.side : 0)
        readonly property bool folded: leaving && root.progress >= 0.5 || coming && root.progress < 0.5

        anchors.fill: parent
        visible: spread !== null
        z: coming ? (root.progress < 0.5 ? 0 : 2) : 1

        Sheet {
            popup: root.popup
            pair: pair
            place: -1
            x: root.edge
            width: root.pageWidth
            height: root.height
            angle: pair.moving === -1 ? pair.angle : 0
            visible: !(pair.moving === -1 && pair.folded) && !(pair.leaving && pair.moving === 1 && root.progress >= 1)
        }

        Sheet {
            popup: root.popup
            pair: pair
            place: 1
            x: root.edge + root.pageWidth + root.fold
            width: root.pageWidth
            height: root.height
            angle: pair.moving === 1 ? pair.angle : 0
            visible: !(pair.moving === 1 && pair.folded)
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

        property alias centre: centre.item
    }

    Pair { id: first }
    Pair { id: second }
}
