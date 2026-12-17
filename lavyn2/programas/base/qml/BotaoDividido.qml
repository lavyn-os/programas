// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Botão dividido (split button) do M3 Expressive (10/12): a ação principal à esquerda e a setinha do menu à direita,
// com 2 px entre as duas; os cantos de dentro são pequenos e crescem ao apertar; com o menu aberto a setinha vira
// um círculo e gira. Sem animações: só troca de forma, sem mola.
//   BotaoDividido { texto: qsTr("Salvar"); icone: "document-save-symbolic"; onClicado: …; onMenu: menu.abrir(…) }
Row {
    id: bd
    property string texto
    property string icone
    property bool menuAberto: false
    property bool cheio: true                   // false: tonal
    signal clicado()
    signal menu()
    spacing: 2
    readonly property int h: Kit.altura
    readonly property color fundo: cheio ? Tema.pri : Tema.secCont
    readonly property color frente: cheio ? Tema.onPri : Tema.onSecCont
    readonly property var mola: Kit.curvaEsp(Kit.curvaEspRapida)
    Rectangle {
        id: esq
        height: bd.h; width: linha.implicitWidth + 32
        color: bd.fundo
        topLeftRadius: bd.h / 2; bottomLeftRadius: bd.h / 2
        topRightRadius: a1.pressed ? 10 : 4; bottomRightRadius: topRightRadius
        Behavior on topRightRadius { enabled: Kit.molas; NumberAnimation { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        Behavior on bottomRightRadius { enabled: Kit.molas; NumberAnimation { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        scale: a1.pressed && Kit.molas ? 0.96 : 1.0
        Behavior on scale { enabled: Kit.molas; ScaleAnimator { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        Rectangle { anchors.fill: parent; radius: 4; color: bd.frente; opacity: a1.pressed ? 0.12 : a1.containsMouse ? 0.08 : 0
                    topLeftRadius: parent.topLeftRadius; bottomLeftRadius: parent.bottomLeftRadius; topRightRadius: parent.topRightRadius; bottomRightRadius: parent.bottomRightRadius }
        Row {
            id: linha; anchors.centerIn: parent; spacing: 8
            Simbolo { nome: bd.icone; visible: !!bd.icone; cor: bd.frente; tam: 18; anchors.verticalCenter: parent.verticalCenter }
            Text { text: bd.texto; color: bd.frente; font.pixelSize: 14; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: a1; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bd.clicado() }
    }
    Rectangle {
        id: dir
        height: bd.h; width: bd.h
        color: bd.fundo
        readonly property real dentro: bd.menuAberto ? bd.h / 2 : a2.pressed ? 10 : 4
        topLeftRadius: dentro; bottomLeftRadius: dentro; topRightRadius: bd.h / 2; bottomRightRadius: bd.h / 2
        Behavior on topLeftRadius { enabled: Kit.molas; NumberAnimation { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        Behavior on bottomLeftRadius { enabled: Kit.molas; NumberAnimation { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        scale: a2.pressed && Kit.molas ? 0.94 : 1.0
        Behavior on scale { enabled: Kit.molas; ScaleAnimator { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        Simbolo {
            anchors.centerIn: parent; nome: "pan-down-symbolic"; cor: bd.frente; tam: 16
            rotation: bd.menuAberto ? 180 : 0
            Behavior on rotation { enabled: Kit.molas; NumberAnimation { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: bd.mola } }
        }
        MouseArea { id: a2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bd.menu() }
    }
}
