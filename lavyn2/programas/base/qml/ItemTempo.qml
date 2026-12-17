// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12: um item da LinhaTempo. Bolinha de estado (cheia = ligado; a do "proximo" pulsa), cartão com o título
// grande e leve, a frase e o estado; o que vier dentro fica à direita (interruptor, botões).
Item {
    id: it
    property string titulo
    property string texto
    property string estado
    property bool ligado: true
    property bool proximo: false
    property int ordem: 0
    property int tamTitulo: 36
    default property alias direita: lado.data
    signal clicado()
    width: parent ? parent.width : 400
    height: Math.max(84, colT.implicitHeight + 28)
    property real e: 0
    opacity: e
    transform: Translate { x: -20 * (1 - it.e) }
    Behavior on e { SequentialAnimation { PauseAnimation { duration: 80 * Math.min(it.ordem, 8) }
                    NumberAnimation { duration: 420; easing.type: Easing.OutCubic } } }
    Component.onCompleted: e = 1
    Rectangle {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 24; height: 24; radius: 12
        color: it.ligado ? Tema.pri : Kit.fundo
        border.width: it.ligado ? 0 : 2; border.color: Kit.alfa(Tema.texto, 0.3)
        Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Tema.onPri; visible: it.ligado }
        SequentialAnimation on scale { running: it.proximo && it.ligado && it.visible && Tema.animar; loops: 3   // M3E 10/12: chama atenção três vezes e para
            NumberAnimation { to: 1.18; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine } }
    }
    Rectangle {
        id: cartao
        anchors { left: parent.left; leftMargin: 52; right: parent.right; top: parent.top; bottom: parent.bottom }
        radius: 22; color: Kit.fundo
        Toque { raio: cartao.radius; apertado: area.pressed; dentro: area.containsMouse }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: it.clicado() }
        Text { id: hT; x: 20; anchors.verticalCenter: parent.verticalCenter; text: it.titulo
               color: it.ligado ? Tema.texto : Tema.sub; font.pixelSize: it.tamTitulo; font.weight: Font.Light; font.features: { "tnum": 1 } }
        Column {
            id: colT
            anchors { left: hT.right; leftMargin: 20; right: lado.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text { width: parent.width; visible: !!it.texto; text: it.texto; color: Tema.texto; font.pixelSize: 15; font.weight: Font.Medium; elide: Text.ElideRight }
            Text { width: parent.width; visible: !!it.estado; text: it.estado; elide: Text.ElideRight
                   color: it.ligado && it.proximo ? Tema.pri : Tema.sub; font.pixelSize: 13 }
        }
        Row { id: lado; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8 }
    }
}
