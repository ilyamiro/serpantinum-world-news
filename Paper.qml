import QtQuick

Item {
    id: root

    property var popup: null
    property var spread: null
    property var next: null
    property var lifted: null
    property real progress: 0
    property int side: 1
    property var front: first
    readonly property var back: front === first ? second : first
    readonly property var plugin: popup.plugin
    readonly property bool turning: turn.running || lifted !== null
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
        run(1, fast ? 300 : 780, Easing.InOutSine);
    }

    function run(to, duration, curve) {
        turn.from = progress;
        turn.to = to;
        turn.duration = duration;
        turn.easing.type = curve;
        turn.restart();
    }

    function lift(way) {
        const wanted = turning ? null : popup.beside(way);
        if (!wanted) return;
        back.spread = wanted;
        side = plugin.shell.rtl ? -way : way;
        lifted = wanted;
    }

    function pageEdge(at, row) {
        const lift = Math.sin(Math.PI * at);
        const radius = Math.max(0.15 * lift, 0.00001);
        const fold = Math.max(0, 1 - at - 0.17 * lift * row * (0.45 + 0.55 * row));
        const bent = 1 - fold;
        return bent > Math.PI * radius ? 2 * fold + Math.PI * radius - 1 : fold + radius * Math.sin(bent / radius);
    }

    function pull(reach, row) {
        if (!lifted) return;
        let low = 0;
        let high = 1;
        for (let i = 0; i < 16; i++) {
            const middle = (low + high) / 2;
            if (pageEdge(middle, row) > reach) low = middle;
            else high = middle;
        }
        progress = reach >= 1 ? 0 : low;
    }

    function release(onward) {
        if (!lifted) return;
        const turned = onward && !next && popup.spread !== null;
        if (turned) {
            spread = lifted;
            popup.settle(lifted);
        }
        run(turned ? 1 : 0, 250 + 450 * (turned ? 1 - progress : progress), Easing.OutCubic);
        lifted = null;
    }

    function replace(wanted) {
        turn.stop();
        next = null;
        lifted = null;
        progress = 0;
        spread = wanted;
        front.spread = wanted;
        back.spread = null;
    }

    function done() {
        if (turn.to === 1) front = back;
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

        Item {
            x: root.turning ? root.edge + root.pageWidth : root.edge
            width: root.turning ? root.fold : root.width - root.edge * 2
            height: parent.height
            clip: root.turning
            visible: !root.turning || pair.leaving === root.progress < 0.7

            Loader {
                id: centre

                x: root.edge - parent.x
                width: root.width - root.edge * 2
                height: parent.height
                active: pair.spread !== null && pair.spread.section === "map"
                sourceComponent: MapSpread {
                    popup: root.popup
                    fold: root.fold
                }
            }
        }
    }

    component Grip: Item {
        id: grip

        property int hand: 1
        readonly property int way: root.plugin.shell.rtl ? -hand : hand

        z: 3
        width: root.edge + root.plugin.s(27)
        height: root.height

        HoverHandler {
            enabled: root.popup.shown && !root.turning && root.popup.beside(grip.way) !== null
            cursorShape: Qt.OpenHandCursor
        }

        DragHandler {
            id: drag

            property real speed: 0
            property real moved: 0
            property real reach: 1

            enabled: root.popup.shown && !turn.running
            target: null
            yAxis.enabled: false
            onActiveChanged: {
                if (active) {
                    speed = 0;
                    reach = 1;
                    root.lift(grip.way);
                } else root.release(Date.now() - moved < 100 && Math.abs(speed) > root.plugin.s(500) ? speed < 0 : reach < 0);
            }
            onActiveTranslationChanged: {
                if (!active) return;
                moved = Date.now();
                speed = centroid.velocity.x * grip.hand;
                reach = 1 + activeTranslation.x * grip.hand / root.pageWidth;
                root.pull(reach, centroid.pressPosition.y / grip.height);
            }
        }
    }

    Item {
        anchors.fill: parent
        z: 4

        HoverHandler {
            enabled: root.lifted !== null
            blocking: true
            cursorShape: Qt.ClosedHandCursor
        }
    }

    Grip { hand: -1 }

    Grip {
        x: root.width - width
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
