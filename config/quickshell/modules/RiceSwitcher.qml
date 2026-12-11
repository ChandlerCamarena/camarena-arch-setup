import QtQuick
import Quickshell
import Quickshell.Io
import "." as Modules

// Toggled with Super+Delete (`qs ipc call ricepicker toggle`). Lists the
// rices under ~/.config/rices/ (any folder with a theme.json), opens on
// the active one, and runs switch.sh for the one picked.
// Keys: J/K or Up/Down move, Enter/Space/L apply, Esc/H close.
FocusScope {
    id: root
    property bool menuVisible: false
    property var riceList: []
    property string activeName: ""
    property int currentIndex: 0
    property bool switching: false

    implicitWidth: menuVisible ? panel.implicitWidth : 0
    implicitHeight: menuVisible ? panel.implicitHeight : 0

    onMenuVisibleChanged: {
        if (menuVisible) {
            selectActive()
            root.forceActiveFocus()
        }
    }

    function selectActive() {
        const i = riceList.indexOf(activeName)
        currentIndex = i >= 0 ? i : 0
    }

    // Collected whole with StdioCollector: we need the full list at once.
    Process {
        id: rawListProc
        command: ["sh", "-c", "for t in $HOME/.config/rices/*/theme.json; do [ -f \"$t\" ] && basename \"$(dirname \"$t\")\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.riceList = text.trim().split("\n").filter(s => s.length > 0)
                root.selectActive()
            }
        }
    }

    Process {
        id: activeProc
        command: ["sh", "-c", "cat $HOME/.config/rices/.active 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.activeName = text.trim()
                root.selectActive()
            }
        }
    }

    function doRefresh() {
        rawListProc.running = true
        activeProc.running = true
    }

    Component.onCompleted: doRefresh()

    function move(delta) {
        if (riceList.length === 0) return
        currentIndex = (currentIndex + delta + riceList.length) % riceList.length
    }

    function switchTo(name) {
        root.menuVisible = false
        if (switching || name === activeName) return
        switching = true
        switchProc.command = [Quickshell.env("HOME") + "/.config/rices/scripts/switch.sh", name]
        switchProc.running = true
    }

    Process {
        id: switchProc
        command: ["true"]
        onExited: (code, status) => {
            root.switching = false
            if (code !== 0) console.log("[RiceSwitcher] switch.sh exited with " + code)
            root.doRefresh()
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
            case Qt.Key_J:
            case Qt.Key_Down:
            case Qt.Key_Tab:
                move(1); event.accepted = true; break
            case Qt.Key_K:
            case Qt.Key_Up:
            case Qt.Key_Backtab:
                move(-1); event.accepted = true; break
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
            case Qt.Key_L:
                if (riceList.length > 0) switchTo(riceList[currentIndex])
                event.accepted = true
                break
            case Qt.Key_Escape:
            case Qt.Key_H:
                root.menuVisible = false
                event.accepted = true
                break
        }
    }

    Modules.BevelPanel {
        id: panel
        visible: root.menuVisible
        implicitWidth: content.implicitWidth + 32
        implicitHeight: content.implicitHeight + 32

        Column {
            id: content
            anchors.centerIn: parent
            spacing: 10

            Text {
                text: "RICES"
                color: "#" + Modules.Theme.colors.coral
                font.family: Modules.Theme.font.family
                font.pixelSize: 14
            }

            Repeater {
                model: root.riceList

                Modules.BevelPanel {
                    width: 220
                    height: 34
                    sunken: index === root.currentIndex

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: index === root.currentIndex
                            ? "#" + Modules.Theme.colors.coral
                            : "#" + Modules.Theme.colors.fg
                        font.family: Modules.Theme.font.family
                        font.pixelSize: 13
                    }

                    // Marks the rice that is active now
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: modelData === root.activeName
                        text: "active"
                        color: "#" + Modules.Theme.colors.fg_subtle
                        font.family: Modules.Theme.font.family
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.currentIndex = index
                        onClicked: root.switchTo(modelData)
                    }
                }
            }
        }
    }
}
