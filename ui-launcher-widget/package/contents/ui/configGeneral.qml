import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Qt.labs.platform as Platform
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property alias cfg_editMode: editModeCheckBox.checked
    property alias cfg_showHotspotsInRunMode: showHotspotsInRunModeCheckBox.checked
    property alias cfg_appDesktopId: appDesktopIdField.text
    property alias cfg_showLabel: showLabelCheckBox.checked
    property alias cfg_labelText: labelTextField.text
    property alias cfg_defaultFillColor: defaultFillColorField.text
    property alias cfg_defaultFillOpacity: defaultFillOpacitySpinBox.value
    property alias cfg_defaultBorderColor: defaultBorderColorField.text
    property alias cfg_defaultBorderOpacity: defaultBorderOpacitySpinBox.value
    property alias cfg_defaultBorderWidth: defaultBorderWidthSpinBox.value
    property string cfg_hotspotsJson

    Platform.FileDialog {
        id: fileDialog
        title: i18n("Select Application")
        folder: "file:///usr/share/applications"
        nameFilters: ["Desktop entry files (*.desktop)", "All files (*)"]
        onAccepted: {
            var path = fileDialog.file.toString()
            if (path.startsWith("file://")) path = path.slice(7)
            appDesktopIdField.text = path
        }
    }

    RowLayout {
        Kirigami.FormData.label: i18n("Launch app:")
        spacing: Kirigami.Units.smallSpacing

        Controls.TextField {
            id: appDesktopIdField
            Layout.minimumWidth: Kirigami.Units.gridUnit * 16
            placeholderText: i18n("/usr/share/applications/app.desktop")
        }

        Controls.Button {
            icon.name: "folder-open"
            display: Controls.AbstractButton.IconOnly
            Controls.ToolTip.text: i18n("Browse for .desktop file…")
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.delay: 700
            onClicked: fileDialog.open()
        }
    }

    Controls.CheckBox {
        id: showLabelCheckBox
        Kirigami.FormData.label: i18n("Label:")
        text: i18n("Show label in edit mode")
    }

    Controls.TextField {
        id: labelTextField
        Kirigami.FormData.label: i18n("Label text:")
        enabled: showLabelCheckBox.checked
        placeholderText: i18n("Wallpaper Hotspot Launcher")
    }

    Controls.CheckBox {
        id: editModeCheckBox
        Kirigami.FormData.label: i18n("Edit mode:")
        text: i18n("Enabled")
    }

    Controls.CheckBox {
        id: showHotspotsInRunModeCheckBox
        Kirigami.FormData.label: i18n("Run mode visibility:")
        text: i18n("Show hotspots")
    }

    Controls.TextField {
        id: defaultFillColorField
        Kirigami.FormData.label: i18n("Fill color:")
        placeholderText: "#3b82f6"
    }

    Controls.SpinBox {
        id: defaultFillOpacitySpinBox
        Kirigami.FormData.label: i18n("Fill opacity:")
        from: 0
        to: 100
        stepSize: 1
        value: 16
        textFromValue: function(value) { return value + "%" }
        valueFromText: function(text) { return parseInt(text, 10) || 0 }
    }

    Controls.TextField {
        id: defaultBorderColorField
        Kirigami.FormData.label: i18n("Border color:")
        placeholderText: "#f59e0b"
    }

    Controls.SpinBox {
        id: defaultBorderOpacitySpinBox
        Kirigami.FormData.label: i18n("Border opacity:")
        from: 0
        to: 100
        stepSize: 1
        value: 80
        textFromValue: function(value) { return value + "%" }
        valueFromText: function(text) { return parseInt(text, 10) || 0 }
    }

    Controls.SpinBox {
        id: defaultBorderWidthSpinBox
        Kirigami.FormData.label: i18n("Border width:")
        from: 0
        to: 20
        stepSize: 1
        value: 2
    }
}
