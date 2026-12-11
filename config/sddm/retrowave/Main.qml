import QtQuick 2.0
import SddmComponents 2.0
import "./components"

Rectangle {
  id: root

  // Colors and font come from theme.conf, written from the active rice's
  // theme.json by rices/scripts/sddm-sync.sh on every rice switch. INI
  // treats "#" as a comment, so the file holds bare hex. The literals
  // here are retrowave's, used only if theme.conf is missing a key.
  function hex(v, fallback) { return v ? "#" + v : fallback }
  property color bg          : hex(config.bg,      "#0d0f1a")
  property color surface     : hex(config.surface, "#1e2060")
  property color coral       : hex(config.accent,  "#e8505b")
  property color purple      : hex(config.accent2, "#9b6eb5")
  property color fg          : hex(config.fg,      "#c8cae8")
  property color fg_dim      : hex(config.fg_dim,  "#8890b8")
  property color success     : hex(config.success, "#06afc7")
  property color failure     : hex(config.failure, "#ff3fa4")
  property color field       : hex(config.field,   "#141729")
  property color edge        : hex(config.border,  "#2e3280")
  property color warn        : hex(config.warning, "#f0a050")
  function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
  // Light rices draw dark text, which vanishes on a dark wallpaper: they
  // get a backdrop behind the text that sits straight on the wallpaper.
  readonly property real backdrop: config.backdrop ? Number(config.backdrop) : 0
  property string fontFamily : config.font ? config.font : "Departure Mono"

  readonly property int unit : 64

  LayoutMirroring.enabled: Qt.locale().textDirection == Qt.RightToLeft
  LayoutMirroring.childrenInherit: true

  TextConstants { id: textConstants }


  Connections {
    target: sddm
    onLoginSucceeded: {
      prompt_txt.color = success
      prompt_txt.text  = textConstants.loginSucceeded
    }
    onLoginFailed: {
      prompt_txt.color = failure
      prompt_txt.text  = textConstants.loginFailed
      anim_failure.start()
    }
  }

  signal tryLogin()
  onTryLogin: {
    sddm.login(username_field.text, password_field.text, session_box.index)
  }

  Image {
    anchors.fill: parent
    source: "wallpaper.png"
    fillMode: Image.PreserveAspectCrop
  }

  Rectangle {
    anchors.fill: parent
    color: "#000000"
    opacity: 0.15
  }

  Rectangle {
    id: login_box
    width:  unit * 6
    height: unit * 5.5
    anchors.right: parent.right
    anchors.rightMargin: parent.width * 0.08
    anchors.verticalCenter: parent.verticalCenter

    color  : alpha(bg, 0.88)
    radius : 4
    border.color: coral
    border.width: 1

    Text {
      id: user_label
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.margins: 16
      text: textConstants.userName
      color: fg_dim
      font.family: root.fontFamily
      font.pixelSize: 14
    }

    TextBox {
      id: username_field
      anchors.top: user_label.bottom
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 16
      height: unit * 0.75

      color      : alpha(field, 0.9)
      borderColor: alpha(edge, 0.8)
      focusColor : coral
      hoverColor : purple
      textColor  : fg

      font.family   : root.fontFamily
      font.pixelSize: 16

      KeyNavigation.tab: password_field
    }

    Text {
      id: pass_label
      anchors.top: username_field.bottom
      anchors.left: parent.left
      anchors.margins: 16
      text: textConstants.password
      color: fg_dim
      font.family: root.fontFamily
      font.pixelSize: 14
    }

    PasswordBox {
      id: password_field
      anchors.top: pass_label.bottom
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 16
      height: unit * 0.75

      color      : alpha(field, 0.9)
      borderColor: alpha(edge, 0.8)
      focusColor : coral
      hoverColor : purple
      textColor  : fg

      image: "images/ic_warning_white_24px.svg"
      tooltipEnabled: true
      tooltipText: textConstants.capslockWarning
      tooltipFG: fg
      tooltipBG: surface

      font.family   : root.fontFamily
      font.pixelSize: 16

      KeyNavigation.tab: login_btn

      Keys.onPressed: {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          root.tryLogin()
          event.accepted = true
        }
      }
    }

    Button {
      id: login_btn
      anchors.bottom: parent.bottom
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: 16
      height: unit * 0.75

      text     : textConstants.login
      color    : coral
      textColor: bg

      borderColor : coral
      pressedColor: purple
      activeColor : coral

      font.family   : root.fontFamily
      font.pixelSize: 16
      font.weight   : Font.DemiBold

      KeyNavigation.tab: session_box
      KeyNavigation.backtab: password_field

      onClicked: root.tryLogin()

      Keys.onPressed: {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          root.tryLogin()
          event.accepted = true
        }
      }
    }
  }

  ComboBox {
    id: session_box
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.margins: 24
    width: unit * 3
    height: unit * 0.6

    model: sessionModel
    index: sessionModel.lastIndex

    color      : alpha(bg, 0.85)
    borderColor: alpha(edge, 0.5)
    focusColor : coral
    hoverColor : purple
    textColor  : fg
    menuColor  : surface

    font.family   : root.fontFamily
    font.pixelSize: 13

    arrowIcon : "images/ic_arrow_drop_down_white_24px.svg"
    arrowColor: fg_dim

    KeyNavigation.tab: login_btn
  }

  Rectangle {
    visible: root.backdrop > 0
    anchors.fill: power_row
    anchors.margins: -8
    radius: 8
    color: alpha(bg, root.backdrop)
  }

  Row {
    id: power_row
    anchors.bottom: parent.bottom
    anchors.right: parent.right
    anchors.margins: 24
    spacing: 12

    SpButton {
      height: unit * 0.6
      width : unit * 3

      font.family: root.fontFamily
      label      : textConstants.reboot
      labelColor : fg
      icon       : "images/ic_refresh_white_24px.svg"
      iconColor  : fg_dim
      hoverIconColor  : warn
      hoverLabelColor : warn

      onClicked: sddm.reboot()
    }

    SpButton {
      height: unit * 0.6
      width : unit * 3

      font.family: root.fontFamily
      label      : textConstants.shutdown
      labelColor : fg
      icon       : "images/ic_power_settings_new_white_24px.svg"
      iconColor  : fg_dim
      hoverIconColor  : coral
      hoverLabelColor : coral

      onClicked: sddm.powerOff()
    }
  }

  Rectangle {
    visible: root.backdrop > 0
    anchors.fill: prompt_txt
    anchors.leftMargin: -10
    anchors.rightMargin: -10
    anchors.topMargin: -4
    anchors.bottomMargin: -4
    radius: 6
    color: alpha(bg, root.backdrop)
  }

  Text {
    id: prompt_txt
    anchors.horizontalCenter: login_box.horizontalCenter
    anchors.bottom: login_box.top
    anchors.bottomMargin: 12
    text : textConstants.prompt
    color: fg_dim
    font.family   : root.fontFamily
    font.pixelSize: 14

    SequentialAnimation on color {
      id: anim_failure
      running: false
      ColorAnimation { from: failure; to: "transparent"; duration: 1500 }
      onStopped: {
        password_field.text = ""
        prompt_txt.color = fg_dim
        prompt_txt.text  = textConstants.prompt
      }
    }
  }

  Component.onCompleted: {
    if (username_field.text === "")
      username_field.focus = true
    else
      password_field.focus = true
  }
}
