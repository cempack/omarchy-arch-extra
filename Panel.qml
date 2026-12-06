import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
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
  readonly property color contentForeground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color urgent: bar && bar.urgent ? bar.urgent : Commons.Color.urgent
  readonly property color dim: Qt.darker(contentForeground, 1.55)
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
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(380))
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

        PanelHero {
          width: parent.width
          title: "Official Arch"
          meta: root.repo + " · " + root.arch
          foreground: root.contentForeground
          fontFamily: root.contentFontFamily
          iconComponent: Component {
            Text {
              text: "󰏖"
              textFormat: Text.PlainText
              color: root.contentForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.display
            }
          }
        }

        Caption {
          width: parent.width
          text: "Installs the live build from the official Arch mirror. Everything else stays on Omarchy's mirror."
          wrapMode: Text.WordWrap
        }

        TextField {
          id: packageField
          width: parent.width
          placeholderText: "ollama ollama-cuda"
          foreground: root.contentForeground
          font.family: root.contentFontFamily
          onTextChanged: root.statusText = ""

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

        // What went wrong, next to the field it is about.
        Caption {
          visible: root.statusText !== ""
          width: parent.width
          text: root.statusText
          color: root.urgent
          wrapMode: Text.WordWrap
        }

        RowLayout {
          width: parent.width
          spacing: Style.space(10)

          Caption {
            Layout.fillWidth: true
            text: "A terminal asks for your sudo password, then runs pacman -U."
            wrapMode: Text.WordWrap
          }

          Button {
            Layout.alignment: Qt.AlignVCenter
            text: "Install"
            iconText: "󰇚"
            tooltipText: "Enter"
            selected: true
            bordered: true
            foreground: root.contentForeground
            fontFamily: root.contentFontFamily
            onClicked: root.launchInstall()
          }
        }
      }
    }
  }

  component Caption: Text {
    textFormat: Text.PlainText
    color: root.dim
    font.family: root.contentFontFamily
    font.pixelSize: Style.font.caption
  }
}
