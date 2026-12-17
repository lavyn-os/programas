// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// As páginas de lista (Agenda, Contatos, Anotações, Feriados) no Material 3 Expressive: título, explicação, um botão
// se houver e as listas agrupadas (ListaGrupo + ItemLista: cantos grandes nas pontas, sem divisórias, o ícone no
// círculo no tom neutro; cor de assunto só quando informa, como o tipo de feriado). Cada {secao} abre um grupo novo
// com o nome em cima. Vazio: o estado vazio padrão (ilustração plana 240×200, título e frase).
// itens: [{secao: "…"}] (cabeçalho) ou [{titulo, sub, dia, icone, assunto}] (dia = "AAAA-MM-DD": tocar abre o dia)
Rolagem {
    id: pg
    property string titulo
    property string sub
    property string vazio
    property string tituloVazio
    property string botao
    property string icone: "x-office-calendar-symbolic"       // o ícone das linhas, quando o item não traz o seu
    property string assunto: ""
    property string simboloVazio: icone
    property int varianteVazio: 0
    property bool pronto: true                                   // false: "lendo…" (a onda anda)
    property var itens: []
    property bool buscavel: true
    property alias termoBusca: campoFiltro.texto
    function focarBusca() { campoFiltro.entrada.forceActiveFocus() }
    function limparBusca() { campoFiltro.texto = "" }
    signal abrirDia(string dia)
    signal botaoClicado()
    // os itens soltos viram grupos: cada seção começa um (filtrados pelo termo quando houver)
    readonly property string _termo: campoFiltro.texto.trim().toLowerCase()
    readonly property var grupos: {
        const g = []
        let atual = null
        const t = _termo
        for (const x of itens) {
            if (x.secao !== undefined) { atual = { titulo: x.secao, itens: [] }; g.push(atual); continue }
            if (t) {
                const hay = ((x.titulo || "") + " " + (x.sub || "")).toLowerCase()
                if (hay.indexOf(t) < 0) continue
            }
            if (!atual) { atual = { titulo: "", itens: [] }; g.push(atual) }
            atual.itens.push(x)
        }
        return g.filter(gr => gr.itens.length > 0)
    }
    readonly property int _totalVisivel: grupos.reduce((s, gr) => s + gr.itens.length, 0)
    // o título do molde (C): "CALENDÁRIO" em cima, o título grande e leve, a frase e o resumo
    CabecalhoPagina { programa: qsTr("Calendário"); titulo: pg.titulo; sub: pg.sub
                      resumo: pg.pronto && pg.itens.length ? [qsTr("%1 itens").arg(pg._totalVisivel)] : [] }
    Flow {
        width: parent.width; spacing: 10
        visible: !!pg.botao || (pg.buscavel && pg.pronto && (pg.itens.length > 0 || !!pg._termo))
        Botao { visible: !!pg.botao; texto: pg.botao; icone: "list-add-symbolic"; tipo: "tonal"; onClicado: pg.botaoClicado() }
        Campo {
            id: campoFiltro
            visible: pg.buscavel && pg.pronto && (pg.itens.length > 0 || !!pg._termo)
            width: Math.min(parent.width, 340)
            dica: qsTr("Filtrar nesta lista…")
            Keys.onEscapePressed: if (texto) texto = ""
        }
    }
    ProgressoOnda { visible: !pg.pronto; width: Math.min(parent.width, 320); indefinido: true; reta: true }
    Texto { visible: pg.pronto && pg.itens.length > 0 && !pg.grupos.length && !!pg._termo; width: parent.width; papel: "legenda"
            text: qsTr("Nenhum item encontrado para “%1”.").arg(campoFiltro.texto.trim()) }
    Texto { visible: !pg.itens.length && !pg.pronto; width: parent.width; text: pg.vazio; font.pixelSize: 14; color: Tema.sub }
    Item { width: 1; height: 12; visible: !pg.itens.length && pg.pronto }
    Vazio {
        width: parent.width
        visible: !pg.itens.length && pg.pronto
        simbolo: pg.simboloVazio; variante: pg.varianteVazio
        titulo: pg.tituloVazio; texto: pg.vazio
    }
    Repeater {
        model: pg.grupos
        ListaGrupo {
            id: grupo
            required property var modelData
            required property int index
            width: pg.coluna.width
            titulo: modelData.titulo
            topPadding: index && modelData.titulo ? 8 : 0
            Repeater {
                model: grupo.modelData.itens
                ItemLista {
                    id: linha
                    required property var modelData
                    icone: modelData.icone || pg.icone
                    assunto: modelData.assunto || pg.assunto
                    titulo: modelData.titulo || ""; detalhe: modelData.sub || ""
                    clicavel: !!modelData.dia
                    onClicado: pg.abrirDia(modelData.dia)
                    Simbolo { visible: linha.clicavel; nome: "go-next-symbolic"; tam: 16; cor: Tema.sub }
                }
            }
        }
    }
}
