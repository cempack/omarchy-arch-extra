import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "io.github.cempack.arch-extra"
  ipcTarget: "io.github.cempack.arch-extra"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property bool openedFromHotkey: false
  property string statusText: ""
  property bool editingPackages: false

  readonly property var barIdentity: hostWidget || root
  readonly property color contentForeground: bar ? bar.foreground : Color.foreground
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property string repo: Model.normalizeRepo(setting("repo", "extra"))
  readonly property string arch: Model.normalizeArch(setting("arch", "x86_64"))
  readonly property string helperPath: Model.localPathFromUrl(Qt.resolvedUrl("install-from-arch"))

  function open() {
    openedFromHotkey = false
    setCenterHoverRevealSuppressed(false)
    statusText = ""
    root.controller.show()
    startEditing()
  }

  function openFromHotkey() {
    openedFromHotkey = true
    statusText = ""
    root.controller.show()
    startEditing()
    Qt.callLater(function() {
      if (root.opened) setCenterHoverRevealSuppressed(true)
    })
  }

  function close() {
    setCenterHoverRevealSuppressed(false)
    editingPackages = false
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.openFromHotkey()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function setCenterHoverRevealSuppressed(value) {
    if (root.bar && "centerHoverRevealSuppressed" in root.bar)
      root.bar.centerHoverRevealSuppressed = value
  }

  function startEditing() {
    editingPackages = true
    Qt.callLater(function() {
      if (!packageField) return
      packageField.selectAll()
      packageField.forceActiveFocus()
    })
  }

  function launchInstall() {
    var parsed = Model.parsePackageNames(packageField.text)
    if (!parsed.ok) {
      statusText = parsed.error
      return
    }
    if (launchProc.running) {
      statusText = "An install terminal is already open"
      return
    }
    var command = Model.installCommand(root.helperPath, root.repo, root.arch, parsed.names)
    if (command.length === 0) {
      statusText = "Could not build a safe install command"
      return
    }
    statusText = ""
    launchProc.command = command
    launchProc.running = true
    root.close()
  }

  Process {
    id: launchProc
    running: false
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: true
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(420))
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: root.editingPackages
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: content
        width: parent.width
        spacing: Style.space(12)

        Text {
          width: parent.width
          text: "Official Arch"
          color: root.contentForeground
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Text {
          width: parent.width
          text: "Install live official Arch packages. Other packages stay on Omarchy's delayed mirror."
          color: Qt.darker(root.contentForeground, 1.45)
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }

        TextField {
          id: packageField
          width: parent.width
          placeholderText: "ollama ollama-cuda"
          foreground: root.contentForeground
          font.family: root.contentFontFamily

          Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
              root.close()
              event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
              root.launchInstall()
              event.accepted = true
            }
          }
        }

        Row {
          width: parent.width
          spacing: Style.space(8)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - installButton.width - parent.spacing
            text: root.statusText !== "" ? root.statusText : ("Repo " + root.repo + " / " + root.arch)
            color: root.statusText !== "" ? (root.bar && root.bar.urgent ? root.bar.urgent : Color.urgent) : Qt.darker(root.contentForeground, 1.5)
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.bodySmall
            wrapMode: Text.WordWrap
          }

          Rectangle {
            id: installButton
            width: Style.space(88)
            height: Style.space(32)
            radius: Style.cornerRadius
            color: installMouse.containsMouse
              ? Style.hoverFillFor(root.contentForeground, Color.accent)
              : Qt.rgba(root.contentForeground.r, root.contentForeground.g, root.contentForeground.b, 0.12)

            Text {
              anchors.centerIn: parent
              text: "Install"
              color: root.contentForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.body
              font.bold: true
            }

            MouseArea {
              id: installMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.launchInstall()
            }
          }
        }

        Text {
          width: parent.width
          text: "A terminal asks for your sudo password, then runs pacman -U from geo.mirror.pkgbuild.com."
          color: Qt.darker(root.contentForeground, 1.7)
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }
      }
    }
  }
}
