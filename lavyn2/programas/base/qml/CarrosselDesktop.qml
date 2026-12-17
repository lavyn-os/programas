// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Faixa horizontal para Desktop (Material 3): rola horizontalmente com Shift+Roda ou touchpad, e revela botões < e >
// no hover (ou foco) para navegação acessível com 1 clique, sem nunca causar rolagem horizontal na página mãe.
Item {
    id: c
    default property alias itens: linha.data
    property int passo: 240
    property int espaco: 12
    property alias faixa: rol
    implicitHeight: Math.max(36, linha.implicitHeight)
    width: parent ? parent.width : 600
    clip: true

    readonly property bool podeVoltar: rol.contentX > 2
    readonly property bool podeAvancar: rol.contentX + rol.width < rol.contentWidth - 2

    function andar(dx) {
        const destino = Math.max(0, Math.min(Math.max(0, rol.contentWidth - rol.width), rol.contentX + dx))
        anim.to = destino
        anim.restart()
    }
    NumberAnimation { id: anim; target: rol; property: "contentX"; duration: 220; easing.type: Easing.OutCubic }
    HoverHandler { id: sobre }

    Flickable {
        id: rol
        anchors.fill: parent
        contentWidth: linha.implicitWidth
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        Row { id: linha; spacing: c.espaco; height: parent.height }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (w) => {
                if (w.pixelDelta.x !== 0 || (w.modifiers & Qt.ShiftModifier) || Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y)) {
                    const delta = w.pixelDelta.x !== 0 ? -w.pixelDelta.x : -(w.angleDelta.x !== 0 ? w.angleDelta.x : w.angleDelta.y)
                    rol.contentX = Math.max(0, Math.min(Math.max(0, rol.contentWidth - rol.width), rol.contentX + delta))
                    w.accepted = true
                }
            }
        }
    }

    Botao {
        visible: opacity > 0.01
        opacity: c.podeVoltar && (sobre.hovered || activeFocus) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        tipo: "suave"; tamanho: "p"; icone: "go-previous-symbolic"; dica: qsTr("Anterior")
        onClicado: c.andar(-c.passo)
    }
    Botao {
        visible: opacity > 0.01
        opacity: c.podeAvancar && (sobre.hovered || activeFocus) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        tipo: "suave"; tamanho: "p"; icone: "go-next-symbolic"; dica: qsTr("Próximo")
        onClicado: c.andar(c.passo)
    }
}
