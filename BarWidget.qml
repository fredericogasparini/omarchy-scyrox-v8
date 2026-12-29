import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "fred.scyrox-v8"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property var mouse: ({ connected: false })
  property bool popupOpen: false
  readonly property bool online: mouse.connected === true
  readonly property string ctl: Qt.resolvedUrl("scyrox-ctl").toString().replace("file://", "")
  readonly property string summary: !online ? strings.t("offline")
    : strings.t(mouse.charging ? "charging" : "battery").arg(mouse.battery)

  function close() { popupOpen = false }
  function run(args) {
    if (proc.running) return
    proc.command = [ctl].concat(args.map(String))
    proc.running = true
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: proc
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.mouse = JSON.parse(text) } catch (e) { root.mouse = { connected: false } }
      }
    }
  }

  Timer {
    interval: 60000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: root.run(["status"])
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰍽"
    active: root.online && !root.mouse.charging && root.mouse.battery <= 15
    tooltipText: root.summary
    onPressed: {
      root.popupOpen = !root.popupOpen
      if (root.popupOpen) root.run(["status"])
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    width: parent.width
    wrapMode: Text.WordWrap
  }

  component Choice: Column {
    id: choice
    property string label
    property var values: []
    property string current
    signal picked(string value)
    width: parent.width
    spacing: Style.space(4)
    Label { text: choice.label }
    ButtonGroup {
      options: choice.values.map(function(v) { return { value: String(v), label: String(v) } })
      value: choice.current
      foreground: Commons.Color.popups.text
      background: Commons.Color.popups.background
      onChanged: function(v) { choice.picked(v) }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(360))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      PanelHero {
        title: "Scyrox V8"
        meta: !root.online ? "" : [strings.t(root.mouse.wired ? "wired" : "wireless"),
          root.mouse.battery + "%", root.mouse.volts ? Commons.I18n.formatNumber(root.mouse.volts, 2) + " V" : ""].filter(Boolean).join(" · ")
        foreground: Commons.Color.popups.text
        iconComponent: Text {
          textFormat: Text.PlainText
          text: !root.online ? "󰍾" : root.mouse.charging ? "󰂄" : "󰁺󰁻󰁼󰁽󰁾󰁿󰂀󰂁󰂂󰁹".substr(2 * Math.max(0, Math.min(9, Math.ceil(root.mouse.battery / 10) - 1)), 2)
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.display
        }
        trailingControl: Column {
          visible: root.online
          Text {
            textFormat: Text.PlainText
            anchors.right: parent.right
            text: (root.mouse.dpi || [])[root.mouse.stage - 1] || ""
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.display
            font.bold: true
          }
          Text {
            textFormat: Text.PlainText
            anchors.right: parent.right
            text: "DPI"
            color: Qt.darker(Commons.Color.popups.text, 1.4)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            font.bold: true
          }
        }
      }

      Label { visible: !root.online; text: strings.t("offline") }

      Rectangle {
        visible: root.online
        width: parent.width
        height: Style.space(6)
        radius: height / 2
        color: Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent)
        Rectangle {
          anchors.left: parent.left
          width: parent.width * Math.max(0, Math.min(100, root.mouse.battery || 0)) / 100
          height: parent.height
          radius: parent.radius
          color: Commons.Color.popups.text
        }
      }

      PanelSeparator { width: parent.width }

      Column {
        visible: root.online
        width: parent.width
        spacing: Style.space(10)

        Choice {
          label: strings.t("profile")
          values: [1, 2, 3, 4]
          current: String(root.mouse.profile)
          onPicked: v => root.run(["profile", v])
        }
        Item {
          width: parent.width
          height: Math.max(stageLabel.implicitHeight, stageButtons.implicitHeight)
          Label { id: stageLabel; text: strings.t("stage"); width: implicitWidth; anchors.verticalCenter: parent.verticalCenter }
          Row {
            id: stageButtons
            anchors.right: parent.right
            spacing: Style.space(4)
            Button {
              text: "−"; bordered: true; foreground: Commons.Color.popups.text
              enabled: root.mouse.stages > 1
              onClicked: root.run(["stages", root.mouse.stages - 1])
            }
            Button {
              text: "+"; bordered: true; foreground: Commons.Color.popups.text
              enabled: root.mouse.stages < 5
              onClicked: root.run(["stages", root.mouse.stages + 1])
            }
          }
        }
        ButtonGroup {
          options: (root.mouse.dpi || []).map((dpi, i) => ({ value: String(i + 1), label: String(dpi) }))
          value: String(root.mouse.stage)
          foreground: Commons.Color.popups.text
          background: Commons.Color.popups.background
          onChanged: v => root.run(["stage", v])
        }
        Label { text: strings.t("dpi").arg(slider.dragging ? Math.round(slider.liveValue / 50) * 50 : slider.value) }
        PanelSlider {
          id: slider
          width: parent.width
          bar: root.bar
          minimum: 50; maximum: 26000; step: 50; integer: true
          value: (root.mouse.dpi || [])[root.mouse.stage - 1] || 50
          onReleased: v => root.run(["dpi", root.mouse.stage, Math.round(v / 50) * 50])
        }
        Dropdown {
          width: parent.width
          label: strings.t("rate")
          options: [125, 250, 500, 1000, 2000, 4000, 8000].map(hz => ({ value: String(hz), label: hz + " Hz" }))
          value: String(root.mouse.rate)
          onChanged: v => root.run(["rate", v])
        }
        Choice {
          label: strings.t("lod")
          values: ["0.7", "1", "2"]
          current: String(root.mouse.lod)
          onPicked: v => root.run(["lod", v])
        }
        Row {
          width: parent.width
          spacing: Style.space(10)
          Dropdown {
            width: (parent.width - parent.spacing) / 2
            label: strings.t("sleep")
            options: [["1", "10 s"], ["3", "30 s"], ["6", "1 min"], ["30", "5 min"], ["60", "10 min"], ["180", "30 min"]]
              // a value stored outside the list (15 min) is shown readably until changed
              .concat([1, 3, 6, 30, 60, 180, undefined].includes(root.mouse.sleep) ? [] : [[String(root.mouse.sleep), root.mouse.sleep / 6 + " min"]])
              .map(o => ({ value: o[0], label: o[1] }))
            value: String(root.mouse.sleep)
            enabled: root.mouse.performance !== 1
            opacity: enabled ? 1 : 0.5
            onChanged: v => root.run(["sleep", v])
          }
          Dropdown {
            width: (parent.width - parent.spacing) / 2
            label: strings.t("debounce")
            options: [0, 1, 2, 4, 8, 15, 20].map(ms => ({ value: String(ms), label: ms + " ms" }))
            value: String(root.mouse.debounce)
            onChanged: v => root.run(["debounce", v])
          }
        }
        Label { text: strings.t("angle").arg(angle.dragging ? Math.round(angle.liveValue) : angle.value) }
        PanelSlider {
          id: angle
          width: parent.width
          bar: root.bar
          minimum: -30; maximum: 30; step: 1; integer: true
          value: root.mouse.angle || 0
          onReleased: v => root.run(["angle", Math.round(v)])
        }
        Flow {
          width: parent.width
          spacing: Style.space(6)
          Repeater {
            // 20K only exists in highest performance mode, as in the web driver
            model: ["motion-sync", "angle-snap", "ripple", "performance"].concat(root.mouse.performance === 1 ? ["20k"] : [])
            Button {
              required property string modelData
              text: strings.t(modelData)
              bordered: true
              selected: root.mouse[modelData] === 1
              foreground: Commons.Color.popups.text
              onClicked: root.run([modelData, selected ? 0 : 1])
            }
          }
        }
      }
      Button {
        text: strings.t("more") + " ↗"
        width: parent.width
        bordered: true
        foreground: Commons.Color.popups.text
        onClicked: { Qt.openUrlExternally("https://scyrox.net"); root.close() }
      }
    }
  }
}
