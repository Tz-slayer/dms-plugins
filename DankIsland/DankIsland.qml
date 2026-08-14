pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property bool islandOpen: islandPopout.shouldBeVisible || islandPopout.isClosing

    function currentBarPosition() {
        switch (axis?.edge) {
        case "left":
            return 2;
        case "right":
            return 3;
        case "bottom":
            return 1;
        default:
            return 0;
        }
    }

    pillClickAction: (x, y, width, section, screen) => {
        islandPopout.setTriggerPosition(x, y, width, section, screen, root.currentBarPosition(), root.barThickness, root.barSpacing, root.barConfig);
        islandPopout.toggle();
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            opacity: root.islandOpen ? 0.72 : 1
            scale: root.islandOpen ? 0.96 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.shortDuration
                    easing.type: Theme.standardEasing
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Theme.mediumDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.expressiveCurves.standard
                }
            }

            DankIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "schedule"
                size: Theme.iconSizeSmall
                color: Theme.primary
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: islandPopout.timeText
                color: Theme.widgetTextColor
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }

    verticalBarPill: Component {
        DankIcon {
            name: "schedule"
            size: Theme.iconSizeSmall
            color: Theme.primary
        }
    }

    DankIslandPopout {
        id: islandPopout
    }
}
