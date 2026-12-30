import QtQuick

QtObject {
    id: root

    required property Item target
    required property real distance
    property int order: 0
    property string key: ""
    property var places: null
    property real shift: 0
    property real shown: 0
    property real size: 0.9
    property real last: 0
    property bool known: false
    readonly property bool gliding: glide.running

    readonly property Connections watch: Connections {
        target: root.target

        function onYChanged() { root.move(); }
    }

    readonly property SequentialAnimation enter: SequentialAnimation {
        PauseAnimation { duration: Math.max(0, Math.min(root.order, 12)) * 30 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "shown"; to: 1; duration: 200; easing.type: Easing.OutCubic }
            Spring { target: root; property: "shift"; to: 0 }
            Spring { target: root; property: "size"; to: 1 }
        }
    }

    readonly property Spring glide: Spring { target: root; property: "shift"; to: 0 }

    function play() {
        glide.stop();
        shown = 0;
        size = 0.9;
        shift = distance;
        enter.restart();
    }

    function move() {
        const before = last;
        last = target.y;
        if (places && key !== "") places[key] = last;
        if (enter.running || Math.abs(before - last) < distance && !known) return;
        shift = known ? shift - last : shift + before - last;
        known = false;
        glide.restart();
    }

    Component.onCompleted: {
        last = target.y;
        known = places !== null && places[key] !== undefined;
        if (!known) return play();
        shown = 1;
        size = 1;
        shift = places[key];
        glide.restart();
    }
}
