import QtQuick

Item {
    id: root

    property var popup: null
    property var items: []
    property string current: ""
    readonly property var plugin: popup.plugin
    readonly property int at: items.indexOf(current)
    readonly property var names: items.map(section => popup.main ? popup.main.sectionName(section) : "")
    readonly property var spans: {
        const natural = names.map(name => metrics.advanceWidth(name));
        const sum = natural.reduce((all, one) => all + one, 0);
        const room = Math.max(plugin.s(18), (width - sum) / Math.max(1, items.length));
        const shrink = Math.min(1, (width - room * items.length) / Math.max(1, sum));
        let x = 0;
        const spans = (plugin.shell.rtl ? natural.reverse() : natural).map(one => {
            const span = { "x": x, "width": one * shrink + room };
            x += span.width;
            return span;
        });
        return plugin.shell.rtl ? spans.reverse() : spans;
    }

    signal chosen(string section)

    function indexAt(x) {
        const index = spans.findIndex(span => x >= span.x && x < span.x + span.width);
        if (index >= 0) return index;
        return x < 0 === plugin.shell.rtl ? items.length - 1 : 0;
    }

    FontMetrics {
        id: metrics

        font.family: root.plugin.theme.fontFamily
        font.pixelSize: root.plugin.s(13)
        font.weight: Font.Bold
    }

    Rectangle {
        x: root.spans[Math.max(0, root.at)].x
        y: root.at < 0 ? -height : 0
        width: root.spans[Math.max(0, root.at)].width
        height: (root.height + root.plugin.s(32)) / 2
        bottomLeftRadius: Math.min(root.plugin.theme.borderRadius, root.plugin.s(14))
        bottomRightRadius: bottomLeftRadius
        color: root.plugin.theme.surface0

        Behavior on x { Spring {} }
        Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    }

    Repeater {
        model: root.items

        delegate: Words {
            required property string modelData
            required property int index
            readonly property bool on: index === root.at
            readonly property bool near: mouse.containsMouse && root.indexAt(mouse.mouseX) === index

            x: root.spans[index].x + root.plugin.s(6)
            width: root.spans[index].width - root.plugin.s(12)
            height: root.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.names[index]
            font.pixelSize: root.plugin.s(13)
            font.weight: Font.Bold
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: root.plugin.s(9)
            color: on ? root.plugin.theme.mauve : (near ? root.plugin.theme.text : root.plugin.theme.subtext0)

            Behavior on color { ColorAnimation { duration: 200 } }
        }
    }

    MouseArea {
        id: mouse

        property string last: ""

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: event => {
            last = "";
            pick(event.x);
        }
        onPositionChanged: event => { if (pressed) pick(event.x); }

        function pick(x) {
            const section = root.items[root.indexAt(x)];
            if (section === last) return;
            last = section;
            root.chosen(section);
        }
    }
}
