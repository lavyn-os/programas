// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Lista de malas: marcar o que já está na mala; a onda mostra quanto falta
Rolagem {
    id: pag
    readonly property var jan: Window.window
    readonly property var v: jan ? jan.v : ({})
    readonly property string id_: v.id || ""
    readonly property var conta: { v; return id_ ? Viagens.malasFeitas(id_) : { feitas: 0, total: 0 } }
    coluna.spacing: 24
    SemViagem { visible: !pag.id_ }
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: cab.cabecalho; texto: cab.cabecalho.titulo
                     visible: cab.visible && !!cab.cabecalho.titulo && opacity > 0 }
    Cabeca {
        id: cab
        visible: !!pag.id_
        sub: pag.conta.total ? qsTr("%1 de %2 itens na mala").arg(pag.conta.feitas).arg(pag.conta.total) : qsTr("Anote o que levar.")
        Botao { tipo: "plano"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Desmarcar tudo"); icone: "edit-clear-all-symbolic"; dica: qsTr("Desmarcar tudo (para a volta)")
                visible: pag.conta.feitas > 0; onClicado: Viagens.desmarcarMalas(pag.id_) }
    }
    ProgressoOnda { visible: !!pag.id_ && pag.conta.total > 0; width: parent.width; parte: pag.conta.total ? pag.conta.feitas / pag.conta.total : 0
                    andando: pag.conta.feitas < pag.conta.total; reta: true }
    Row {
        visible: !!pag.id_
        width: parent.width; spacing: 8
        Campo { id: item; width: parent.width - mais.width - 8; dica: qsTr("Novo item (ex.: Adaptador de tomada)")
                onConfirmado: mais.clicado() }
        Botao { id: mais; tipo: "tonal"; icone: "list-add-symbolic"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Adicionar"); dica: qsTr("Adicionar à lista")
                onClicado: { if (Viagens.adicionar(pag.id_, "malas", { texto: item.texto })) item.texto = "" } }
    }
    ListaGrupo {
        visible: !!pag.id_ && (pag.v.malas || []).length > 0
        Repeater {
            model: pag.v.malas || []
            ItemLista {
                id: linha
                required property var modelData
                titulo: modelData.texto
                icone: modelData.feito ? "object-select-symbolic" : "list-add-symbolic"
                assunto: modelData.feito ? "verde" : ""
                detalhe: modelData.feito ? qsTr("Na mala") : ""
                onClicado: Viagens.marcar(pag.id_, modelData.id, !modelData.feito)
                Botao { tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Tirar da lista")
                        onClicado: Viagens.tirar(pag.id_, "malas", linha.modelData.id) }
            }
        }
    }
}
