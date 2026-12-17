// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 (Configurações C): o símbolo de um assunto num círculo tonal da cor (Kit.corAssunto) com um anel fino da
// cor forte; "aceso" (a página escolhida) deixa o anel mais grosso e forte; "pulsar" dá um respiro lento.
// 08/12 à tarde (criador: "moldura nos ícones fica pesado aos meus olhos"): o anel fica DESLIGADO de fábrica (anel: true
// liga); "simples" tira também o círculo e deixa só o símbolo, na cor "corSimples" (a barra lateral dos programas).
// Uso: Circulo { simbolo: "bluetooth-active-symbolic"; cor: "ciano"; tam: 40; aceso: escolhida }
Item {
    id: c
    property string simbolo
    property string cor: "azul"
    property int tam: 40
    property bool aceso: false
    property bool pulsar: false
    property bool anel: false
    property bool simples: false
    property bool forte: false              // 17/12 (estilo Android 16): círculo na cor forte e o símbolo branco
    property color corSimples: Tema.texto
    width: tam; height: tam
    readonly property var t: Kit.corAssunto(cor)
    readonly property string _nome: !simbolo || simbolo.endsWith("-symbolic") || simbolo.startsWith("/") ? simbolo : simbolo + "-symbolic"
    Rectangle {
        anchors.centerIn: parent
        width: c.tam; height: c.tam; radius: c.tam / 2
        visible: !c.simples
        color: c.forte ? Kit.corForte(c.cor) : c.t.fundo
        border.width: !c.anel ? 0 : c.aceso ? 2 : 1
        border.color: Kit.alfa(Kit.corForte(c.cor), c.aceso ? 0.9 : 0.35)
        Behavior on border.width { NumberAnimation { duration: Curvas.tRapido } }
        SequentialAnimation on scale {
            running: c.pulsar && c.visible && Tema.animar; loops: 3   // M3E 10/12: chama atenção três vezes e para
            NumberAnimation { to: 1.08; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
        }
    }
    Simbolo { anchors.centerIn: parent; nome: c._nome; tam: Math.round(c.tam * 0.5); cor: c.simples ? c.corSimples : c.forte ? "#FFFFFF" : c.t.tinta }
}
