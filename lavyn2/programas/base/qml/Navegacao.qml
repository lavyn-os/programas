// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A navegação adaptável do Material 3 Expressive, pela largura da JANELA:
//   larga (> 840): gaveta com os nomes (ícone e nome lado a lado)
//   média (600 a 840): trilho com o nome embaixo
//   estreita (< 600): trilho só com os ícones
// Em cima, o botão de ação (FAB) opcional: no largo vira um botão estendido com o nome.
// Uso: Navegacao { paginas: [{chave, icone, nome, contagem?}]; atual: jan.atual; onIr: (c) => jan.atual = c
//                  acao: "Novo alarme"; iconeAcao: "list-add-symbolic"; onAcao: … }
// Nome curto opcional: {nome, nomeCurto} — o curto aparece no trilho, o completo na gaveta (a lista não muda).
// Títulos de seção: uma entrada {secao: "Conexões"} na lista (na gaveta vira o título; no trilho, um fio fino).
// Muitas páginas: a lista rola por dentro. A busca (ou outra coisa) vai em "topo", em cima, só na gaveta:
//   Navegacao { topo: [ Campo { … } ] }
Item {
    id: n
    property var paginas: []
    property string atual
    property string acao                      // vazio: sem botão de ação
    property string iconeAcao: "list-add-symbolic"
    // o botão principal na cor de destaque do Tema (contêiner da cor principal), sem o terciário rosa ("sem carnaval");
    // "destaque" volta ao terciário, se um programa precisar
    property string tipoAcao: "suave"
    property real larguraJanela: Window.window ? Window.window.width : 1200
    property bool adiarMudancaDeModo: !larguraFluida && !!Window.window && Window.window.isResizing === true
    property bool larguraFluida: true
    property real progressoAdaptacao: 1
    readonly property alias modo: faixa.modo
    // 0 = trilho, 1 = gaveta; anda numa curva enfatizada quando o modo troca (sem pulo seco). A troca só acontece
    // ao cruzar um limite (com histerese), então a animação roda uma vez, não a cada pixel do arraste.
    // Uma animação só para a navegação inteira: "fase" vai de 0 (só ícone) a 1 (trilho) a 2 (gaveta) e todos os itens
    // seguem esse mesmo número (nenhum item anima por conta própria, então nada sai de compasso nem pisca). Ela roda
    // também durante o arraste: só dispara ao cruzar um limite (com histerese), uma vez, nunca a cada pixel.
    readonly property real alvoFase: modo === "larga" ? 2 : (modo === "estreita" || apertado) ? 0 : 1
    property real fase: alvoFase
    Behavior on fase { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.002 } }
    readonly property real expansao: Math.max(0, Math.min(1, fase - 1))
    QtObject {
        id: faixa
        property string modo: "larga"
    }
    // a altura também conta: se os itens do trilho não cabem em pé, eles ficam só com o ícone (mais baixos); se nem
    // assim couberem, a lista rola para baixo (nunca para o lado). A conta usa o número de itens (não a altura
    // medida), então não há laço entre "apertado" e a altura.
    readonly property int _qtdItens: paginas.filter(p => p.secao === undefined).length
    readonly property int _qtdSecoes: paginas.length - _qtdItens
    readonly property real _alturaTrilho: 12 + (acao ? 64 : 0) + _qtdItens * 66 + _qtdSecoes * 19 + 24
    // com folga de 24 px para não alternar a cada pixel quando a altura é arrastada perto do limite
    property bool _apertado: false
    readonly property bool apertado: modo === "media" && _apertado
    function _medirAperto() {
        const alt = rol.height
        if (alt <= 0) return
        if (!_apertado && _alturaTrilho > alt) _apertado = true
        else if (_apertado && _alturaTrilho < alt - 24) _apertado = false
    }
    on_AlturaTrilhoChanged: _medirAperto()
    function modoPara(largura, anterior) {
        // Ao arrastar perto de um limite, poucos pixels não devem alternar
        // continuamente a gaveta, o trilho e a largura do conteúdo.
        const limiteLargo = anterior === "larga" ? 828 : anterior ? 852 : 840
        const limiteEstreito = anterior === "estreita" ? 612 : anterior ? 588 : 600
        return largura > limiteLargo ? "larga" : largura >= limiteEstreito ? "media" : "estreita"
    }
    function sincronizarModo() {
        const novo = modoPara(larguraJanela, faixa.modo)
        if (novo !== faixa.modo) faixa.modo = novo
    }
    Component.onCompleted: faixa.modo = modoPara(larguraJanela, "")
    onLarguraJanelaChanged: if (!adiarMudancaDeModo) sincronizarModo()
    onAdiarMudancaDeModoChanged: if (!adiarMudancaDeModo) sincronizarModo()
    default property alias pe: pe.data       // coisas no pé (ex.: "Sobre")
    property alias topo: topo.data           // em cima da lista, só na gaveta (ex.: a busca)
    signal ir(string chave)
    signal acaoClicada()
    width: larguraFluida
           ? 72 + 24 * Math.max(0, Math.min(1, (larguraJanela - 560) / 100))
                + 168 * Math.max(0, Math.min(1, (larguraJanela - 760) / 180))
           : modo === "larga" ? 264 : modo === "media" ? 96 : 72
    Behavior on width { enabled: !n.larguraFluida && Kit.molas && !n.adiarMudancaDeModo && (!Kit.redimensionando || Kit.adaptando); SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } }
    clip: true
    Column {
        id: topo
        visible: n.modo === "larga" && children.length > 0
        x: 12; y: 12; width: n.width - 24; spacing: 8
        height: visible ? implicitHeight : 0
    }
    Flickable {
        id: rol
        anchors { left: parent.left; right: parent.right; top: topo.visible ? topo.bottom : parent.top
                  topMargin: topo.visible ? 8 : 0; bottom: pe.top; bottomMargin: 8 }
        contentHeight: col.height + 24
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        clip: true
        onHeightChanged: n._medirAperto()
        RodaSuave { lista: rol }
        Column {
            id: col
            x: 12 * n.expansao
            width: n.width - 24 * n.expansao
            y: 12; spacing: 6 - 4 * n.expansao
            // o botão de ação: quadrado de cantos suaves (FAB) no trilho, estendido com o nome na gaveta
            Item {
                visible: !!n.acao
                width: parent.width; height: visible ? (n.modo === "estreita" ? 56 : 64) : 0
                Botao {
                    x: 4 * n.expansao + (parent.width - width) / 2 * (1 - n.expansao)
                    tipo: n.tipoAcao; tamanho: n.modo === "estreita" ? "m" : "g"
                    icone: n.iconeAcao; texto: n.modo === "larga" ? n.acao : ""
                    dica: n.acao
                    selecionado: false
                    principal: true             // o principal da tela: só ele tem a mola
                    onClicado: n.acaoClicada()
                }
            }
            // o modelo é só a QUANTIDADE: quando o programa refaz a lista (nome curto no trilho, contagem nova), os
            // itens ficam e só os textos mudam; nada é recriado no meio da troca trilho/gaveta
            Repeater {
                model: n.paginas.length
                Loader {
                    required property int index
                    readonly property var modelData: n.paginas[index] || ({})
                    width: col.width
                    sourceComponent: modelData.secao !== undefined ? secao : item
                    Component {
                        id: secao
                        Item {
                            width: col.width
                            height: 13 + 27 * n.expansao
                            Text {
                                opacity: n.expansao * n.expansao
                                visible: opacity > 0.01
                                x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                                text: modelData.secao; color: Tema.sub
                                font.pixelSize: 12; font.weight: Font.DemiBold
                            }
                            Rectangle {
                                visible: opacity > 0.01
                                anchors.centerIn: parent; width: 32; height: 1; color: Tema.contorno; opacity: 0.5 * (1 - n.expansao)
                            }
                        }
                    }
                    Component {
                        id: item
                        Item {
                            width: col.width; height: t.height
                            ItemTrilho {
                                id: t
                                // no trilho a largura é a do próprio item (não muda a cada pixel do arraste, então o item não
                                // se refaz); vai para a largura da coluna junto com a expansão para a gaveta
                                width: n.expansao > 0 ? implicitWidth + (col.width - implicitWidth) * n.expansao : implicitWidth
                                x: (col.width - width) / 2
                                icone: modelData.icone; texto: n.modo !== "larga" && modelData.nomeCurto ? modelData.nomeCurto : modelData.nome; contagem: modelData.contagem || 0
                                atual: n.atual === modelData.chave
                                faseFora: n.fase !== undefined ? n.fase : -1   // padrão: o item anima sozinho
                                opacity: 0.72 + 0.28 * n.progressoAdaptacao
                                transform: Translate { x: -5 * (1 - n.progressoAdaptacao) }
                                opacidadeRotulo: n.larguraFluida ? Math.max(0, Math.min(1, (n.width - 210) / 42)) : 1
                                onClicado: n.ir(modelData.chave)
                            }
                        }
                    }
                }
            }
        }
    }
    Column { id: pe; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 12; leftMargin: 12; rightMargin: 12 } spacing: 4 }
}
