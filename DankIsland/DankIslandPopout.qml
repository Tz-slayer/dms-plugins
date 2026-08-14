pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets

DankPopout {
    id: root

    property real revealProgress: 0
    property string timeText: ""
    property string dateText: ""
    readonly property real contentOpacity: Math.max(0, Math.min(1, (revealProgress - 0.16) / 0.84))
    readonly property real contentScale: 0.92 + revealProgress * 0.08

    layerNamespace: "dms:plugins:dank-island"
    popupWidth: 360
    popupHeight: 220
    positioning: "center"
    animationDuration: Theme.popoutAnimationDuration
    animationScaleCollapsed: Math.max(0.36, Math.min(0.82, triggerWidth / Math.max(1, popupWidth)))
    animationOffset: Theme.spacingL
    animationEnterCurve: Theme.variantPopoutEnterCurve
    animationExitCurve: Theme.variantPopoutExitCurve
    suspendShadowWhileResizing: true
    contentHandlesKeys: true

    onShouldBeVisibleChanged: revealProgress = shouldBeVisible ? 1 : 0
    onBackgroundClicked: close()
    onPopoutClosed: revealProgress = 0

    function updateClock() {
        const now = new Date();
        timeText = Qt.formatTime(now, Qt.DefaultLocaleShortDate);
        dateText = Qt.formatDate(now, Qt.DefaultLocaleLongDate);
    }

    Behavior on revealProgress {
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.shouldBeVisible ? root.animationEnterCurve : root.animationExitCurve
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateClock()
    }

    content: Component {
        Item {
            id: islandContent

            implicitWidth: root.popupWidth
            implicitHeight: root.popupHeight
            focus: true
            clip: true
            opacity: root.contentOpacity
            scale: root.contentScale
            transformOrigin: Item.Center

            transform: Translate {
                y: (1 - root.revealProgress) * Theme.spacingL
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                }
            }

            Connections {
                target: root

                function onShouldBeVisibleChanged() {
                    if (root.shouldBeVisible) {
                        Qt.callLater(() => islandContent.forceActiveFocus());
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: Theme.spacingS

                DankIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "schedule"
                    size: Theme.iconSizeLarge
                    color: Theme.primary
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.timeText
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeXLarge * 2
                    font.weight: Font.DemiBold
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.dateText
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeMedium
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: I18n.tr("Clock", "Name of the initial Dank Island page")
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            Rectangle {
                id: closeButton

                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Theme.spacingM
                width: Theme.iconSizeLarge + Theme.spacingXS
                height: width
                radius: width / 2
                color: closeArea.containsMouse ? Theme.errorHover : "transparent"

                DankIcon {
                    anchors.centerIn: parent
                    name: "close"
                    size: Theme.iconSizeSmall
                    color: closeArea.containsMouse ? Theme.error : Theme.surfaceVariantText
                }

                MouseArea {
                    id: closeArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }
        }
    }
}
