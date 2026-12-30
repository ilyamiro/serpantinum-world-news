import QtQuick
import qs.sdk
import "World.js" as World

Item {
    id: root

    property var plugin: null
    property var counts: ({})
    property string picked: ""
    property bool active: true
    property string hovered: ""

    readonly property var main: plugin.main
    readonly property real fit: Math.min(width / World.width, height / World.height)
    readonly property real scaling: fit * zoom
    readonly property bool settled: !drag.active && !gliding.running
    readonly property real most: Math.max(1, ...Object.values(counts))
    property real zoom: 1
    property real centerX: World.width / 2
    property real centerY: World.height / 2

    readonly property var areas: ({
        "europe": [860, 30, 1180, 275], "middle_east": [1060, 205, 1290, 430], "africa": [820, 245, 1240, 720], "asia": [1140, 110, 1760, 570],
        "north_america": [170, 0, 760, 360], "latin_america": [290, 270, 780, 846], "oceania": [1460, 450, 1980, 805]
    })

    signal chosen(string code)

    function look(place) {
        const area = areas[place];
        if (area) return glide(Math.min(width / (area[2] - area[0]), height / (area[3] - area[1])) / fit, (area[0] + area[2]) / 2, (area[1] + area[3]) / 2);
        if (place === "") glide(1, World.width / 2, World.height / 2);
    }

    function bounded(value, half, size) {
        return half * 2 >= size ? size / 2 : Math.max(half, Math.min(size - half, value));
    }

    function glide(level, x, y) {
        const next = Math.max(1, Math.min(10, level));
        gliding.stop();
        toZoom.to = next;
        toX.to = bounded(x, width / 2 / fit / next, World.width);
        toY.to = bounded(y, height / 2 / fit / next, World.height);
        gliding.start();
    }

    function toMap(x, y) {
        return [centerX + (x - width / 2) / scaling, centerY + (y - height / 2) / scaling];
    }

    function boxes(country, near) {
        const key = near ? "detailBoxes" : "ringBoxes";
        if (country[key]) return country[key];
        country[key] = (near ? country.detail : country.rings).map(ring => {
            const box = [1e9, 1e9, -1e9, -1e9];
            for (let i = 0; i < ring.length; i += 2) {
                box[0] = Math.min(box[0], ring[i]);
                box[1] = Math.min(box[1], ring[i + 1]);
                box[2] = Math.max(box[2], ring[i]);
                box[3] = Math.max(box[3], ring[i + 1]);
            }
            return box;
        });
        return country[key];
    }

    function inside(ring, x, y) {
        let result = false;
        for (let i = 0, j = ring.length - 2; i < ring.length; j = i, i += 2) {
            if (ring[i + 1] > y !== ring[j + 1] > y && x < (ring[j] - ring[i]) * (y - ring[i + 1]) / (ring[j + 1] - ring[i + 1]) + ring[i]) result = !result;
        }
        return result;
    }

    function countryAt(x, y) {
        const at = toMap(x, y);
        for (const country of World.countries) {
            if (country.rings.length === 0 && counts[country.code] && Math.hypot(country.at[0] - at[0], country.at[1] - at[1]) * scaling < 7) return country.code;
        }
        for (const country of World.countries) {
            const near = boxes(country, true);
            for (let i = 0; i < near.length; i++) {
                const box = near[i];
                if (at[0] >= box[0] && at[0] <= box[2] && at[1] >= box[1] && at[1] <= box[3] && inside(country.detail[i], at[0], at[1])) return country.code;
            }
        }
        return "";
    }

    function trace(context, country, near) {
        const rings = near ? country.detail : country.rings;
        const all = boxes(country, near);
        const left = centerX - width / 2 / scaling;
        const right = centerX + width / 2 / scaling;
        const top = centerY - height / 2 / scaling;
        const bottom = centerY + height / 2 / scaling;
        context.beginPath();
        for (let i = 0; i < rings.length; i++) {
            const box = all[i];
            if (box[0] > right || box[2] < left || box[1] > bottom || box[3] < top) continue;
            const ring = rings[i];
            for (let j = 0; j < ring.length; j += 2) {
                const x = (ring[j] - left) * scaling;
                const y = (ring[j + 1] - top) * scaling;
                if (j === 0) context.moveTo(x, y);
                else context.lineTo(x, y);
            }
            context.closePath();
        }
        if (country.rings.length === 0 && counts[country.code]) {
            context.moveTo((country.at[0] - left) * scaling + 3, (country.at[1] - top) * scaling);
            context.arc((country.at[0] - left) * scaling, (country.at[1] - top) * scaling, 3, 0, Math.PI * 2);
        }
    }

    function tint(code) {
        const count = counts[code] || 0;
        if (count === 0) return plugin.theme.surface2;
        const share = 0.2 + 0.7 * Math.log(1 + count) / Math.log(1 + most);
        return Qt.tint(plugin.theme.surface2, Qt.alpha(plugin.theme.mauve, share));
    }

    function redraw() {
        land.requestPaint();
        marks.requestPaint();
    }

    onZoomChanged: redraw()
    onCenterXChanged: redraw()
    onCenterYChanged: redraw()
    onSettledChanged: redraw()
    onCountsChanged: redraw()
    onHoveredChanged: marks.requestPaint()
    onPickedChanged: marks.requestPaint()

    Connections {
        target: root.plugin.theme
        ignoreUnknownSignals: true

        function onSurface2Changed() { Qt.callLater(root.redraw); }
        function onMauveChanged() { Qt.callLater(root.redraw); }
    }

    ParallelAnimation {
        id: gliding

        NumberAnimation { id: toZoom; target: root; property: "zoom"; duration: 500; easing.type: Easing.OutCubic }
        NumberAnimation { id: toX; target: root; property: "centerX"; duration: 500; easing.type: Easing.OutCubic }
        NumberAnimation { id: toY; target: root; property: "centerY"; duration: 500; easing.type: Easing.OutCubic }
    }

    Canvas {
        id: land

        anchors.fill: parent
        onPaint: {
            const context = getContext("2d");
            context.reset();
            context.lineWidth = 0.8;
            context.lineJoin = "round";
            context.strokeStyle = root.plugin.theme.surface0;
            const near = root.zoom > 1.6 && root.settled;
            for (const country of World.countries) {
                root.trace(context, country, near);
                context.fillStyle = root.tint(country.code);
                context.fill();
                context.stroke();
            }
        }
    }

    Canvas {
        id: marks

        anchors.fill: parent
        onPaint: {
            const context = getContext("2d");
            context.reset();
            for (const code of [root.picked, root.hovered]) {
                const country = code === "" ? null : World.countries.find(one => one.code === code);
                if (!country) continue;
                root.trace(context, country, root.zoom > 1.6 && root.settled);
                context.fillStyle = code === root.picked ? root.plugin.theme.mauve : Qt.alpha(root.plugin.theme.text, 0.35);
                context.fill();
            }
        }
    }

    HoverHandler {
        id: hover

        enabled: root.active
        cursorShape: root.hovered !== "" ? Qt.PointingHandCursor : undefined
        onPointChanged: root.hovered = hovered && !drag.active ? root.countryAt(point.position.x, point.position.y) : ""
        onHoveredChanged: if (!hovered) root.hovered = ""
    }

    TapHandler {
        enabled: root.active
        onTapped: event => {
            const code = root.countryAt(event.position.x, event.position.y);
            if (code !== "") root.chosen(code);
        }
    }

    DragHandler {
        id: drag

        property real fromX: 0
        property real fromY: 0

        enabled: root.active && root.zoom > 1
        target: null
        onActiveChanged: {
            if (!active) return;
            gliding.stop();
            fromX = root.centerX;
            fromY = root.centerY;
        }
        onActiveTranslationChanged: {
            if (!active) return;
            root.centerX = root.bounded(fromX - activeTranslation.x / root.scaling, root.width / 2 / root.scaling, World.width);
            root.centerY = root.bounded(fromY - activeTranslation.y / root.scaling, root.height / 2 / root.scaling, World.height);
        }
    }

    WheelHandler {
        enabled: root.active
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const from = gliding.running ? toZoom.to : root.zoom;
            const next = Math.max(1, Math.min(10, from * Math.pow(1.0018, event.angleDelta.y)));
            const at = root.toMap(event.x, event.y);
            root.glide(next, at[0] - (event.x - root.width / 2) / root.fit / next, at[1] - (event.y - root.height / 2) / root.fit / next);
        }
    }

    Rectangle {
        id: tip

        property string code: ""

        x: Math.max(0, Math.min(root.width - width, hover.point.position.x - width / 2))
        y: hover.point.position.y - height - root.plugin.s(12) < 0 ? hover.point.position.y + root.plugin.s(22) : hover.point.position.y - height - root.plugin.s(12)
        width: name.implicitWidth + root.plugin.s(20)
        height: name.implicitHeight + root.plugin.s(12)
        radius: Math.min(root.plugin.theme.borderRadius, height / 2)
        color: root.plugin.theme.base
        opacity: root.hovered !== "" ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 120 } }

        Words {
            id: name

            anchors.centerIn: parent
            text: root.main && root.hovered !== "" ? root.main.countryName(root.hovered) + "  ·  " + root.main.storyCount(root.counts[root.hovered] || 0) : text
            font.pixelSize: root.plugin.s(12)
            font.weight: Font.Medium
        }
    }
}
