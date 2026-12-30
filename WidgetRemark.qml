import QtQuick

Words {
    property var widget: null

    anchors.centerIn: parent
    width: parent.width - plugin.s(32)
    visible: text !== ""
    plugin: widget.plugin
    text: widget.remark
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    maximumLineCount: Math.max(1, Math.floor((parent.height - plugin.s(8)) / plugin.s(18)))
    color: plugin.theme.subtext0
}
