// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Window
// Item de navegação do Material 3 Expressive.
//   normal (trilho, janela média): ícone numa pílula de 56×32 e o nome embaixo
//   expandido (gaveta, janela larga): ícone e nome lado a lado numa pílula da largura toda
//   compacto (janela estreita): só o ícone
// O indicador do escolhido nasce do meio e se estica na curva enfatizada (sem mola: a mola fica só no principal).
Item {
    id: i
    property string icone
    property string texto
    readonly property bool isResizing: Kit.redimensionando
    property bool atual: false
    property bool compacto: false
    property bool expandido: false
    property real opacidadeRotulo: 1
    property int contagem: 0                    // número pequeno à direita (ex.: avisos novos)
    signal clicado()
    Component.onCompleted: if (Window.window && Window.window._contar) Window.window._contar("ItemTrilho")
    // a forma passa de um modo para o outro sem pulo: "fase" anda de 0 (só ícone) a 1 (trilho) a 2 (gaveta) numa
    // curva enfatizada do M3 (sem mola: o trilho é secundário; a mola fica no controle principal da tela)
    readonly property real alvoFase: expandido ? 2 : compacto ? 0 : 1
    property real faseFora: -1                  // a Navegacao passa a fase dela (uma animação só para todos)
    property real fase: faseFora >= 0 ? faseFora : alvoFase
    Behavior on fase { enabled: Kit.molas && i.faseFora < 0; NumberAnimation { duration: Curvas.tMedio; easing.type: Easing.BezierSpline; easing.bezierCurve: Curvas.mover } }
    readonly property real _e: Math.max(0, Math.min(1, fase - 1))     // quanto já é gaveta
    readonly property real _c: Math.max(0, Math.min(1, 1 - fase))     // quanto já é só ícone
    implicitWidth: 84 - 28 * _c + 156 * _e
    implicitHeight: 60 - 16 * _c + (Kit.m.trilhoGaveta - 36) * _e
    activeFocusOnTab: true
    Accessible.role: Accessible.PageTab
    Accessible.name: texto
    Keys.onSpacePressed: clicado()
    Keys.onReturnPressed: clicado()
    Item {
        id: pil
        width: 56 + (i.width - 56) * i._e
        height: 32 + 4 * i._c + (Kit.m.trilhoGaveta - 32) * i._e
        x: (i.width - width) / 2 * (1 - i._e)
        y: 4 * (1 - i._e)
        Rectangle {                                       // o indicador: nasce do meio e adapta a forma ao toque
            anchors.centerIn: parent
            height: parent.height
            radius: area.pressed ? Kit.raioApertado(height) : height / 2
            width: i.atual ? parent.width : parent.height * 0.6
            opacity: i.atual ? 1 : 0
            color: Kit.escolhidoFundo
            Behavior on width { enabled: (!Kit.redimensionando || Kit.adaptando) && Kit.molas && !i.isResizing; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
            Behavior on radius { enabled: Kit.molas && !i.isResizing; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
            Behavior on opacity { enabled: !i.isResizing; OpacityAnimator { duration: Curvas.tRapido } }
        }
        Rectangle { anchors.fill: parent; radius: area.pressed ? Kit.raioApertado(height) : height / 2; color: Tema.texto
                    opacity: area.pressed ? 0.10 : area.containsMouse && !i.atual ? 0.08 : 0
                    Behavior on opacity { enabled: !i.isResizing; OpacityAnimator { duration: Curvas.tInstantaneo } } }
        Simbolo {
            x: (parent.width - width) / 2 * (1 - i._e) + 18 * i._e
            anchors.verticalCenter: parent.verticalCenter
            nome: i.icone; tam: 22; cor: i.atual ? Kit.escolhidoTinta : Tema.sub
            scale: area.pressed ? 0.92 : (i.atual && area.containsMouse) ? 1.05 : 1.0
            Behavior on scale { enabled: Kit.molas && !i.isResizing; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } }
        }
        Text {
            visible: opacity > 0.01
            // entra só depois que o nome de baixo sumiu (troca em sequência, nunca os dois ao mesmo tempo)
            opacity: i.opacidadeRotulo * Math.max(0, Math.min(1, (i._e - 0.45) / 0.55))
            x: 56; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 56 - 44
            text: i.texto; elide: Text.ElideRight; font.pixelSize: 14
            font.weight: i.atual ? Font.DemiBold : Font.Medium
            color: i.atual ? Kit.escolhidoTinta : Tema.texto
        }
        Text {
            visible: i.contagem > 0 && i._e > 0.01
            opacity: Math.max(0, Math.min(1, (i._e - 0.45) / 0.55))
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            text: i.contagem; font.pixelSize: 12; font.weight: Font.DemiBold
            color: i.atual ? Kit.escolhidoTinta : Tema.sub
        }
    }
    Text {
        opacity: Math.max(0, 1 - i._e * 3) * (1 - i._c)   // some no primeiro terço da troca
        visible: opacity > 0.01
        anchors.horizontalCenter: parent.horizontalCenter
        y: pil.y + pil.height + 4
        text: i.texto; font.pixelSize: 12
        font.weight: i.atual ? Font.DemiBold : Font.Medium
        color: i.atual ? Tema.texto : Tema.sub
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: i.clicado() }
}
