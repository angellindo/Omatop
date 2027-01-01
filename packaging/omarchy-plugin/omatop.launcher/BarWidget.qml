import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Zero-polling bar/tray widget for OmaTop: no timers and no background processes.
// Closing OmaTop exits the app completely (0 MB RAM, 0% CPU, 0 polling).
BarWidget {
  id: root
  moduleName: "omatop.launcher"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false

  function close() {
    popupOpen = false
  }

  function openOrFocus() {
    popupOpen = false
    if (!root.bar) return
    root.bar.run(
      "if hyprctl clients -j 2>/dev/null | grep -qiE '\"class\":\\s*\"(org\\.omarchy\\.omatop|omatop|OmaTop)\"'; then " +
      "hyprctl dispatch focuswindow 'class:^(org\\.omarchy\\.omatop|omatop|OmaTop)$' >/dev/null 2>&1; " +
      "else " +
      "if [ -x \"$HOME/.local/bin/omatop\" ]; then setsid -f \"$HOME/.local/bin/omatop\" >/dev/null 2>&1; " +
      "else setsid -f omatop >/dev/null 2>&1; fi; " +
      "fi"
    )
  }

  function closeOmatop() {
    popupOpen = false
    if (!root.bar) return
    root.bar.run("hyprctl dispatch closewindow 'class:^(org\\.omarchy\\.omatop|omatop|OmaTop)$' >/dev/null 2>&1 || true")
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Nerd Font md-pulse (U+F0430) matching OmaTop's Activity logo
    text: "\u{F0430}"
    slotSize: Style.bar.statusSlot
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.popupOpen = !root.popupOpen
      } else {
        root.openOrFocus()
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(220))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        text: strings.t("title")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      Text {
        textFormat: Text.PlainText
        text: strings.t("subtitle")
        color: Commons.Color.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        wrapMode: Text.WordWrap
        width: parent.width
      }

      Item { width: 1; height: Style.space(2) }

      Button {
        width: parent.width
        text: strings.t("openOrFocus")
        onClicked: root.openOrFocus()
      }

      Button {
        width: parent.width
        text: strings.t("closeApp")
        onClicked: root.closeOmatop()
      }
    }
  }
}
