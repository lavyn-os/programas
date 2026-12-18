// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Agora: o banner (a hora grande, a data e o próximo alarme), o resumo (alarmes, timers e ações, mundo, timer rápido) e a Iryn no pé
Rolagem {
    id: pag
    preencher: true
    readonly property var d: Dados.d
    readonly property bool duas: width > 640           // compacta: os cartões um embaixo do outro
    coluna.spacing: 24
    // o tempo de agora na cidade escolhida (ícone, temperatura, céu e cidade), como no 1.0; sem previsão, nada
    property var prev: null
    Component.onCompleted: Previsao.pedir("previsao", {}, (r) => { if (r && !r.erro && !r.semCidade && r.temp !== null && r.temp !== undefined) pag.prev = r })
    // ───────── opção B (escolha do criador, 08/12): o relógio digital gigante, os números rolam ao mudar e o anel de
    // 60 pontos enche com os segundos (só anda com a janela à vista: o tique para escondida/minimizada) ─────────
    readonly property int seg: { Dados.tique; return new Date().getSeconds() }
    Item {
        id: topo
        width: parent.width
        height: anel.height
        Item {
            id: anel
            readonly property real lado: Math.min(topo.width, 520)
            readonly property real r: lado / 2 - 14
            width: lado; height: lado
            anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: 60
                Rectangle {
                    required property int index
                    readonly property bool cheio: index <= pag.seg
                    readonly property real a: index * Math.PI / 30
                    width: cheio ? 12 : 8; height: width; radius: width / 2
                    x: anel.width / 2 + Math.sin(a) * anel.r - width / 2
                    y: anel.height / 2 - Math.cos(a) * anel.r - height / 2
                    color: cheio ? Tema.pri : Kit.trilho
                    opacity: cheio && index !== pag.seg ? 0.85 : 1
                    Behavior on width { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando) && Tema.animar); SpringAnimation { spring: Kit.molaQt("rapida", false, false)[0]; damping: Kit.molaQt("rapida", false, false)[1]; epsilon: 0.25 } }
                }
            }
            Rectangle {                                     // o halo do segundo de agora
                readonly property real a: pag.seg * Math.PI / 30
                width: 26; height: 26; radius: 13; color: Tema.pri; opacity: 0.28
                x: anel.width / 2 + Math.sin(a) * anel.r - 13; y: anel.height / 2 - Math.cos(a) * anel.r - 13
            }
            Column {
                anchors.centerIn: parent
                spacing: 8
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property string hm: { Dados.tique; return Dados.horaAgora() }
                    readonly property real tam: Math.round(anel.lado * 0.29)
                    Repeater {
                        model: 5
                        Digito { required property int index; tam: parent.tam; texto: parent.hm.charAt(index); pisca: index === 2 }
                    }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: { Dados.tique; return Dados.dataDeHoje() }
                       color: Tema.sub; font.pixelSize: anel.lado < 420 ? 15 : 20 }
                Item { width: 1; height: 8 }
                Flow {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(anel.lado * 0.74, implicitW); spacing: 8
                    readonly property real implicitW: chipA.implicitWidth + (chipT.visible ? chipT.implicitWidth + 8 : 0)
                    Botao { id: chipA; tipo: "tonal"; tamanho: "pp"; icone: "lavyn-alarme-symbolic"
                            texto: { Dados.tique; pag.d; return Dados.proximoAlarme() } onClicado: pag.Window.window.ir("alarmes") }
                    Botao { id: chipT; visible: !!pag.prev; tipo: "tonal"; tamanho: "pp"; icone: pag.prev ? pag.prev.icone || "" : ""
                            texto: pag.prev ? Math.round(pag.prev.temp) + "° " + qsTr("em %1").arg(pag.prev.cidade.split(",")[0]) : "" }
                }
            }
        }
    }
    // as cidades e o timer que está rodando, em cartões lado a lado (opção B)
    Grid {
        id: faixaMundo
        width: parent.width
        readonly property var timer: { Dados.tique; return pag.d.timers.find(t => t.estado === "rodando") || null }
        readonly property var itens: pag.d.cidades.slice(0, timer ? 3 : 4).map(c => ({ nome: c.nome, tz: c.tz }))
                                         .concat(timer ? [{ nome: timer.nome || qsTr("Timer"), timer: true }] : [])
        visible: itens.length > 0
        columns: Math.max(1, Math.min(itens.length, Math.floor((width + 12) / 220)))
        spacing: 12
        Repeater {
            model: faixaMundo.itens
            Rectangle {
                id: cardFaixa
                required property var modelData
                readonly property real progTimer: {
                    Dados.tique
                    if (!modelData.timer || !faixaMundo.timer) return 0
                    const resta = Math.max(0, faixaMundo.timer.fim - Dados.agora())
                    return Math.max(0.04, Math.min(1, 1 - resta / Math.max(1, faixaMundo.timer.total)))
                }
                width: (faixaMundo.width - (faixaMundo.columns - 1) * faixaMundo.spacing) / faixaMundo.columns
                height: modelData.timer ? Kit.m.linhaIcone + 8 : Kit.m.linhaIcone
                // receita 15/12: sem contorno; o timer que corre ganha o fundo tingido da cor do programa
                radius: Kit.raioCartao; color: modelData.timer ? Kit.alfa(Tema.pri, 0.14) : Kit.cartao
                Row {
                    x: 18; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: cardFaixa.modelData.timer ? -3 : 0
                    spacing: 8; width: parent.width - hora.width - 48
                    Rectangle { visible: !!cardFaixa.modelData.timer; anchors.verticalCenter: parent.verticalCenter
                                width: 8; height: 8; radius: 4; color: Tema.pri }
                    Text { anchors.verticalCenter: parent.verticalCenter
                           width: parent.width - (cardFaixa.modelData.timer ? 16 : 0); elide: Text.ElideRight
                           text: cardFaixa.modelData.nome; color: Tema.texto; font.pixelSize: 15
                           font.weight: cardFaixa.modelData.timer ? Font.DemiBold : Font.Normal }
                }
                Text { id: hora; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter; verticalCenterOffset: cardFaixa.modelData.timer ? -3 : 0 }
                       text: { Dados.tique; return cardFaixa.modelData.timer ? Dados.fmtDur(faixaMundo.timer ? faixaMundo.timer.fim - Dados.agora() : 0) : Dados.horaEm(cardFaixa.modelData.tz) }
                       color: cardFaixa.modelData.timer ? Tema.pri : Tema.texto; font.pixelSize: 26; font.features: { "tnum": 1 } }
                Rectangle {
                    visible: !!cardFaixa.modelData.timer
                    x: 18; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                    width: parent.width - 36; height: 4; radius: 2; color: Kit.trilho
                    Rectangle { height: 4; radius: 2; color: Tema.pri; width: parent.width * cardFaixa.progTimer }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pag.Window.window.ir(cardFaixa.modelData.timer ? "timer" : "mundo") }
            }
        }
    }
    // Avançado — desenho próprio (15/12, "crie diferentes designs"): no lugar dos quatro cartões com bolinhas
    // coloridas, abas em pílula (Alarmes, Timers e ações, Mundo, Timer rápido) e UMA lista limpa embaixo. O relógio
    // grande continua sendo o destaque da página.
    property string aba: "alarmes"
    Column {
        id: grade
        visible: pag.Window.window ? pag.Window.window.avancado : false
        height: visible ? implicitHeight : 0
        width: parent.width
        spacing: 14
        Flow {
            width: parent.width
            spacing: 8
            Repeater {
                model: [["alarmes", "lavyn-alarme-symbolic", qsTr("Alarmes")],
                        ["rodando", "lavyn-ampulheta-symbolic", qsTr("Timers e ações")],
                        ["mundo", "lavyn-mundo-symbolic", qsTr("Mundo")],
                        ["rapido", "lavyn-foco-symbolic", qsTr("Timer rápido")]]
                Botao {
                    required property var modelData
                    tipo: "tonal"; tamanho: "p"
                    icone: modelData[1]; texto: modelData[2]
                    selecionado: pag.aba === modelData[0]
                    onClicado: pag.aba = modelData[0]
                }
            }
        }
        // alarmes: a hora grande, o nome e os dias, com o interruptor
        ListaGrupo {
            id: alarmes
            visible: pag.aba === "alarmes"
            Repeater {
                model: pag.d.alarmes.slice(0, 4)
                ItemLista {
                    required property var modelData
                    tituloGrande: true; clicavel: false
                    titulo: modelData.hora
                    detalhe: (modelData.nome || qsTr("Alarme")) + " · " + Dados.diasTexto(modelData.dias || [])
                    Interruptor { controlado: true; ligado: !!modelData.ativo; onMudou: (v) => Dados.ligar("alarmes", modelData.id, v) }
                }
            }
            ItemLista {
                visible: !pag.d.alarmes.length; clicavel: false
                icone: "lavyn-alarme-symbolic"; titulo: qsTr("Nenhum alarme ainda"); detalhe: qsTr("Toque em + ou peça à Iryn.")
            }
            ItemLista {
                icone: "go-next-symbolic"; titulo: qsTr("Ver todos os alarmes")
                onClicado: pag.Window.window.ir("alarmes")
            }
        }
        // timers e ações: o resumo do que está rodando
        ListaGrupo {
            id: rodando
            visible: pag.aba === "rodando"
            Repeater {
                model: { Dados.tique; pag.d; return Dados.resumo() }
                ItemLista { required property string modelData; clicavel: false; icone: "lavyn-ampulheta-symbolic"; titulo: modelData }
            }
            ItemLista {
                icone: "go-next-symbolic"; titulo: qsTr("Abrir os timers")
                onClicado: pag.Window.window.ir("timer")
            }
        }
        // mundo: a hora de cada cidade e a diferença
        ListaGrupo {
            id: mundo
            visible: pag.aba === "mundo"
            Repeater {
                model: pag.d.cidades.slice(0, 4)
                ItemLista {
                    required property var modelData
                    tituloGrande: true; clicavel: false
                    titulo: { Dados.tique; return Dados.horaEm(modelData.tz) }
                    detalhe: { Dados.tique; return modelData.nome + " · " + Dados.diferenca(modelData.tz) }
                }
            }
            ItemLista {
                visible: !pag.d.cidades.length; clicavel: false
                icone: "lavyn-mundo-symbolic"; titulo: qsTr("Nenhuma cidade ainda"); detalhe: qsTr("Toque em “Ver todas” para adicionar.")
            }
            ItemLista {
                icone: "go-next-symbolic"; titulo: qsTr("Ver todas")
                onClicado: pag.Window.window.ir("mundo")
            }
        }
        // timer rápido: os tempos prontos e os atalhos do cronômetro e do foco, em pílulas
        Column {
            id: rapido
            visible: pag.aba === "rapido"
            width: parent.width
            spacing: 10
            Flow {
                id: chips
                width: parent.width; spacing: 8
                Repeater {
                    model: [["1 min", 60], ["5 min", 300], ["10 min", 600], ["25 min", 1500]]
                    Botao { required property var modelData; texto: modelData[0]; icone: "lavyn-ampulheta-symbolic"
                            onClicado: { Dados.novoTimer("", modelData[1]); pag.Window.window.ir("timer") } }
                }
            }
            Flow {
                width: parent.width; spacing: 8
                Botao { tipo: "plano"; texto: qsTr("Cronômetro"); icone: "lavyn-cronometro-symbolic"; onClicado: pag.Window.window.ir("cronometro") }
                Botao { tipo: "plano"; texto: qsTr("Foco"); icone: "lavyn-foco-symbolic"; onClicado: pag.Window.window.ir("foco") }
            }
        }
    }
    Item {                                              // a Iryn fica no pé, como a caixa de escrever de um chat
        width: 1
        height: Math.max(0, pag.height - pag.folgaTopo - 24 - topo.height - (faixaMundo.visible ? faixaMundo.height + pag.coluna.spacing : 0)
                                 - grade.height - iryn.height - 3 * pag.coluna.spacing)
    }
    Iryn { id: iryn }
    // um algarismo que rola para cima quando muda (o ":" pisca devagar com o tique)
    component Digito: Item {
        id: dg
        property string texto
        property real tam: 150
        property bool pisca: false
        width: pisca ? tam * 0.3 : tam * 0.58; height: tam * 1.1
        clip: true
        property string antes: texto
        property real p: 1
        onTextoChanged: { if (Tema.animar && !pisca) { rola.restart() } else { antes = texto; p = 1 } }
        SequentialAnimation { id: rola
            PropertyAction { target: dg; property: "p"; value: 0 }
            NumberAnimation { target: dg; property: "p"; to: 1; duration: 420; easing.type: Easing.OutCubic }
            PropertyAction { target: dg; property: "antes"; value: dg.texto } }
        Text { y: -dg.height * dg.p; width: dg.width; horizontalAlignment: Text.AlignHCenter; visible: dg.p < 1
               text: dg.antes; color: Tema.texto; font.pixelSize: dg.tam; font.weight: Font.Light; font.features: { "tnum": 1 } }
        Text { y: dg.height * (1 - dg.p); width: dg.width; horizontalAlignment: Text.AlignHCenter
               text: dg.texto; color: Tema.texto; font.pixelSize: dg.tam; font.weight: Font.Light; font.features: { "tnum": 1 }
               opacity: dg.pisca ? (pag.seg % 2 ? 0.35 : 1) : 1
               Behavior on opacity { enabled: Tema.animar; NumberAnimation { duration: 300 } } }
    }
}
