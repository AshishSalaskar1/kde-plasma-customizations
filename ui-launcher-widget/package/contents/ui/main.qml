import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    width: 640
    height: 480
    Layout.minimumWidth: 24
    Layout.minimumHeight: 24

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    fullRepresentation: Item {
        anchors.fill: parent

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