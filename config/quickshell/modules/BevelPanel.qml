import QtQuick
import "." as Modules

// Every Quickshell panel is drawn through this component, so its look
// is set per rice: theme.json "panel.style" = "soft" gives rounded,
// translucent panels with a thin frost border; anything else (or no
// "panel" block, like retrowave) keeps the classic raised/sunken bevel.
Rectangle {
    id: root

    property bool sunken: false
    property color fillColor: "#" + Modules.Theme.colors.bg_surface

    readonly property var panel: Modules.Theme.data.panel ?? null
    readonly property bool soft: panel !== null && panel.style === "soft"

    // Bevel width comes from theme.json's shared layout value
    readonly property int bevelWidth: soft ? 0 : (Modules.Theme.bevel.width ?? 2)

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    // Soft: one rounded translucent rectangle with a frost border.
    // Bevel: base rectangle acts as the "dark" bevel color, showing
    // through on the bottom/right (raised) or top/left (sunken) edges.
    radius: soft ? (sunken ? (panel.radius_small ?? 8) : (panel.radius ?? 14)) : 0
    color: soft
        ? withAlpha(fillColor, sunken ? (panel.sunken_opacity ?? 0.7) : (panel.fill_opacity ?? 0.9))
        : (sunken
            ? "#" + Modules.Theme.bevel.sunken_dark
            : "#" + Modules.Theme.bevel.raised_dark)
    border.width: soft ? (panel.border_width ?? 1) : 0
    border.color: soft
        ? withAlpha(Qt.color("#" + (panel.border_color ?? "ffffff")), panel.border_opacity ?? 0.7)
        : "transparent"

    // Top/left light edge
    Rectangle {
        visible: !root.soft
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: root.bevelWidth
        anchors.bottomMargin: root.bevelWidth
        color: root.sunken
            ? "#" + Modules.Theme.bevel.sunken_light
            : "#" + Modules.Theme.bevel.raised_light
    }

    // Inner fill, inset by bevel width on all sides, this is the
    // actual content background color.
    Rectangle {
        visible: !root.soft
        anchors.fill: parent
        anchors.margins: root.bevelWidth
        color: root.fillColor
    }

    default property alias content: contentItem.data
    Item {
        id: contentItem
        anchors.fill: parent
        anchors.margins: root.bevelWidth
    }
}
