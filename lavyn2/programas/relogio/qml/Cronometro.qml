// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Rolagem {
    id: pag
    readonly property var cr: Dados.d.cronometro
    readonly property bool rodando: typeof cr.inicio === "number"
    readonly property var voltas: Dados.d.voltas
    property double total: 0
    function medir() { total = cr.acumulado + (rodando ? Dados.agora() - cr.inicio : 0) }
    onCrChanged: medir()
    Component.onCompleted: medir()                      // pausado com tempo guardado: mostra já ao abrir
    // décimos andando só com a página à vista e o cronômetro rodando
    Timer { running: pag.rodando && pag.visible && Dados.vivo; interval: 50; repeat: true; onTriggered: pag.medir() }
    coluna.spacing: 24
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Cronômetro"); sub: qsTr("Marque voltas enquanto ele corre. O tempo continua mesmo com o Relógio fechado.") }
    Text {
        width: parent.width; horizontalAlignment: Text.AlignHCenter
        text: Dados.fmtDur(Math.floor(pag.total)) + "." + Math.floor((pag.total % 1) * 10)
        color: Tema.texto; font.pixelSize: pag.width > 520 ? 88 : 62; font.weight: Font.Light
        font.features: { "tnum": 1 }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Botao { texto: pag.rodando ? qsTr("Pausar") : qsTr("Começar"); tipo: "cheio"; onClicado: Dados.cronometro("alternar") }
        Botao { texto: qsTr("Volta"); enabled: pag.rodando; onClicado: Dados.cronometro("volta") }
        Botao { texto: qsTr("Zerar"); onClicado: Dados.cronometro("zerar") }
    }
    Repeater {
        model: pag.voltas.slice().reverse()
        Rectangle {
            required property int index
            required property var modelData
            width: parent.width; height: Kit.m.aviso48; radius: Kit.raioCartao; color: Kit.cartao
            Texto { x: 18; anchors.verticalCenter: parent.verticalCenter; text: qsTr("Volta %1").arg((pag.voltas.length - index))}
            Texto { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    text: Dados.fmtDur(modelData); font.features: { "tnum": 1 } }
        }
    }
}
