import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

BasePill {
    id: root

    function formatRate(bytesPerSec) {
        const kb = bytesPerSec / 1024;
        if (kb < 0.5)
            return "0.0 KB/s";
        if (kb < 9.95)          // 小于 9.95 KB/s → 显示 x.x
            return kb.toFixed(1) + " KB/s";
        if (kb < 99.5)          // 小于 99.5 KB/s → 显示 xx（整数）
            return kb.toFixed(0) + " KB/s";
        // ≥ 99.5 KB/s → 进位到 MB
        const mb = kb / 1024;
        if (mb < 9.95)
            return mb.toFixed(1) + " MB/s";
        if (mb < 99.5)
            return mb.toFixed(0) + " MB/s";
        // ≥ 99.5 MB/s → 进位到 GB
        const gb = mb / 1024;
        if (gb < 9.95)
            return gb.toFixed(1) + " GB/s";
        if (gb < 99.5)
            return gb.toFixed(0) + " GB/s";
        return "99 GB/s";        // 极限情况
    }

    Component.onCompleted: {
        DgopService.addRef(["network"]);
    }
    Component.onDestruction: {
        DgopService.removeRef(["network"]);
    }

    content: Component {
        Item {
            implicitWidth: root.isVerticalOrientation ? (root.widgetThickness - root.horizontalPadding * 2) : contentRow.implicitWidth
            implicitHeight: root.isVerticalOrientation ? contentColumn.implicitHeight : (root.widgetThickness - root.horizontalPadding * 2)

            Column {
                id: contentColumn
                anchors.centerIn: parent
                spacing: Theme.spacingXXS
                visible: root.isVerticalOrientation

                StyledText {
                    text: root.formatRate(DgopService.networkRxRate)  // ✅ 统一使用 formatRate
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    color: Theme.info
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                StyledText {
                    text: root.formatRate(DgopService.networkTxRate)  // ✅ 统一使用 formatRate
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    color: Theme.error
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }

            Row {
                id: contentRow
                anchors.centerIn: parent
                spacing: Theme.spacingS
                visible: !root.isVerticalOrientation

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingXS

                    StyledText {
                        text: "↓"
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        color: Theme.info
                    }

                    StyledText {
                        text: root.formatRate(DgopService.networkRxRate)  // ✅ 移除三元判断，移除多余参数
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        color: Theme.widgetTextColor
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap

                        StyledTextMetrics {
                            id: rxBaseline
                            font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                            text: "9.9 MB/s"
                        }
                        width: rxBaseline.width
                    }
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingXS

                    StyledText {
                        text: "↑"
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        color: Theme.error
                    }

                    StyledText {
                        text: root.formatRate(DgopService.networkTxRate)  // ✅ 同样修复
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        color: Theme.widgetTextColor
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap

                        StyledTextMetrics {
                            id: txBaseline
                            font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                            text: "9.9 MB/s"
                        }
                        width: txBaseline.width
                    }
                }
            }
        }
    }
}