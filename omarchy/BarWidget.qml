import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "local.secure-dns"
  implicitWidth: indicator.implicitWidth
  implicitHeight: indicator.implicitHeight
  property bool popupOpen: false
  property string dnsMode: "unknown"
  property bool failed: false
  function close() { popupOpen = false }
  function updateMode() { if (!status.running) status.running = true }
  function change(mode) {
    if (switcher.running) return;
    failed = false;
    switcher.command = ["/usr/bin/pkexec", "/usr/local/bin/secure-dns", mode];
    switcher.running = true;
  }
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  Component.onCompleted: updateMode()
  FileView {
    path: "/run/systemd/resolve/resolv.conf"
    watchChanges: true
    onFileChanged: {
      reload();
      settle.restart();
    }
  }
  Timer { id: settle; interval: 800; onTriggered: root.updateMode() }
  Process {
    id: status
    command: ["/usr/local/bin/secure-dns", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        const mode = text.trim();
        root.dnsMode = ["private", "hotel", "backup", "inactive"].includes(mode) ? mode : "unknown";
      }
    }
  }
  Process {
    id: switcher
    onExited: function(code) {
      root.failed = code !== 0;
      root.updateMode();
    }
  }
  WidgetButton {
    id: indicator
    anchors.fill: parent
    bar: root.bar
    text: strings.t(root.dnsMode + "Badge")
    tooltipText: strings.t(root.dnsMode)
    active: root.dnsMode !== "private"
    onPressed: function(button) {
      if (button === Qt.LeftButton) {
        root.updateMode();
        root.popupOpen = !root.popupOpen;
      }
    }
  }
  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(270))
    contentHeight: popup.fittedContentHeight(actions.implicitHeight)
    Column {
      id: actions
      width: parent.width
      spacing: Style.space(4)
      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: strings.t(root.dnsMode)
        wrapMode: Text.WordWrap
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Button { width: parent.width; text: strings.t("restore"); enabled: !switcher.running; onClicked: root.change("private") }
      Button { width: parent.width; text: strings.t("hotelAction"); enabled: !switcher.running && root.dnsMode !== "hotel"; onClicked: root.change("hotel") }
      Button { width: parent.width; text: strings.t("backupAction"); enabled: !switcher.running; onClicked: root.change("backup") }
      Button { width: parent.width; text: strings.t("failed"); visible: root.failed; enabled: false }
    }
  }
}
