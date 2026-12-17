// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 (Configurações C): o anel fino em volta do objeto, com pontos que giram devagar (para com a janela
// escondida, sem animações ou no desenho por software). "cor": a cor de assunto do ponto maior.
// "montar" (animação B das ilustrações): o anel cresce, depois os pontos aparecem um a um.
// 08/12 à tarde (criador: "essa órbita rodando em todas as ilustrações não dá… cada programa tem que ter seu jeito"):
// DESLIGADA de fábrica. Só aparece com "ligada: true", onde ela tem contexto (o início das Configurações).
Item {
    id: o
    property string cor: "azul"
    property int tam: 190
    property int volta: 9000                     // ms por volta
    property bool montar: true
    property bool ligada: false
    width: tam; height: tam
    readonly property bool _anda: ligada && visible && Tema.animar && !Ponte.software
                                  && o.Window.visibility !== Window.Minimized && o.Window.visibility !== Window.Hidden
    property real _m: montar ? 0 : 1
    Behavior on _m { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    function tocar() { if (!montar) return; _m = 0; _m = 1 }
    Component.onCompleted: _m = 1
    Rectangle { visible: o.ligada; anchors.centerIn: parent; width: o.tam * (0.7 + 0.3 * o._m); height: width; radius: width / 2
                color: "transparent"; border.width: 1.5; border.color: Kit.alfa(Kit.corForte(o.cor), 0.30 * o._m) }
    Item {
        visible: o.ligada
        anchors.fill: parent
        opacity: Math.max(0, (o._m - 0.5) * 2)
        // M3E 10/12: decorativa = uma volta ao entrar e para (nada girando em loop)
        RotationAnimation on rotation { running: o._anda; loops: 1; from: 0; to: 360; duration: o.volta }
        Rectangle { width: 12; height: 12; radius: 6; color: Kit.corForte(o.cor); x: parent.width / 2 - 6; y: -6 }
        Rectangle { width: 8; height: 8; radius: 4; color: Tema.pri; opacity: 0.7; x: parent.width / 2 - 4; y: parent.height - 4 }
        Rectangle { width: 7; height: 7; radius: 3.5; color: Kit.corForte("laranja"); x: -3.5; y: parent.height / 2 - 3.5 }
    }
}
