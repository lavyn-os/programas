// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Rolagem {
    id: pag
    coluna.spacing: 24
    function focarBusca() { filtroCidade.entrada.forceActiveFocus(); filtroCidade.entrada.selectAll() }
    readonly property string _termo: filtroCidade.texto.trim().toLowerCase()
    readonly property var _cidadesVisiveis: {
        const todas = Dados.d.cidades || []
        if (!_termo) return todas
        return todas.filter(c => (c.nome || "").toLowerCase().indexOf(_termo) >= 0)
    }
    readonly property var _sugestoesAdd: {
        if (!_termo) return []
        const res = []
        const nomes = Dados.nomesCidades || []
        for (let i = 0; i < nomes.length && res.length < 8; i++) {
            if (nomes[i].toLowerCase().indexOf(_termo) >= 0) res.push({ idx: i, nome: nomes[i] })
        }
        return res
    }
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Mundo"); sub: qsTr("Que horas são em outras cidades, e a diferença para você.") }
    Campo {
        id: filtroCidade
        width: Math.min(parent.width, 380)
        dica: qsTr("Filtrar ou procurar cidade… (Ctrl+F)")
        Keys.onEscapePressed: if (texto) texto = ""
    }
    // conversor: arrastar a régua muda a hora daqui e todas as cidades juntas (em horas cheias)
    Column {
        visible: Dados.d.cidades.length > 0
        width: parent.width; spacing: 4
        Texto { width: parent.width; papel: "legenda"; wrapMode: Text.NoWrap
                text: regua.valor === 0 ? qsTr("Agora. Arraste para ver outra hora.")
                                        : qsTr("Se aqui forem %1 (%2%3 h)").arg(Dados.horaAquiDesloc(regua.desl)).arg(regua.valor > 0 ? "+" : "−").arg(Math.abs(regua.valor)) }
        Row {
            width: parent.width; spacing: 10
            Deslizante { id: regua; readonly property int desl: Math.round(valor) * 60
                         width: parent.width - agora.width - 10; anchors.verticalCenter: parent.verticalCenter
                         de: -12; ate: 12; valor: 0; onMovido: (v) => valor = Math.round(v) }
            Botao { id: agora; tipo: "tonal"; texto: qsTr("Agora"); enabled: regua.valor !== 0; onClicado: regua.valor = 0 }
        }
    }
    Grid {
        id: grade
        visible: pag._cidadesVisiveis.length > 0
        width: parent.width
        columns: Math.max(1, Math.min(4, Math.floor((width + 10) / 230)))
        spacing: 10
        Repeater {
            model: pag._cidadesVisiveis
            Rectangle {
                id: cardCid
                required property var modelData
                required property int index
                readonly property int idxReal: (Dados.d.cidades || []).findIndex(x => x.nome === modelData.nome)
                width: (grade.width - (grade.columns - 1) * grade.spacing) / grade.columns
                height: 96; radius: Kit.raioCartao; color: Kit.cartao
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: (pt) => pag.Window.window.abrirMenuCidade(cardCid, pt.position.x, pt.position.y, cardCid.modelData, cardCid.idxReal)
                }
                Column {
                    x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 76
                    Text { text: { Dados.tique; return regua.valor === 0 ? Dados.horaEm(modelData.tz) : Dados.horaEmDesloc(modelData.tz, regua.desl) } color: Tema.texto; font.pixelSize: 30; font.weight: Font.Light }
                    Texto { width: parent.width; papel: "legenda"; wrapMode: Text.NoWrap
                            text: { Dados.tique; return modelData.nome + " · " + Dados.diferenca(modelData.tz) } }
                }
                Botao { id: btMaisCid; anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 8 }
                        tipo: "icone"; icone: "view-more-symbolic"; tamIcone: 16; dica: qsTr("Opções")
                        onClicado: pag.Window.window.abrirMenuCidade(btMaisCid, 0, btMaisCid.height + 4, cardCid.modelData, cardCid.idxReal) }
            }
        }
    }
    // vazio: a tela vazia do molde (C), símbolo com a órbita (animação B: monta por partes e faz a ação)
    Vazio {
        visible: !Dados.d.cidades.length
        width: parent.width
        simbolo: "lavyn-mundo-symbolic"; cor: "verde"
        titulo: qsTr("Nenhuma cidade ainda")
        texto: qsTr("Escolha uma cidade abaixo para ver a hora dela e a diferença para você.")
    }
    Texto { visible: Dados.d.cidades.length > 0 && !pag._cidadesVisiveis.length && !!pag._termo; papel: "legenda"
            text: qsTr("Nenhuma cidade adicionada corresponde a “%1”.").arg(filtroCidade.texto.trim()) }
    Flow {
        visible: pag._sugestoesAdd.length > 0
        width: parent.width; spacing: 8
        Repeater {
            model: pag._sugestoesAdd
            Botao {
                required property var modelData
                tipo: "tonal"; tamanho: "p"; icone: "list-add-symbolic"
                texto: modelData.nome
                onClicado: { Dados.addCidade(modelData.idx); filtroCidade.texto = "" }
            }
        }
    }
    Texto { color: Tema.pri; font.pixelSize: 15; font.weight: Font.DemiBold; wrapMode: Text.NoWrap; text: qsTr("Adicionar cidade") }
    Row {
        spacing: 10
        Escolha { id: cidade; opcoes: Dados.nomesCidades }
        Botao { texto: qsTr("Adicionar"); icone: "list-add-symbolic"; tipo: "tonal"; onClicado: Dados.addCidade(cidade.atual) }
    }
}
