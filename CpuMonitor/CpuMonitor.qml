import QtQuick
import QtQuick.Effects
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

BasePill {
    id: root

    property bool showPercentage: true
    property bool showIcon: true
    property var popoutService: null
    property var widgetData: null
    property bool minimumWidth: (widgetData && widgetData.minimumWidth !== undefined) ? widgetData.minimumWidth : true
    readonly property var hoverPopoutLoader: popoutService?.processListPopoutLoader ?? null
    property string registeredAliasScreen: ""

    Component.onCompleted: {
        DgopService.addRef(["cpu"]);
        syncNativeWidgetAlias();
    }
    Component.onDestruction: {
        unregisterNativeWidgetAlias();
        DgopService.removeRef(["cpu"]);
    }

    onParentScreenChanged: syncNativeWidgetAlias()

    content: Component {
        Item {
            implicitWidth: root.isVerticalOrientation ? (root.widgetThickness - root.horizontalPadding * 2) : cpuContent.implicitWidth
            implicitHeight: root.isVerticalOrientation ? cpuColumn.implicitHeight : cpuContent.implicitHeight

            Item {
                id: waterBg
                width: root.visualWidth
                height: root.visualHeight
                anchors.centerIn: parent

                Rectangle {
                    id: waterMask
                    anchors.fill: parent
                    radius: height / 2
                    visible: false
                    layer.enabled: true
                }

                Item {
                    id: waveContainer
                    anchors.fill: parent
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: waterMask
                    }

                // Secondary organic wave
                Rectangle {
                    width: parent.width * 2.2
                    height: parent.width * 2.2
                    x: -parent.width / 2.2 + parent.width * 0.1

                    property real fillValue: (DgopService.cpuUsage || 0) / 100.0
                    y: (waterBg.height + 20) - fillValue * (waterBg.height + 40)
                    Behavior on y { NumberAnimation { duration: 1000; easing.type: Easing.OutCubic } }

                    radius: width * 0.43
                    color: {
                        let baseColor = Theme.primary;
                        if (DgopService.cpuUsage > 80) baseColor = Theme.tempDanger;
                        else if (DgopService.cpuUsage > 60) baseColor = Theme.tempWarning;
                        return Theme.withAlpha(baseColor, 0.15);
                    }

                    RotationAnimation on rotation {
                        from: 360
                        to: 0
                        duration: 4500
                        loops: Animation.Infinite
                        running: root.visible
                    }
                }

                // Primary base wave
                Rectangle {
                    width: parent.width * 2
                    height: parent.width * 2
                    x: -parent.width / 2

                    property real fillValue: (DgopService.cpuUsage || 0) / 100.0
                    y: (waterBg.height + 15) - fillValue * (waterBg.height + 30)
                    Behavior on y { NumberAnimation { duration: 1000; easing.type: Easing.OutCubic } }

                    radius: width * 0.40 // Squircle for wave
                    color: {
                        let baseColor = Theme.primary;
                        if (DgopService.cpuUsage > 80) baseColor = Theme.tempDanger;
                        else if (DgopService.cpuUsage > 60) baseColor = Theme.tempWarning;
                        return Theme.withAlpha(baseColor, 0.25);
                    }

                    RotationAnimation on rotation {
                        from: 0
                        to: 360
                        duration: 3500
                        loops: Animation.Infinite
                        running: root.visible
                    }
                }
                } // <--- CLOSE waveContainer
            }

            Column {
                id: cpuColumn
                visible: root.isVerticalOrientation
                anchors.centerIn: parent
                spacing: 1

                DankIcon {
                    name: "memory"
                    size: Theme.barIconSize(root.barThickness, undefined, root.barConfig?.maximizeWidgetIcons, root.barConfig?.iconScale)
                    color: {
                        if (DgopService.cpuUsage > 80) {
                            return Theme.tempDanger;
                        }

                        if (DgopService.cpuUsage > 60) {
                            return Theme.tempWarning;
                        }

                        return Theme.widgetIconColor;
                    }
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                StyledText {
                    text: {
                        if (DgopService.cpuUsage === undefined || DgopService.cpuUsage === null || DgopService.cpuUsage === 0) {
                            return "--";
                        }

                        return DgopService.cpuUsage.toFixed(0);
                    }
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    color: Theme.widgetTextColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }

            Item {
                id: cpuContent
                visible: !root.isVerticalOrientation
                anchors.centerIn: parent

                implicitWidth: cpuIcon.width
                implicitHeight: root.widgetThickness - root.horizontalPadding * 2

                DankIcon {
                    id: cpuIcon
                    name: "memory"
                    size: Theme.barIconSize(root.barThickness, -4, root.barConfig?.maximizeWidgetIcons, root.barConfig?.iconScale)
                    color: {
                        if (DgopService.cpuUsage > 80) {
                            return Theme.tempDanger;
                        }
                        if (DgopService.cpuUsage > 60) {
                            return Theme.tempWarning;
                        }
                        return Theme.widgetIconColor;
                    }
                    anchors.centerIn: parent

                    opacity: root.isMouseHovered ? 0 : 1
                    transform: Translate {
                        y: root.isMouseHovered ? -10 : 0
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                Item {
                    id: textBox
                    anchors.centerIn: parent

                    implicitWidth: root.minimumWidth ? Math.max(cpuBaseline.width, cpuCurrent.width) : cpuCurrent.width
                    implicitHeight: cpuText.implicitHeight

                    width: implicitWidth
                    height: implicitHeight

                    opacity: root.isMouseHovered ? 1 : 0
                    transform: Translate {
                        y: root.isMouseHovered ? 0 : 10
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }
                    Behavior on opacity { NumberAnimation { duration: 200 } }

                    StyledTextMetrics {
                        id: cpuBaseline
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        text: "100%"
                    }

                    StyledTextMetrics {
                        id: cpuCurrent
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        text: cpuText.text
                    }

                    StyledText {
                        id: cpuText
                        text: {
                            const v = DgopService.cpuUsage;
                            if (v === undefined || v === null || v === 0) {
                                return "--%";
                            }
                            return v.toFixed(0) + "%";
                        }
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        color: Theme.widgetTextColor

                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideNone
                    }
                }
            }
        }
    }

    property bool pendingProcessListRequest: false

    Connections {
        target: root.hoverPopoutLoader
        enabled: !!target

        function onLoaded() {
            root.finishPendingProcessListRequest();
        }
    }

    function syncNativeWidgetAlias() {
        const screenName = root.parentScreen?.name || "";
        if (screenName === registeredAliasScreen)
            return;
        unregisterNativeWidgetAlias();
        if (!screenName)
            return;
        BarWidgetService.registerWidget("cpuUsage", screenName, root);
        registeredAliasScreen = screenName;
    }

    function unregisterNativeWidgetAlias() {
        if (registeredAliasScreen === "")
            return;
        BarWidgetService.unregisterWidget("cpuUsage", registeredAliasScreen, root);
        registeredAliasScreen = "";
    }

    function resolveProcessListPopout() {
        return hoverPopoutLoader?.item ?? popoutService?.processListPopout ?? null;
    }

    function positionProcessListPopout(popout) {
        const globalPos = root.visualContent.mapToItem(null, 0, 0);
        const screen = root.parentScreen || Screen;
        const barPosition = root.axis?.edge === "left" ? 2 : (root.axis?.edge === "right" ? 3 : (root.axis?.edge === "top" ? 0 : 1));
        const pos = SettingsData.getPopupTriggerPosition(globalPos, screen, root.barThickness, root.visualWidth, root.barSpacing, barPosition, root.barConfig);
        popout.setBarContext?.(barPosition, root.barConfig?.bottomGap ?? 0);
        popout.setTriggerPosition?.(pos.x, pos.y, pos.width, root.section, screen, barPosition, root.barThickness, root.barSpacing, root.barConfig);
    }

    function finishProcessListRequest(popout) {
        positionProcessListPopout(popout);
        popout.prepareForTrigger?.("cpu", "click");
        PopoutManager.requestPopout(popout, undefined, "cpu");
    }

    function finishPendingProcessListRequest() {
        if (!pendingProcessListRequest)
            return;
        const popout = resolveProcessListPopout();
        if (!popout)
            return;
        pendingProcessListRequest = false;
        finishProcessListRequest(popout);
    }

    function requestProcessListPopout() {
        if (!hoverPopoutLoader)
            return;
        pendingProcessListRequest = true;
        hoverPopoutLoader.active = true;
        finishPendingProcessListRequest();
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onPressed: mouse => {
            root.triggerRipple(this, mouse.x, mouse.y);
            root.requestProcessListPopout();
        }
    }
}
