// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Rolagem {
    id: pag
    readonly property var f: Dados.d.foco
    readonly property bool focando: !!f.fase
    readonly property real resta: { Dados.tique; return focando ? f.fim - Dados.agora() : 0 }
    coluna.spacing: 24
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Foco"); sub: qsTr("Ciclos de concentração e pausa. Enquanto você foca, os avisos ficam quietos.") }
    Anel {
        width: 240; height: 240; anchors.horizontalCenter: parent.horizontalCenter
        parte: pag.focando ? 1 - Math.max(0, pag.resta) / ((pag.f.fase === "foco" ? pag.f.foco_min : pag.f.pausa_min) * 60) : 0
        texto: pag.focando ? Dados.fmtDur(pag.resta) : pag.f.foco_min + ":00"
        andando: pag.focando
    }
    Texto {
        width: parent.width; horizontalAlignment: Text.AlignHCenter; papel: "forte"
        text: pag.focando ? qsTr("%1 · ciclo %2 de %3").arg((pag.f.fase === "foco" ? qsTr("Concentrado") : qsTr("Pausa"))).arg((pag.f.ciclo + 1)).arg(pag.f.ciclos)
                            + " · " + (pag.f.min_hoje || 0) + " min de foco hoje"
                          : (pag.f.min_hoje || 0) + " min de foco hoje"
    }
    Botao { anchors.horizontalCenter: parent.horizontalCenter; tipo: "cheio"; texto: pag.focando ? qsTr("Parar") : qsTr("Começar a focar")
            onClicado: Dados.foco(!pag.focando) }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, n1.implicitWidth + n2.implicitWidth + n3.implicitWidth + 2 * ajustes.spacing + 32); height: ajustes.childrenRect.height + 16
        radius: Math.min(Kit.raioCartao, height / 2); color: Kit.cartao
        Flow {
            id: ajustes
            x: 16; y: 8; width: parent.width - 32
            spacing: 16
            // Binding: o valor segue o arquivo mesmo depois de mexer (o vigia ou outra janela também mudam)
            Binding { target: n1; property: "valor"; value: pag.f.foco_min }
            Binding { target: n2; property: "valor"; value: pag.f.pausa_min }
            Binding { target: n3; property: "valor"; value: pag.f.ciclos }
            Numero { id: n1; maximo: 120; unidade: "min de foco"; onMudou: (v) => Dados.focoAjuste("foco_min", v) }
            Numero { id: n2; maximo: 60; unidade: "min de pausa"; onMudou: (v) => Dados.focoAjuste("pausa_min", v) }
            Numero { id: n3; maximo: 12; unidade: "ciclos"; onMudou: (v) => Dados.focoAjuste("ciclos", v) }
        }
    }
}
