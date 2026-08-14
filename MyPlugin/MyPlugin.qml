import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

BasePill {
    id: root

    property var popoutService: null
    readonly property var selectedGpu: DgopService.availableGpus?.[0] ?? null
    readonly property bool gpuUsageAvailable: selectedGpu?.usage !== undefined || selectedGpu?.utilization !== undefined
    readonly property real gpuUsage: Number(selectedGpu?.usage ?? selectedGpu?.utilization ?? 0)
    readonly property string gpuText: gpuUsageAvailable ? gpuUsage.toFixed(0) + "%" : "N/A"
    readonly property string cpuText: DgopService.cpuUsage.toFixed(0) + "%"
    readonly property string memoryText: DgopService.memoryUsage.toFixed(0) + "%"
    readonly property string downloadText: formatRate(DgopService.networkRxRate)
    readonly property string uploadText: formatRate(DgopService.networkTxRate)

    Component.onCompleted: DgopService.addRef(["cpu", "memory", "network"])
    Component.onDestruction: DgopService.removeRef(["cpu", "memory", "network"])

    onClicked: {
        DgopService.setSortBy("cpu")
        toggleProcessList()
    }

    function metricColor(usage) {
        if (usage >= 90)
            return Theme.error
        if (usage >= 75)
            return Theme.warning
        return Theme.widgetIconColor
    }

    function formatRate(bytesPerSecond) {
        if (bytesPerSecond < 1024)
            return bytesPerSecond.toFixed(0) + " B/s"
        if (bytesPerSecond < 1024 * 1024)
            return (bytesPerSecond / 1024).toFixed(1) + " KB/s"
        if (bytesPerSecond < 1024 * 1024 * 1024)
            return (bytesPerSecond / (1024 * 1024)).toFixed(1) + " MB/s"
        return (bytesPerSecond / (1024 * 1024 * 1024)).toFixed(1) + " GB/s"
    }

    function toggleProcessList() {
        const loader = popoutService?.processListPopoutLoader
        if (!loader)
            return

        loader.active = true
        const popout = loader.item
        if (!popout) {
            Qt.callLater(toggleProcessList)
            return
        }

        const globalPos = visualContent.mapToItem(null, 0, 0)
        const screen = parentScreen || Screen
        const barPosition = axis?.edge === "left" ? 2 : (axis?.edge === "right" ? 3 : (axis?.edge === "top" ? 0 : 1))
        const pos = SettingsData.getPopupTriggerPosition(globalPos, screen, barThickness, visualWidth, barSpacing, barPosition, barConfig)
        popout.setBarContext?.(barPosition, barConfig?.bottomGap ?? 0)
        popout.setTriggerPosition?.(pos.x, pos.y, pos.width, section, screen, barPosition, barThickness, barSpacing, barConfig)
        popout.prepareForTrigger?.("cpu")
        popout.toggle()
    }

    Component {
        id: utilizationBucket

        Item {
            id: gauge

            property real usage: 0
            property string icon: "memory"
            property color accentColor: Theme.widgetIconColor
            property real size: Theme.barIconSize(root.barThickness, -2, root.barConfig?.maximizeWidgetIcons, root.barConfig?.iconScale)
            property real displayedFillLevel: fillLevel
            property real wavePhase: 0
            readonly property real fillLevel: Math.max(0, Math.min(100, usage)) / 100

            implicitWidth: size
            implicitHeight: size

            Behavior on displayedFillLevel {
                NumberAnimation {
                    duration: 320
                    easing.type: Easing.OutCubic
                }
            }

            NumberAnimation on wavePhase {
                id: waveAnimation

                from: 0
                to: Math.PI * 2
                duration: 2400
                loops: Animation.Infinite
                running: gauge.visible && gauge.fillLevel > 0
            }

            Canvas {
                id: waterBall

                anchors.fill: parent
                renderStrategy: Canvas.Cooperative

                function drawWave(ctx, baseY, amplitude, phase, color, frequency) {
                    const step = Math.max(1, width / 24)

                    ctx.beginPath()
                    ctx.moveTo(0, height)
                    ctx.lineTo(0, baseY + Math.sin(phase) * amplitude)
                    for (let x = step; x < width; x += step) {
                        const angle = x / Math.max(1, width) * Math.PI * 2 * frequency + phase
                        ctx.lineTo(x, baseY + Math.sin(angle) * amplitude)
                    }
                    ctx.lineTo(width, baseY + Math.sin(Math.PI * 2 * frequency + phase) * amplitude)
                    ctx.lineTo(width, height)
                    ctx.closePath()
                    ctx.fillStyle = color
                    ctx.fill()
                }

                onPaint: {
                    const ctx = getContext("2d")
                    const centerX = width / 2
                    const centerY = height / 2
                    const radius = Math.max(0, Math.min(width, height) / 2 - 0.5)
                    const fillLevel = gauge.displayedFillLevel
                    const baseY = height * (1 - fillLevel)
                    const edgeFactor = Math.min(1, fillLevel * 8, (1 - fillLevel) * 8)
                    const amplitude = Math.max(0.8, height * 0.055) * Math.max(0, edgeFactor)

                    ctx.reset()
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath()
                    ctx.arc(centerX, centerY, radius, 0, Math.PI * 2)
                    ctx.closePath()
                    ctx.fillStyle = Theme.withAlpha(Theme.widgetTextColor, 0.08)
                    ctx.fill()
                    ctx.save()
                    ctx.clip()
                    drawWave(ctx, baseY, amplitude * 0.8, -gauge.wavePhase * 2, Theme.withAlpha(gauge.accentColor, 0.38), 1.35)
                    drawWave(ctx, baseY, amplitude, gauge.wavePhase, Theme.withAlpha(gauge.accentColor, 0.76), 1.1)
                    ctx.restore()
                }

                Component.onCompleted: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: Math.max(1, Math.round(gauge.size * 0.07))
                border.color: Theme.withAlpha(gauge.accentColor, 0.55)
            }

            onDisplayedFillLevelChanged: waterBall.requestPaint()
            onWavePhaseChanged: waterBall.requestPaint()
            onAccentColorChanged: waterBall.requestPaint()

            DankIcon {
                anchors.centerIn: parent
                visible: !root.isMouseHovered
                name: gauge.icon
                size: Math.round(gauge.size * 0.42)
                color: Theme.surfaceText
            }

            StyledText {
                anchors.centerIn: parent
                visible: root.isMouseHovered
                text: gauge.usage.toFixed(0) + "%"
                color: Theme.widgetTextColor
                font.pixelSize: Math.max(8, Math.round(gauge.size * 0.34))
                font.weight: Font.Medium
                isMonospace: true
            }
        }
    }

    content: Component {
        Item {
            implicitWidth: root.isVerticalOrientation ? root.widgetThickness - root.horizontalPadding * 2 : horizontalContent.implicitWidth
            implicitHeight: root.isVerticalOrientation ? verticalContent.implicitHeight : root.widgetThickness - root.horizontalPadding * 2

            Row {
                id: horizontalContent
                visible: !root.isVerticalOrientation
                anchors.centerIn: parent
                spacing: Theme.spacingS

                Loader {
                    sourceComponent: utilizationBucket

                    onLoaded: {
                        item.usage = Qt.binding(() => DgopService.cpuUsage)
                        item.icon = "memory"
                        item.accentColor = Qt.binding(() => root.metricColor(DgopService.cpuUsage))
                    }
                }

                Loader {
                    sourceComponent: utilizationBucket

                    onLoaded: {
                        item.usage = Qt.binding(() => DgopService.memoryUsage)
                        item.icon = "developer_board"
                        item.accentColor = Qt.binding(() => root.metricColor(DgopService.memoryUsage))
                    }
                }

                Row {
                    spacing: Theme.spacingXXS

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "↓"
                        color: Theme.info
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.downloadText
                        color: Theme.widgetTextColor
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        isMonospace: true
                    }
                }

                Row {
                    spacing: Theme.spacingXXS

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "↑"
                        color: Theme.tertiary
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.uploadText
                        color: Theme.widgetTextColor
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        isMonospace: true
                    }
                }

                Row {
                    spacing: Theme.spacingXXS

                    DankIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "videocard"
                        size: Theme.barIconSize(root.barThickness, -4, root.barConfig?.maximizeWidgetIcons, root.barConfig?.iconScale)
                        color: root.gpuUsageAvailable ? root.metricColor(root.gpuUsage) : Theme.surfaceVariantText
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.gpuText
                        color: Theme.widgetTextColor
                        font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                        isMonospace: true
                    }
                }
            }

            Column {
                id: verticalContent
                visible: root.isVerticalOrientation
                anchors.centerIn: parent
                spacing: Theme.spacingXXS

                Loader {
                    anchors.horizontalCenter: parent.horizontalCenter
                    sourceComponent: utilizationBucket

                    onLoaded: {
                        item.usage = Qt.binding(() => DgopService.cpuUsage)
                        item.icon = "memory"
                        item.accentColor = Qt.binding(() => root.metricColor(DgopService.cpuUsage))
                    }
                }

                Loader {
                    anchors.horizontalCenter: parent.horizontalCenter
                    sourceComponent: utilizationBucket

                    onLoaded: {
                        item.usage = Qt.binding(() => DgopService.memoryUsage)
                        item.icon = "developer_board"
                        item.accentColor = Qt.binding(() => root.metricColor(DgopService.memoryUsage))
                    }
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "↓ " + root.downloadText
                    color: Theme.info
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    isMonospace: true
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "↑ " + root.uploadText
                    color: Theme.tertiary
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    isMonospace: true
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.gpuText
                    color: root.gpuUsageAvailable ? root.metricColor(root.gpuUsage) : Theme.surfaceVariantText
                    font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                    isMonospace: true
                }
            }
        }
    }
}
