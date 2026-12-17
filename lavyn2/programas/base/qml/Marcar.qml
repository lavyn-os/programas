// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Caixa de marcar com o texto ao lado
Item {
    id: m
    property bool marcado: false
    property string texto
    implicitWidth: 300
    implicitHeight: Math.max(24, rotulo.implicitHeight)
    Accessible.role: Accessible.CheckBox
    Accessible.name: texto
    Accessible.checked: marcado
    Rectangle {
        id: caixa
        width: 20; height: 20; radius: 6
        anchors.verticalCenter: parent.verticalCenter
        color: m.marcado ? Tema.pri : "transparent"
        border.width: m.marcado ? 0 : 2; border.color: Tema.sub
        Behavior on color { ColorAnimation { duration: Kit.tEfeitoRapido; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEfeito } }
        // M3E: ao marcar a caixa dá um quique (mola espacial rápida) e o "certo" nasce pequeno e cresce
        scale: area.pressed ? 0.85 : 1
        Behavior on scale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } }
        Simbolo { anchors.centerIn: parent; nome: "object-select-symbolic"; tam: 14; cor: Tema.onPri; visible: scale > 0.01
                  scale: m.marcado ? 1 : 0
                  Behavior on scale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } } }
    }
    Text { id: rotulo; anchors { left: caixa.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
           text: m.texto; color: Tema.texto; font.pixelSize: 13; wrapMode: Text.Wrap }
    MouseArea { id: area; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: m.marcado = !m.marcado }
}
