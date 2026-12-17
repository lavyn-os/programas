// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Deslizante do Material 3 Expressive: cápsulas retas divididas e alça vertical tátil com mola rápida
Item {
    id: d
    property real de: 0
    property real ate: 1
    property real valor: 0
    signal movido(real v)
    implicitWidth: 200; implicitHeight: 28
    readonly property real parte: ate > de ? Math.max(0, Math.min(1, (valor - de) / (ate - de))) : 0
    readonly property real alcaX: 8 + d.parte * Math.max(0, d.width - 16)
    Rectangle {
        x: Math.min(d.width, d.alcaX + 6); width: Math.max(0, d.width - x); height: 8; radius: 4
        visible: width >= 4; anchors.verticalCenter: parent.verticalCenter; color: Kit.trilho
    }
    Rectangle {
        x: 0; width: Math.max(0, d.alcaX - 6); height: 8; radius: 4
        visible: width >= 4; anchors.verticalCenter: parent.verticalCenter; color: Tema.pri
    }
    Rectangle {
        // o pontinho na ponta (Android 18, 17/12): marca onde a barra termina
        visible: d.parte < 0.97; x: Math.max(0, d.width - 7); anchors.verticalCenter: parent.verticalCenter
        width: 5; height: 5; radius: 2.5; color: Tema.pri
    }
    Rectangle {
        id: bola
        width: area.pressed ? 3 : 4; height: area.pressed ? 26 : 20; radius: width / 2
        x: d.alcaX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: Tema.pri
        Behavior on width { enabled: Kit.molas && (!Kit.redimensionando || Kit.adaptando); SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        Behavior on height { enabled: Kit.molas && (!Kit.redimensionando || Kit.adaptando); SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function ir(x) { d.movido(d.de + Math.max(0, Math.min(1, (x - 8) / Math.max(1, d.width - 16))) * (d.ate - d.de)) }
        onPressed: (m) => ir(m.x)
        onPositionChanged: (m) => { if (pressed) ir(m.x) }
    }
}
