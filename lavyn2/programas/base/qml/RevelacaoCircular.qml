// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Revelação circular (M3 Expressive, 10/12) ao trocar claro/escuro: guarda uma foto da janela com o tema antigo e,
// quando o tema novo chega, abre um círculo a partir do ponto tocado mostrando o novo. Sem animações: troca direto.
//   RevelacaoCircular { id: rev }   …   rev.preparar(ponto)   (ponto em coordenadas da janela)
Item {
    id: rc
    property point centro
    property real r: 0
    readonly property real raioMax: Math.hypot(Math.max(centro.x, width - centro.x), Math.max(centro.y, height - centro.y))
    anchors.fill: parent
    z: 100000
    visible: foto.status === Image.Ready && foto.source != ""
    function preparar(ponto) {
        if (!Kit.molas || !Window.window) return
        centro = ponto; _antes = Tema.escuro
        Window.window.contentItem.grabToImage((res) => { foto.source = res.url; r = 0; espera.restart() })
    }
    function _abrir() { espera.stop(); if (foto.source != "") abrir.restart() }
    property bool _antes
    // o Tema avisa tudo por "mudou": só abre quando o claro/escuro trocou de verdade
    Connections { target: Tema; function onMudou() { if (Tema.escuro !== rc._antes) { rc._antes = Tema.escuro; if (rc.visible) Qt.callLater(rc._abrir) } } }
    Timer { id: espera; interval: 2500; onTriggered: foto.source = "" }   // o tema não mudou: tira a foto
    MouseArea { anchors.fill: parent; enabled: rc.visible }          // segura os cliques durante a troca
    Image {
        id: foto; anchors.fill: parent; cache: false
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskInverted: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    }
    Item {
        id: mascara; anchors.fill: parent; visible: false; layer.enabled: true
        Rectangle { x: rc.centro.x - rc.r; y: rc.centro.y - rc.r; width: rc.r * 2; height: width; radius: rc.r; color: "black" }
    }
    SequentialAnimation {
        id: abrir
        NumberAnimation { target: rc; property: "r"; from: 0; to: rc.raioMax; duration: Kit.tEspLenta; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
        ScriptAction { script: { foto.source = ""; rc.r = 0 } }
    }
}
