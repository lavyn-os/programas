// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O topo das páginas da viagem no MOLDE (CabecalhoPagina): o destino em cima (sobretítulo), o nome da página grande,
// o que a página faz numa frase e o período numa pílula; os botões da página ficam embaixo
Column {
    id: c
    property string sub
    default property alias direita: lugar.data
    width: parent ? parent.width : 0
    spacing: 14
    readonly property var jan: Window.window
    readonly property alias cabecalho: cp     // o título grande (para o TituloFlexivel da página)
    CabecalhoPagina {
        id: cp
        programa: c.jan ? c.jan.v.destino || "" : ""
        titulo: c.jan ? c.jan.paginaAtual.nome : ""
        sub: c.sub
        resumo: { if (!c.jan) return []; c.jan.v; const p = Viagens.periodo(c.jan.sel); return p ? [p] : [] }
    }
    Row { id: lugar; spacing: 8; visible: children.length > 0 }
}
