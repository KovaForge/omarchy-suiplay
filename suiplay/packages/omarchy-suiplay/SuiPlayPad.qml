import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io

// The number pad of the login and lock screen on a SuiPlay0X1, with a full
// keyboard behind ABC. The two screens load it from here (pin-login.patch and
// pin-lock.patch) and keep the password themselves: this only says what was
// pressed. It draws its own keys, so nothing can cover them.
//
// Touch presses a key. The controller moves a frame over the keys (D-pad), A
// presses, B deletes, X changes between numbers and letters, Start is Enter.
Item {
  id: pad

  property string user
  // The password is being checked: keys do nothing.
  property bool busy: false
  // Wrong tries so far, to ask again whether the PIN is still on.
  property int tries: 0
  // How much is typed.
  property int length: 0
  // The last try was wrong, and the screen does not say so itself.
  property bool failed: false
  property color foreground: "white"
  property color background: "black"
  property color accent: "green"

  signal typed(string text)
  signal erase()
  signal submit()

  property bool full: false
  property bool shift: false
  property bool symbols: false
  // Shown once the controller is used.
  property bool framed: false
  property int row: 0
  property int column: 0
  property string pinState: "none"
  // A PIN is off: only the password opens now, so its keys come up.
  onPinStateChanged: if (pinState === "off") full = true
  // The number pad asks for the PIN, and a PIN is never shorter than six digits.
  // A shorter password of digits goes in with the keys behind ABC.
  readonly property bool pinMode: pinState === "set" && !full
  readonly property bool short: pinMode && length < 6

  readonly property bool landscape: width > height
  // Where the logo and the password field go, as offsets from the middle, and
  // how wide the logo may be, so that the keys cover neither.
  readonly property real shiftX: landscape && !full ? -width / 4 : 0
  readonly property real shiftY: !landscape ? -height * 0.28 : full ? -height * 0.3 : 0
  readonly property real room: landscape ? width * (full ? 0.4 : 0.42) : width - 80

  readonly property var numbers: [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["abc", "0", "erase"], ["enter"]]
  readonly property var letters: [
    "1234567890".split(""),
    (shift ? "QWERTYUIOP" : "qwertyuiop").split(""),
    (shift ? "ASDFGHJKL" : "asdfghjkl").split(""),
    ["shift"].concat((shift ? "ZXCVBNM" : "zxcvbnm").split(""), ["erase"]),
    ["symbols", "space", "123", "enter"]
  ]
  readonly property var marks: [
    "!@#$%^&*()".split(""),
    "-_=+[]{}\\|".split(""),
    ";:'\",.<>/?".split(""),
    ["`", "~", "erase"],
    ["symbols", "space", "123", "enter"]
  ]
  readonly property var rows: !full ? numbers : symbols ? marks : letters
  onRowsChanged: {
    row = Math.min(row, rows.length - 1)
    column = Math.min(column, rows[row].length - 1)
  }

  function label(key) {
    const names = { abc: "ABC", "123": "123", erase: "⌫", enter: "Enter", shift: "⇧", space: "Space" }
    if (key === "symbols") return symbols ? "abc" : "#+="
    return names[key] ?? key
  }

  function wide(key) {
    return key === "space" ? 4 : key === "enter" && full ? 2 : key === "shift" || key === "erase" && full ? 1.5 : 1
  }

  function press(key) {
    if (busy) return
    if (key === "abc") { full = true; row = 0; column = 0 }
    else if (key === "123") { full = false; shift = false; symbols = false; row = 0; column = 0 }
    else if (key === "shift") shift = !shift
    else if (key === "symbols") symbols = !symbols
    else if (key === "erase") erase()
    else if (key === "enter") { if (!short) submit() }
    else {
      typed(key === "space" ? " " : key)
      shift = false
    }
  }

  // One step of the frame. Rows differ in length, so up and down keep the
  // place across the row rather than its number.
  function move(x, y) {
    if (!framed) {
      framed = true
      return
    }
    const across = (column + 0.5) / rows[row].length
    const next = (row + y + rows.length) % rows.length
    column = y ? Math.min(rows[next].length - 1, Math.floor(across * rows[next].length))
      : (column + x + rows[row].length) % rows[row].length
    row = next
  }

  function controller(word) {
    if (word === "left") move(-1, 0)
    else if (word === "right") move(1, 0)
    else if (word === "up") move(0, -1)
    else if (word === "down") move(0, 1)
    else if (word === "a") { if (framed) press(rows[row][column]); else framed = true }
    else if (word === "b") { if (!busy) erase() }
    else if (word === "x") press(full ? "123" : "abc")
    else if (word === "start") press("enter")
  }

  // The desktop's keyboard, should it be up, would lie over these keys.
  Component.onCompleted: Quickshell.execDetached(["busctl", "--user", "call", "sm.puri.OSK0", "/sm/puri/OSK0", "sm.puri.OSK0", "SetVisible", "b", "false"])

  // Every screen has a pad, and one of them listens to the controller. Omarchy's
  // lock preview holds one too, hidden for the whole session: that one does not.
  readonly property bool listens: Window.visibility !== Window.Hidden && Quickshell.screens.length > 0 && Screen.name === Quickshell.screens[0].name
  onListensChanged: listener.running = listens

  // The controller goes away while InputPlumber restarts: keep trying.
  Timer {
    interval: 2000
    repeat: true
    running: pad.listens && !listener.running
    onTriggered: listener.running = true
  }

  Process {
    id: listener
    command: ["/usr/bin/omarchy-suiplay-dpad", "--pad"]
    stdout: SplitParser {
      onRead: data => pad.controller(data.trim())
    }
  }

  Process {
    id: status
    running: pad.user !== ""
    command: ["/usr/bin/omarchy-suiplay-pin", "status", pad.user]
    stdout: StdioCollector {
      onStreamFinished: pad.pinState = text.trim()
    }
  }
  onTriesChanged: status.running = true

  Item {
    id: panel
    x: pad.landscape && !pad.full ? pad.width / 2 : 0
    y: pad.landscape ? (pad.full ? pad.height * 0.45 : 0) : pad.height * 0.46
    width: pad.landscape && !pad.full ? pad.width / 2 : pad.width
    height: pad.height - y

    Column {
      id: keys

      readonly property real gap: pad.full ? 5 : 10
      readonly property real columns: pad.full ? 10 : 3
      // Numbers keep a pad's shape on a wide screen.
      readonly property real span: pad.full ? parent.width - 12 : Math.min(parent.width - 48, 460)
      readonly property real unit: (span - (columns - 1) * gap) / columns
      readonly property real tall: Math.min((parent.height - note.height - 24 - pad.rows.length * gap) / pad.rows.length, pad.full ? 64 : 88)

      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 12
      spacing: gap

      // Right over the keys, wherever those are.
      Text {
        id: note
        width: keys.span
        anchors.horizontalCenter: parent.horizontalCenter
        // Its room stays when it is empty, so the keys do not move.
        height: Math.max(28, implicitHeight + 8)
        text: pad.pinState === "off" ? "The PIN is off after 5 wrong tries. Type your password."
          : pad.failed ? (pad.pinState === "set" ? "Wrong PIN or password. Try again." : "Wrong password. Try again.")
          : pad.pinMode ? "Enter PIN, at least 6 digits" : ""
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        color: pad.failed && pad.pinState !== "off" ? "#ffb4c0" : pad.foreground
        font.pixelSize: 17
      }

      Repeater {
        model: pad.rows

        Row {
          id: line
          required property var modelData
          required property int index
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: keys.gap

          Repeater {
            model: line.modelData

            Rectangle {
              required property string modelData
              required property int index
              readonly property bool framed: pad.framed && pad.row === line.index && pad.column === index
              objectName: "key-" + modelData

              width: line.modelData.length === 1 ? keys.span : keys.unit * pad.wide(modelData) + keys.gap * (pad.wide(modelData) - 1)
              height: keys.tall
              radius: 6
              // Solid enough to be read over the lock screen's wallpaper.
              color: Qt.alpha(Qt.tint(pad.background, Qt.alpha(modelData === "enter" ? pad.accent : pad.foreground, touch.pressed ? 0.45 : modelData === "enter" ? 0.35 : 0.12)), 0.9)
              border.width: framed ? 3 : 0
              border.color: pad.accent
              opacity: pad.busy || modelData === "enter" && pad.short ? 0.4 : modelData === "shift" && pad.shift ? 0.7 : 1

              Text {
                anchors.centerIn: parent
                text: pad.label(parent.modelData)
                textFormat: Text.PlainText
                color: pad.foreground
                font.pixelSize: Math.round(Math.min(parent.height * 0.42, 30))
              }

              MouseArea {
                id: touch
                anchors.fill: parent
                // On the press, so that quick taps all count.
                onPressed: pad.press(parent.modelData)
              }
            }
          }
        }
      }
    }
  }
}
