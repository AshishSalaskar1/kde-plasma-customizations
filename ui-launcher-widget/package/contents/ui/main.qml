import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    width: 640
    height: 480
    Layout.minimumWidth: 24
    Layout.minimumHeight: 24

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
        }
    }

    fullRepresentation: Item {
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            onDoubleClicked: {
                const path = Plasmoid.configuration.appDesktopId.trim()
                if (path.length > 0) {
                    executable.connectSource("kioclient exec 'file://" + path + "'")
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: Plasmoid.configuration.showLabel
                     && Plasmoid.configuration.labelText.length > 0
            width: Math.min(Math.max(parent.width - 16, 0), 360)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#f8fafc"
            font.pixelSize: 14
            text: Plasmoid.configuration.labelText
            style: Text.Outline
            styleColor: "#111827"
        }
    }
}