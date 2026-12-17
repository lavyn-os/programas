// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Orçamento: quanto pretende gastar, os gastos anotados e o total por categoria
Rolagem {
    id: pag
    readonly property var jan: Window.window
    readonly property var v: jan ? jan.v : ({})
    readonly property string id_: v.id || ""
    readonly property real gasto: { v; return id_ ? Viagens.gasto(id_) : 0 }
    readonly property real limite: v.orcamento || 0
    readonly property var totais: { v; return id_ ? Viagens.totais(id_) : [] }
    readonly property var icones: ({ "Transporte": "airplane-mode-symbolic", "Hospedagem": "go-home-symbolic", "Alimentação": "lavyn-carteira-receita-symbolic",
                                     "Passeios": "mark-location-symbolic", "Compras": "lavyn-carteira-cartao-symbolic", "Outros": "view-list-bullet-symbolic" })
    readonly property var assuntos: ({ "Transporte": "azul", "Hospedagem": "lilas", "Alimentação": "laranja", "Passeios": "verde", "Compras": "amarelo", "Outros": "cinza" })
    // dividir as despesas (Wanderlog): cada gasto com "quem pagou" é dividido por igual entre todos que já pagaram algo;
    // no fim, o menor número de acertos ("Ana deve R$ 120 a Paulo")
    readonly property var pessoas: { const p = []; for (const g of (v.gastos || [])) if (g.pagou && p.indexOf(g.pagou) < 0) p.push(g.pagou); return p }
    readonly property var acertos: {
        if (pessoas.length < 2) return []
        const saldo = {}; for (const n of pessoas) saldo[n] = 0
        for (const g of (v.gastos || [])) {
            if (!g.pagou) continue
            saldo[g.pagou] += g.valor
            for (const n of pessoas) saldo[n] -= g.valor / pessoas.length
        }
        const dev = pessoas.filter(n => saldo[n] < -0.005).map(n => ({ n: n, s: -saldo[n] }))
        const rec = pessoas.filter(n => saldo[n] > 0.005).map(n => ({ n: n, s: saldo[n] }))
        const r = []
        let i = 0, j = 0
        while (i < dev.length && j < rec.length) {
            const x = Math.min(dev[i].s, rec[j].s)
            if (x >= 0.01) r.push({ de: dev[i].n, para: rec[j].n, valor: x })
            dev[i].s -= x; rec[j].s -= x
            if (dev[i].s < 0.005) i++
            if (rec[j].s < 0.005) j++
        }
        return r
    }
    coluna.spacing: 24
    SemViagem { visible: !pag.id_ }
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: cab.cabecalho; texto: cab.cabecalho.titulo
                     visible: cab.visible && !!cab.cabecalho.titulo && opacity > 0 }
    Cabeca {
        id: cab
        visible: !!pag.id_
        sub: qsTr("Anote os gastos para ver quanto ainda cabe.")
        Botao { tipo: "tonal"; icone: "list-add-symbolic"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Gasto"); dica: qsTr("Anotar um gasto")
                onClicado: novo.pedir() }
    }
    Cartao {
        visible: !!pag.id_
        width: parent.width; folgaH: 24; folgaV: 22; espaco: 12
        Texto { papel: "legenda"; text: pag.limite > 0 ? qsTr("Gasto até agora, de %1").arg(Viagens.dinheiro(pag.limite)): qsTr("Gasto até agora") }
        Text { text: Viagens.dinheiro(pag.gasto); color: pag.limite > 0 && pag.gasto > pag.limite ? Tema.ter : Tema.pri
               font.pixelSize: 40; font.weight: Font.Medium; width: parent.width; elide: Text.ElideRight }
        ProgressoOnda { visible: pag.limite > 0; width: parent.width; parte: pag.limite > 0 ? pag.gasto / pag.limite : 0; andando: false; reta: true }
        Texto { visible: pag.limite > 0; papel: "legenda"
                text: pag.gasto <= pag.limite ? qsTr("Ainda cabem %1").arg(Viagens.dinheiro(pag.limite - pag.gasto)): qsTr("Passou %1 do orçamento").arg(Viagens.dinheiro(pag.gasto - pag.limite))}
        Row {
            width: parent.width; spacing: 8
            Campo { id: limite; width: parent.width - definir.width - 8; dica: pag.limite > 0 ? qsTr("Novo orçamento (R$)") : qsTr("Quanto pretende gastar? (R$)")
                    onConfirmado: definir.clicado() }
            Botao { id: definir; tipo: "tonal"; texto: qsTr("Definir")
                    onClicado: { if (Viagens.orcamento(pag.id_, limite.texto)) limite.texto = ""; else pag.jan.avisar(qsTr("Valor inválido. Ex.: 3.500,00")) } }
        }
    }
    ListaGrupo {
        visible: pag.totais.length > 0
        titulo: qsTr("Por categoria")
        Repeater {
            model: pag.totais
            ItemLista {
                required property var modelData
                icone: pag.icones[modelData.categoria] || "view-list-bullet-symbolic"; assunto: pag.assuntos[modelData.categoria] || "cinza"
                titulo: modelData.categoria; clicavel: false
                detalhe: pag.gasto > 0 ? Math.round(modelData.total * 100 / pag.gasto) + qsTr("% dos gastos") : ""
                Texto { papel: "forte"; text: modelData.texto }
            }
        }
    }
    ListaGrupo {
        visible: !!pag.id_ && pag.pessoas.length >= 2
        titulo: qsTr("Dividir entre os viajantes")
        ItemLista {
            visible: pag.acertos.length === 0; clicavel: false
            icone: "emblem-ok-symbolic"; titulo: qsTr("Tudo certo: ninguém deve nada")
        }
        Repeater {
            model: pag.acertos
            ItemLista {
                required property var modelData
                icone: "system-users-symbolic"; clicavel: false
                titulo: qsTr("%1 deve %2 a %3").arg(modelData.de).arg(Viagens.dinheiro(modelData.valor)).arg(modelData.para)
            }
        }
    }
    ListaGrupo {
        visible: !!pag.id_ && (pag.v.gastos || []).length > 0
        titulo: qsTr("Gastos")
        Repeater {
            model: (pag.v.gastos || []).slice().reverse()
            ItemLista {
                required property var modelData
                titulo: modelData.descricao || modelData.categoria; clicavel: false
                detalhe: modelData.categoria + " · " + Viagens.dinheiro(modelData.valor) + (modelData.pagou ? " · " + qsTr("pago por %1").arg(modelData.pagou) : "")
                Botao { tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Apagar o gasto")
                        onClicado: Viagens.tirar(pag.id_, "gastos", modelData.id) }
            }
        }
    }
    Dialogo {
        id: novo
        parent: pag.jan ? pag.jan.contentItem : pag
        titulo: qsTr("Anotar um gasto"); texto: qsTr("Só para a sua conta; nada é pago aqui."); confirmar: qsTr("Salvar")
        fecharAoAceitar: false
        podeConfirmar: quanto.texto.trim() !== ""
        function pedir() { cat.atual = 0; quanto.texto = ""; desc.texto = ""; abrir() }   // "quem pagou" fica, para anotar vários seguidos
        Escolha { id: cat; width: parent.width; opcoes: Viagens.categorias }
        Campo { id: quanto; width: 200; dica: qsTr("Valor (R$)") }
        Campo { id: desc; width: parent.width; dica: qsTr("Descrição (opcional)") }
        Campo { id: pagou; width: parent.width; dica: qsTr("Quem pagou (opcional, para dividir)") }
        onAceito: {
            if (!Viagens.adicionar(pag.id_, "gastos", { categoria: Viagens.categorias[cat.atual], valor: quanto.texto, descricao: desc.texto, pagou: pagou.texto })) {
                pag.jan.avisar(qsTr("Valor inválido. Ex.: 250,00")); return }
            fechar()
        }
    }
}
