/*
 * Vinilo Toggle — Plasma 6 port of the GNOME Shell extension vinilo@banar.local.
 *
 * Behaviour is deliberately identical to the original:
 *   click        -> run `vinilo-on` or `vinilo-off` depending on current state
 *   idle poll    -> run `vinilo-status`, which prints exactly "on" or "off"
 *   icon/colour  -> reflects the real link state, not the last click
 *
 * The optimistic flip on click is kept: the icon reacts immediately, then the
 * status poll corrects it if the command failed.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // ---- panel design standard (kept identical across every custom widget) ----
    readonly property int  uiIconSize: 15   // 30% under smallMedium; the tray is matched by thinning the panel
    readonly property real uiFontSize: 9   // matches the clock, measured at 26px tall
    readonly property int  uiGapInner: Kirigami.Units.smallSpacing

    property bool active: false
    property string fishBin: "fish"

    Plasma5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            var out = (data["stdout"] || "").trim();
            if (source.indexOf("vinilo-status") !== -1) {
                root.active = (out === "on");
            }
            disconnectSource(source);
        }

        function run(cmd) {
            // reconnect so an identical command fires again on every poll
            disconnectSource(cmd);
            connectSource(cmd);
        }
    }

    function refresh() { exec.run(fishBin + " -c vinilo-status"); }

    function toggle() {
        var fn = root.active ? "vinilo-off" : "vinilo-on";
        root.active = !root.active;          // optimistic, corrected by the next poll
        exec.run(fishBin + " -c " + fn);
        refreshTimer.restart();
    }

    Timer {
        id: refreshTimer
        interval: 1500
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    preferredRepresentation: compactRepresentation

    compactRepresentation: MouseArea {
        // Same padding formula the other panel applets use, so the gaps between
        // them read as one rhythm instead of three different ones.
        Layout.minimumWidth: root.uiIconSize + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: root.uiIconSize
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        onClicked: root.toggle()

        Kirigami.Icon {
            anchors.fill: parent
            // Ship the icons rather than naming a theme icon: the icon theme is
            // Adwaita, which does not carry media-optical-audio, and a missing
            // name renders as a blank square. These SVGs come straight from the
            // GNOME extension so the two look identical.
            source: Qt.resolvedUrl("../icons/" +
                    (root.active ? "vinyl-playing-symbolic.svg" : "vinyl-symbolic.svg"))
            active: parent.containsMouse
            // #57e389 is the green the GNOME extension used for the active state
            color: root.active ? "#57e389" : Kirigami.Theme.textColor
            isMask: true
        }

        PlasmaCore.ToolTipArea {
            anchors.fill: parent
            mainText: "Vinilo"
            subText: root.active ? "Loopback active — click to stop"
                                 : "Loopback stopped — click to start"
        }
    }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 12
        Layout.minimumHeight: Kirigami.Units.gridUnit * 6
        contentItem: ColumnLayout {
            PlasmaExtras.Heading { level: 4; text: "Vinilo" }
            PlasmaComponents.Label {
                text: root.active ? "Turntable loopback is ACTIVE" : "Turntable loopback is stopped"
            }
            PlasmaComponents.Button {
                text: root.active ? "Stop" : "Start"
                onClicked: root.toggle()
            }
        }
    }
}
