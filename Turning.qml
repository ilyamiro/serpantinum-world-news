import QtQuick

NewsWidget {
    id: root

    property int pause: 15
    property bool resting: false
    property int index: 0
    property int turns: 8
    readonly property var deck: stories.slice(0, turns)
    readonly property var current: deck.length > 0 ? deck[index % deck.length] : null

    function turn(step) {
        if (deck.length > 0) index = (index + step + deck.length) % deck.length;
        clock.restart();
    }

    onSectionChanged: index = 0

    WheelHandler {
        property real sum: 0

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        enabled: !root.editing && !root.previewMode
        onWheel: event => {
            sum += event.angleDelta.y;
            if (Math.abs(sum) < 120) return;
            root.turn(sum > 0 ? -1 : 1);
            sum = 0;
        }
    }

    Timer {
        id: clock

        interval: root.pause * 1000
        repeat: true
        running: root.live && !root.resting && !root.editing && root.deck.length > 1 && !root.plugin.shell.locked
        onTriggered: root.index = (root.index + 1) % root.deck.length
    }
}
