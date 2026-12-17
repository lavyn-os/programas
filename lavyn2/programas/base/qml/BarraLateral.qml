// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 (Configurações C): a barra lateral de páginas de todos os programas. Cada página: o Circulo da cor do
// assunto, o nome e a dica embaixo; a escolhida fica numa pílula tonal com o anel aceso.
// itens: [{ chave, nome, dica, icone, cor }]; { secao: "Nome" } vira um título de seção (estreita: um fio)
// lado: componente opcional à direita de cada item (recebe "dados" = o item; ex.: contagem, miniaturas)
// pe: o que vier em "pe" fica preso embaixo da lista (ex.: o espaço do disco)   (cor: azul, verde, lilas, laranja, amarelo, ciano, vermelho, cinza, rosa)
// comPesquisa: a pesquisa no topo (texto controlado por quem usa: textoPesquisa + onPesquisaEditada)
// topo: o que vier dentro fica em cima da lista (ex.: o botão principal "Novo").
// Janela compacta (≤ 600 px): só os círculos (72 px); média (< 920 px): 248 px; larga: 292 px.
// 08/12 à tarde (criador: "esses círculos de moldura não gostei na barra lateral"): os ícones ficam SIMPLES, sem círculo
// e sem anel; a página escolhida continua na pílula tonal. "circulos: true" volta os círculos coloridos (sem anel),
// só onde isso é o jeito do programa (as Configurações).
// Uso: BarraLateral { itens: jan.paginas; atual: jan.atual; onEscolhido: (c) => jan.ir(c) }
Rectangle {
    id: lat
    property var itens: []
    property string atual
    property bool comPesquisa: false          // o programa cuida da própria busca
    // a pesquisa fica no alto da lateral em todos os programas (criador, 08/12). Quando o programa não tem busca
    // própria, ela filtra as páginas da lateral pelo nome e pela dica.
    property bool pesquisaSozinha: false   // pesquisa só onde o programa pede (09/12)
    readonly property bool _auto: !comPesquisa && pesquisaSozinha
    property string _filtro
    readonly property var _itensVistos: {
        if (!_auto || !_filtro.trim()) return itens
        const t = _filtro.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
        const sem = (x) => (x || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
        return itens.filter(i => i.secao === undefined && (sem(i.nome).includes(t) || sem(i.dica).includes(t)))
    }
    property bool circulos: false
    property bool mostrarDica: true         // a frase embaixo do nome (a pesquisa continua usando a dica)
    property bool circulosFortes: false     // os círculos na cor forte com o símbolo branco (Configurações, 17/12)
    property string textoPesquisa
    property string dicaPesquisa: qsTr("Pesquisar")
    property string semResultado: qsTr("Nada encontrado.")
    default property alias topo: extra.data
    property alias pe: rodape.data
    property Component lado: null
    property alias pesquisa: pq
    // Compacto (criador, 08/12): a lateral fica só com os ícones; o botão de menu abre a barra inteira
    readonly property bool _janelaEstreita: !!Window.window && Window.window.compacta === true
    readonly property bool soIcones: Kit.estilo === "a" && !_janelaEstreita
    property bool aberta: false
    property bool estreita: _janelaEstreita || (soIcones && !aberta)
    readonly property bool _media: !!Window.window && Window.window.densidade === "media"
    signal escolhido(string chave)
    onEscolhido: { aberta = false; _filtro = "" }
    signal pesquisaEditada(string t)
    signal pesquisaConfirmada()
    width: estreita ? 72 : _media ? 248 : 292
    Behavior on width { enabled: Kit.molas && (!Kit.redimensionando || Kit.adaptando); SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } }
    color: "transparent"
    Column {
        id: cabeca
        x: 12; y: 12; width: lat.width - 24; spacing: 10
        Botao { visible: lat.soIcones; tipo: "icone"; icone: lat.aberta ? "go-previous-symbolic" : "open-menu-symbolic"
                dica: lat.aberta ? qsTr("Fechar a barra") : qsTr("Abrir a barra"); onClicado: lat.aberta = !lat.aberta }
        // só com os ícones: a lupa abre a barra já no campo de pesquisa
        Botao { visible: lat.soIcones && !lat.aberta && (lat.comPesquisa || lat._auto) && !pq.noTitulo; tipo: "icone"; icone: "system-search-symbolic"
                dica: lat.dicaPesquisa; onClicado: { lat.aberta = true; Qt.callLater(() => pq.entrada.forceActiveFocus()) } }
        Pesquisa {
            id: pq
            // vai para o meio da barra de título da janela (criador, 08/12)
            readonly property bool noTitulo: !!Window.window && !!Window.window.vagaPesquisa
            Component.onCompleted: if (noTitulo) { parent = Window.window.vagaPesquisa; x = 0; alto = 34; anchors.verticalCenter = parent.verticalCenter }
            visible: (lat.comPesquisa || lat._auto) && (noTitulo || !lat.estreita); width: parent ? parent.width : 0
            fundo: noTitulo && Window.window && Window.window._comMica ? (Tema.escuro ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.07)) : Tema.tonal
            texto: lat._auto ? lat._filtro : lat.textoPesquisa; dica: lat.dicaPesquisa
            onEditado: (t) => { if (lat._auto) lat._filtro = t; else lat.pesquisaEditada(t) }
            onConfirmado: { if (lat._auto) { if (lat._itensVistos.length) lat.escolhido(lat._itensVistos[0].chave) } else lat.pesquisaConfirmada() }
        }
        Column { id: extra; width: parent.width; spacing: 8; visible: children.length > 0 }
        Text { visible: !lat.estreita && (lat._auto ? !!lat._filtro && lat._itensVistos.length === 0 : lat.comPesquisa && !!lat.textoPesquisa && lat.itens.length === 0); text: lat.semResultado
               color: Tema.sub; font.pixelSize: 13; leftPadding: 8 }
    }
    ListView {
        id: lista
        anchors { top: cabeca.bottom; topMargin: 10; bottom: rodape.top; left: parent.left; right: parent.right }
        leftMargin: 12; rightMargin: 12; bottomMargin: 12
        clip: true; spacing: Kit.estilo === "b" ? 2 : 4
        boundsBehavior: Flickable.StopAtBounds
        model: lat._itensVistos
        delegate: Item {
            id: it
            required property var modelData
            required property int index
            readonly property bool ehSecao: modelData.secao !== undefined
            readonly property bool escolhida: !ehSecao && lat.atual === modelData.chave
            width: lista.width - 24
            readonly property bool comDica: !!modelData.dica && !lat.estreita && lat.mostrarDica
            height: ehSecao ? (lat.estreita ? 13 : 34) : comDica ? Kit.m.trilhoGaveta + 10 : Kit.m.trilhoGaveta  // estilo da interface (08/12)
            scale: !it.ehSecao && area.pressed ? 0.985 : 1.0
            Behavior on scale { enabled: Kit.molas; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Text { visible: it.ehSecao && !lat.estreita; x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                   width: parent.width - 28; elide: Text.ElideRight; text: it.modelData.secao || ""
                   color: Tema.sub; font.pixelSize: 12; font.weight: Font.DemiBold }
            Rectangle { visible: it.ehSecao && lat.estreita; anchors.centerIn: parent; width: 24; height: 1; color: Tema.contorno }
            Rectangle {
                visible: !it.ehSecao
                anchors.fill: parent; radius: height / 2
                color: Kit.alfa(Tema.texto, 0.06)
                opacity: !it.escolhida && area.containsMouse ? 1 : 0
                Behavior on opacity { OpacityAnimator { duration: Kit.tEfeitoRapido } }
            }
            Rectangle {
                visible: !it.ehSecao
                anchors.fill: parent; radius: height / 2
                color: Kit.escolhidoFundo
                opacity: it.escolhida ? 1 : 0
                Behavior on opacity { OpacityAnimator { duration: Kit.tEfeitoRapido } }
                transform: Scale {
                    origin.x: it.width / 2; origin.y: it.height / 2
                    xScale: it.escolhida ? 1.0 : 0.84
                    Behavior on xScale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.002 } }
                }
            }
            Circulo {
                id: circ
                visible: !it.ehSecao
                // a coluna do símbolo tem sempre 40 px (17/12): com ou sem a frase embaixo, os nomes começam no
                // mesmo lugar (antes o círculo menor puxava o nome 8 px para a esquerda)
                x: lat.estreita ? 8 : 8 + (40 - tam) / 2; anchors.verticalCenter: parent.verticalCenter
                tam: it.comDica ? 40 : 32
                simbolo: it.modelData.icone || ""
                cor: it.modelData.cor || "azul"
                forte: lat.circulosFortes; simples: !lat.circulos; corSimples: it.escolhida ? (Kit.moderno ? Kit.escolhidoTinta : Tema.pri) : Tema.sub
                aceso: it.escolhida
                scale: it.escolhida ? 1.06 : 1
                Behavior on scale { SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } }
            }
            Loader {
                id: ladoIt
                active: !!lat.lado && !it.ehSecao && !lat.estreita
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                sourceComponent: lat.lado
                property var dados: it.modelData
                property bool escolhida: it.escolhida
            }
            Column {
                visible: !lat.estreita && !it.ehSecao
                x: 8 + 40 + 14; anchors.verticalCenter: parent.verticalCenter
                width: it.width - x - 12 - (ladoIt.item ? ladoIt.item.width + 8 : 0); spacing: 1
                Text { width: parent.width; elide: Text.ElideRight; text: it.modelData.nome || ""
                       color: it.escolhida ? Kit.escolhidoTinta : Tema.texto
                       font.pixelSize: 14; font.weight: it.escolhida ? Font.DemiBold : Font.Medium }
                Text { visible: it.comDica; width: parent.width; elide: Text.ElideRight; text: it.modelData.dica || ""
                       color: it.escolhida ? Kit.escolhidoTinta : Tema.sub; opacity: 0.85; font.pixelSize: 12 }
            }
            MouseArea { id: area; enabled: !it.ehSecao; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lat.escolhido(it.modelData.chave) }
            Accessible.role: it.ehSecao ? Accessible.Heading : Accessible.PageTab
            Accessible.name: (it.ehSecao ? modelData.secao : modelData.nome) || ""
        }
    }
    Column {
        id: rodape
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12
                  bottomMargin: children.length > 0 ? 12 : 0 }
        spacing: 8
    }
}
