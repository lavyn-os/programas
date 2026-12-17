// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Indicadores públicos do Banco Central: Selic, CDI, IPCA, dólar e euro (com a data de cada um) e o gráfico do escolhido.
// Escolha A do criador em 08/12 ("Painel do mercado", no molde das Configurações C): no topo a Faixa azul do kit com a
// tela de gráfico realista em órbita e a Selic de hoje subindo contando. Embaixo, um cartão por indicador com a seta
// de subiu/caiu e a linha que se desenha, o gráfico do escolhido e de onde vêm os números. No Avançado, o número
// anterior e a diferença de cada um. Sem internet e sem nada guardado: o roteador realista e o botão de tentar de novo.
Rolagem {
    id: pag
    readonly property var chaves: [["selic", "Selic"], ["cdi", "CDI"], ["ipca", "IPCA"], ["dolar", "Dólar"], ["euro", "Euro"]]
    property int escolhido: 0
    readonly property string chave: chaves[escolhido][0]
    readonly property bool temDados: Object.keys(Dados.ind).length > 0
    readonly property bool moeda: chave === "dolar" || chave === "euro"
    function fmt(ch, v) {
        if (v === undefined) return "—"
        return (ch === "dolar" || ch === "euro") ? Dados.dinheiro(v).replace(/(,\d\d)$/, "$1") : Dados.porcento(v)
    }
    // o painel mostra a linha de todos: pede o histórico de cada indicador uma vez (de novo só depois de 20 s)
    property var pedidos: ({})
    function pedirHistoricos() {
        if (!pag.temDados) return
        const agora = Date.now()
        for (const c of chaves) {
            if (Dados.historico[c[0]] || (pedidos[c[0]] && agora - pedidos[c[0]] < 20000)) continue
            pedidos[c[0]] = agora
            Dados.buscarHistorico(c[0])
        }
    }
    Component.onCompleted: {
        pedirHistoricos()
        selicVista = Qt.binding(() => pag.selic ? pag.selic.valor : 0)      // a Selic sobe contando ao abrir
    }
    Connections { target: Dados; function onIndMudou() { if (Dados.estado !== "buscando") pag.pedirHistoricos() } }
    onChaveChanged: pedirHistoricos()
    // se o histórico de algum não veio (o site do Banco Central às vezes recusa pedidos seguidos), tenta de novo: até 3 vezes
    property int tentativas: 0
    Timer {
        interval: 21000; repeat: true
        running: pag.visible && pag.temDados && pag.tentativas < 3 && Dados.estado === ""
                 && pag.chaves.some(c => !Dados.historico[c[0]])
        onTriggered: { pag.tentativas++; pag.pedirHistoricos() }
    }
    coluna.spacing: 20

    readonly property var selic: Dados.ind.selic || null
    property real selicVista: 0
    Behavior on selicVista { NumberAnimation { duration: Tema.animar ? 1200 : 0; easing.type: Easing.OutCubic } }
    readonly property real difSelic: selic && selic.antes !== undefined ? selic.valor - selic.antes : 0
    Faixa {
        cor: "azul"
        objeto: "arte/tela-grafico-folha.png"; quadros: 35                   // a tela de gráfico realista (padrão Blender)
        titulo: pag.selic ? qsTr("Selic hoje: %1").arg(Dados.porcento(pag.selicVista)) : qsTr("Indicadores")
        texto: (Math.abs(pag.difSelic) > 1e-9 ? (pag.difSelic > 0 ? qsTr("Subiu: antes era %1. ") : qsTr("Caiu: antes era %1. "))
                                                .arg(Dados.porcento(pag.selic.antes)) : "")
             + (Dados.estado === "buscando" ? qsTr("Buscando os números no Banco Central…")
                : Dados.atualizado ? qsTr("Banco Central do Brasil · atualizado em %1").arg(Dados.atualizado)
                : qsTr("Banco Central do Brasil"))
    }
    // sem internet e sem nada guardado: a tela toda vira o aviso
    Vazio {
        visible: !pag.temDados && Dados.estado !== "buscando"
        objeto: "arte/roteador-folha.png"; quadros: 32; cor: "azul"          // o roteador realista (padrão Blender)
        titulo: qsTr("Sem internet")
        texto: qsTr("Os indicadores vêm do site aberto do Banco Central. Os simuladores e a sua carteira funcionam sem internet.")
        Botao { tipo: "cheio"; texto: qsTr("Tentar de novo"); icone: "view-refresh-symbolic"; onClicado: Dados.atualizar() }
    }
    // com valores guardados mas sem internet agora: um aviso pequeno em cima
    ListaGrupo {
        visible: pag.temDados && Dados.estado === "sem-internet"
        ItemLista {
            icone: "network-offline-symbolic"; clicavel: false
            titulo: qsTr("Sem internet agora")
            detalhe: qsTr("Mostrando os últimos números guardados, com a data de cada um.")
            Botao { tipo: "plano"; texto: qsTr("Tentar de novo"); onClicado: Dados.atualizar() }
        }
    }
    // o painel do mercado: um cartão por indicador, com a linha dos últimos meses; tocar escolhe o do gráfico grande
    Grid {
        id: fichas
        visible: pag.temDados
        width: parent.width
        columns: width >= 700 ? 5 : width >= 420 ? 3 : 2
        spacing: 12
        Repeater {
            model: pag.chaves
            CartaoIndicador {
                required property var modelData
                required property int index
                readonly property var d: Dados.ind[modelData[0]] || ({})
                width: (fichas.width - fichas.spacing * (fichas.columns - 1)) / fichas.columns
                ordem: index
                nome: d.nome || modelData[1]
                valor: pag.fmt(modelData[0], d.valor)
                detalhe: d.unidade || ""; dataNumero: d.data || ""
                dif: d.antes !== undefined ? d.valor - d.antes : 0            // a cor só informa: subiu ou caiu desde o número anterior
                pontos: Dados.historico[modelData[0]] || []
                escolhido: pag.escolhido === index
                onClicado: pag.escolhido = index
            }
        }
    }
    Cartao {
        visible: pag.temDados
        width: parent.width
        // o mesmo contorno fino dos cartões de cima (17/12: sem ele o gráfico parecia solto e fora da linha das fichas)
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)
        folgaV: 18
        espaco: 14
        Texto { width: parent.width; papel: "secao"; text: (Dados.ind[pag.chave] ? Dados.ind[pag.chave].nome : pag.chaves[pag.escolhido][1]) + ({ selic: qsTr(" nos últimos 2 anos"), ipca: qsTr(" nos últimos 3 anos") }[pag.chave] || qsTr(" no último ano")) }
        GrupoBotoes {
            width: Math.min(parent.width, implicitWidth)
            tamanho: parent.width < 420 ? "pp" : "p"
            controlado: true
            atual: pag.escolhido
            opcoes: pag.chaves.map(c => [c[1]])
            onEscolhido: (i) => pag.escolhido = i
        }
        Grafico {
            width: parent.width; height: 220
            visible: !!Dados.historico[pag.chave]
            pontos: Dados.historico[pag.chave] || []
            formatar: (v) => pag.fmt(pag.chave, v)
        }
        Texto { visible: !Dados.historico[pag.chave]; width: parent.width; papel: "legenda"
                text: Dados.estado === "sem-internet" ? qsTr("O gráfico aparece quando a internet voltar.") : qsTr("Carregando o gráfico…") }
    }
    // de onde vêm os números (o roteador realista) e o botão de buscar de novo
    Cartao {
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)   // contorno fino, como as fichas
        visible: pag.temDados
        width: parent.width; folgaV: 14
        Item {
            width: parent.width; height: Math.max(96, colRede.implicitHeight)
            ObjetoReal { id: rot; width: 128; height: 96; anchors.verticalCenter: parent.verticalCenter
                         folha: "arte/roteador-folha.png"; quadros: 32; colunas: 8; quadroL: 320; quadroA: 240; fps: 15
                         Component.onCompleted: if (visible) Qt.callLater(tocar) }
            Column {
                id: colRede
                anchors { left: rot.right; leftMargin: 12; right: btAtualizar.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 4
                Texto { width: parent.width; papel: "forte"; text: qsTr("Atualiza sozinho pela internet") }
                Texto { width: parent.width; papel: "legenda"
                        text: qsTr("Dados públicos do Banco Central do Brasil. Os simuladores e a sua carteira funcionam sem internet.") }
            }
            Botao { id: btAtualizar; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    tipo: parent.width < 460 ? "icone" : "tonal"; icone: "view-refresh-symbolic"
                    texto: parent.width < 460 ? "" : qsTr("Atualizar agora"); dica: qsTr("Atualizar agora")
                    enabled: Dados.estado !== "buscando"; onClicado: Dados.atualizar() }
        }
    }
    // Avançado (Normal | Avançado na barra de título): o número anterior e a diferença de cada indicador
    ListaGrupo {
        visible: pag.temDados && pag.Window.window && pag.Window.window.avancado === true
        titulo: qsTr("Número anterior e diferença")
        Repeater {
            model: pag.chaves
            ItemLista {
                required property var modelData
                readonly property var d: Dados.ind[modelData[0]] || ({})
                readonly property real dif: d.antes !== undefined ? d.valor - d.antes : 0
                clicavel: false
                titulo: (d.nome || modelData[1]) + ": " + pag.fmt(modelData[0], d.valor)
                detalhe: d.antes !== undefined ? qsTr("Antes: %1 · diferença: %2").arg(pag.fmt(modelData[0], d.antes))
                                                    .arg((dif > 0 ? "+" : "") + Number(dif).toLocaleString(Qt.locale("pt_BR"), "f", 4))
                                               : qsTr("Sem número anterior guardado")
            }
        }
    }
}
