// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O painel do dia escolhido: as contas ligadas, o cartão do dia (número grande, clima e temperatura juntos, alertas),
// a agenda do dia, as anotações do dia (guardam sozinhas) e a Iryn criando compromissos pelo que se escreve.
Column {
    id: lado
    property var cal
    spacing: 12
    readonly property string d: cal.sel
    readonly property bool ehHoje: d === cal.hoje
    // a parte do painel que aparece na rolagem (quem rola informa). Sem placa de vídeo a Forma não respeita o recorte
    // da rolagem e aparecia por cima do título: ali ela some quando sai da parte vista
    property real vistoDe: 0
    property real vistoAte: 1e9
    readonly property bool semPlaca: GraphicsInfo.api === GraphicsInfo.Software
    // round() do Python (metade vai para o par), para mostrar a mesma temperatura do 1.0
    function arred(x) { const f = Math.floor(x), r = x - f; return r > 0.5 ? f + 1 : r < 0.5 ? f : (f % 2 === 0 ? f : f + 1) }

    // ───────── contas no topo, alinhadas à esquerda ─────────
    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: lado.cal.contas
            Rectangle {
                required property var modelData
                height: Kit.altura; radius: height / 2
                width: Math.min(220, medeConta.advanceWidth + 46)
                TextMetrics { id: medeConta; font.pixelSize: 13; text: modelData.nome }
                color: Tema.tonal
                Rectangle { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: modelData.cor }
                Text { id: nomeConta; x: 30; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter
                       text: modelData.nome; elide: Text.ElideRight; color: Tema.texto; font.pixelSize: 13 }
            }
        }
        Botao { texto: qsTr("Conta"); icone: "list-add-symbolic"; tipo: "tonal"; dica: qsTr("Adicionar conta Google ou Microsoft")
                onClicado: lado.cal.adicionarConta() }
    }

    // ───────── o cartão do dia ─────────
    Item {
        id: hoje
        width: parent.width
        height: colHoje.implicitHeight + 32
        readonly property var tdia: lado.cal.tempoDoDia(lado.d)
        Item {
            id: fundoHoje
            anchors.fill: parent
            Rectangle {
                anchors.fill: parent; radius: Kit.raioCartao; color: Kit.cartao
            }
        }
        Column {
            id: colHoje
            x: 18; y: 16; width: parent.width - 36
            spacing: 4
            // o número grande numa forma do Material 3 Expressive (como o "2 dias" do Googlebook): cada dia da semana
            // tem a sua, e ao trocar de dia uma se transforma na outra com mola
            Row {
                spacing: 16
                Item {
                    width: 92; height: 92
                    Forma {
                        anchors.fill: parent
                        visible: !lado.semPlaca || (hoje.y + 16 >= lado.vistoDe && hoje.y + 16 + 92 <= lado.vistoAte)
                        tipo: lado.ehHoje ? "circulo" : "quadrado"
                        cor: lado.ehHoje ? Tema.pri : Tema.terCont
                    }
                    Text { anchors.centerIn: parent; text: +lado.d.substr(8, 2); color: lado.ehHoje ? Tema.onPri : Tema.onTerCont
                           font.pixelSize: 40; font.weight: Font.Medium; font.features: { "tnum": 1 } }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: lado.ehHoje ? qsTr("Hoje") : lado.cal.diaLongo(lado.d); color: Tema.texto; font.pixelSize: 20; font.weight: Font.DemiBold }
                    Text { text: (lado.ehHoje ? lado.cal.diaLongo(lado.d) + " · " : "") + (+lado.d.substr(8, 2)) + " de " + lado.cal.meses[+lado.d.substr(5, 2) - 1]
                           color: Tema.sub; font.pixelSize: 14 }
                }
            }
            Item { width: 1; height: 6; visible: clima.visible }
            Item {
                id: clima
                visible: !!hoje.tdia && hoje.tdia.max !== null
                width: parent.width
                height: Math.max(60, txClima.implicitHeight + 20)
                Rectangle {
                    anchors.fill: parent; radius: Kit.raioCartao - 4
                    color: Tema.tonal
                }
                Simbolo { id: icClima; x: 12; anchors.verticalCenter: parent.verticalCenter; nome: hoje.tdia ? hoje.tdia.icone : ""; tam: 36; cor: Tema.texto }
                Column {
                    id: txClima
                    anchors { left: icClima.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Text {
                        readonly property bool agora: lado.ehHoje && lado.cal.prev && lado.cal.prev.agoraTemp !== null && lado.cal.prev.agoraTemp !== undefined
                        text: hoje.tdia ? (agora ? lado.arred(lado.cal.prev.agoraTemp) : hoje.tdia.max) + "°" : ""
                        color: Tema.texto; font.pixelSize: 28; font.weight: Font.DemiBold
                    }
                    Texto { width: parent.width
                            text: hoje.tdia ? qsTr("%1 · máx %2° mín %3°%4").arg(hoje.tdia.ceu).arg(hoje.tdia.max).arg(hoje.tdia.min).arg((hoje.tdia.chuva_mm > 1 ? qsTr(" · vai chover") : "")): "" }
                    Texto { width: parent.width; papel: "legenda"; wrapMode: Text.NoWrap
                            text: lado.cal.prev ? lado.cal.prev.cidade.split(",")[0] + " · " + lado.cal.fonte : "" }
                }
            }
            // os alertas da cidade, só no dia de hoje
            Repeater {
                model: lado.ehHoje && lado.cal.cidade ? lado.cal.alertas.slice(0, 2) : []
                Item {
                    required property var modelData
                    width: colHoje.width; height: ca.implicitHeight + 8
                    CartaoAlerta { id: ca; y: 8; width: parent.width; cal: lado.cal; alerta: modelData; detalhado: false }
                }
            }
            Texto {
                visible: lado.ehHoje && !!lado.cal.cidade && lado.cal.alertas.length > 2
                papel: "legenda"; color: Tema.sub; topPadding: 4
                text: qsTr("+%1 alertas na página Tempo").arg((lado.cal.alertas.length - 2))
            }
            Item { width: 1; height: 6; visible: !lado.cal.cidade }
            Botao { visible: !lado.cal.cidade; texto: qsTr("Escolher a cidade do tempo"); tipo: "tonal"; onClicado: lado.cal.ir("tempo") }
        }
    }

    // ───────── a agenda do dia: lista agrupada (feriado em vermelho, compromisso em azul, a cor da agenda à direita) ─────────
    Column {
        id: agendaDia
        width: parent.width
        spacing: 8
        readonly property var itens: lado.cal.feriadosDoDia(lado.d).map(f => ({ ev: null, titulo: f.nome, sub: qsTr("Feriado %1").arg(f.tipo), cor: Kit.erro,
                                                                                tipo: f.tipo }))
            .concat((lado.cal.eventos[lado.d] || []).map(e => ({ ev: e, titulo: e.titulo, cor: e.cor, tipo: "",
                sub: [e.local, e.repetir ? qsTr("repete") : "", e.aviso !== null && e.aviso !== undefined ? qsTr("com aviso") : "", e.agenda]
                         .filter(x => x).join(" · ") })))
        Text { text: lado.ehHoje ? qsTr("Agenda de hoje") : qsTr("Agenda de %1").arg(lado.cal.ddmm(lado.d)); color: Tema.texto; font.pixelSize: 20 }   // títulos de seção como os da Vitryn
        // dia vazio (M3E, 10/12): estado vazio leve, monta uma vez e para
        Vazio {
            visible: !agendaDia.itens.length && lado.cal.agendaPronta
            width: parent.width
            compacto: true
            simbolo: "x-office-calendar-symbolic"; cor: "azul"
            titulo: qsTr("Dia livre")
            texto: qsTr("Nada marcado. Toque em + ou peça à Iryn.")
        }
        Rectangle {
            visible: !agendaDia.itens.length && !lado.cal.agendaPronta
            width: parent.width; height: vazioDia.implicitHeight + 28; radius: Kit.raioGrande
            color: Kit.cartao
            Texto { id: vazioDia; x: 20; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; papel: "legenda"
                    text: lado.cal.agendaPronta ? qsTr("Nada marcado. Toque em + ou peça à Iryn.") : qsTr("Lendo a agenda…") }
        }
        ListaGrupo {
            visible: agendaDia.itens.length > 0
            Repeater {
                model: agendaDia.itens
                ItemLista {
                    id: ln
                    required property var modelData
                    clicavel: !!ln.modelData.ev
                    onClicado: if (ln.modelData.ev) lado.cal.editar(ln.modelData.ev, ln)
                    onContexto: (px, py) => { if (ln.modelData.ev) lado.cal.abrirMenuEvento(ln, px, py, ln.modelData.ev) }
                    icone: ln.modelData.ev ? "x-office-calendar-symbolic" : "starred-symbolic"
                    assunto: ln.modelData.ev ? "" : ln.modelData.tipo === "facultativo" ? "cinza" : "vermelho"
                    titulo: ln.modelData.titulo
                    detalhe: (!ln.modelData.ev || ln.modelData.ev.dia_todo ? qsTr("dia todo") : lado.cal.hora(ln.modelData.ev.inicio)
                                + (ln.modelData.ev.fim && ln.modelData.ev.fim.substr(0, 10) === ln.modelData.ev.inicio.substr(0, 10)
                                   && ln.modelData.ev.fim !== ln.modelData.ev.inicio ? "–" + lado.cal.hora(ln.modelData.ev.fim) : ""))
                             + (ln.modelData.sub ? " · " + ln.modelData.sub : "")
                    Row {
                        spacing: 4
                        Rectangle { visible: !!ln.modelData.ev; anchors.verticalCenter: parent.verticalCenter
                                    width: 10; height: 10; radius: 5; color: ln.modelData.cor || Tema.pri }
                        Botao {
                            id: btMaisEv
                            visible: !!ln.modelData.ev
                            tipo: "icone"; tamanho: "p"; icone: "view-more-symbolic"; dica: qsTr("Mais ações")
                            onClicado: lado.cal.abrirMenuEvento(btMaisEv, 0, btMaisEv.height + 4, ln.modelData.ev)
                        }
                    }
                }
            }
        }
    }

    // ───────── as anotações do dia (guardam sozinhas, como no 1.0) ─────────
    Cartao {
        width: parent.width
        espaco: 8
        Text { text: qsTr("Anotações do dia"); color: Tema.texto; font.pixelSize: 20 }
        Rectangle {
            width: parent.width
            height: Math.max(70, nota.contentHeight + 20)
            radius: Kit.raioCartao - 2
            color: Tema.tonal
            TextEdit {
        cursorDelegate: Cursor {}
       
                id: nota
                x: 10; y: 10; width: parent.width - 20
                wrapMode: TextEdit.Wrap
                color: Tema.texto; font.pixelSize: 13
                selectionColor: Kit.alfa(Tema.pri, 0.35); selectedTextColor: Tema.texto
                property string dia: ""
                property bool lendo: false
                onTextChanged: if (!lendo) guardar.restart()
                Accessible.name: "Anotações do dia"
            }
            Text {
                x: 10; y: 10; width: parent.width - 20
                visible: !nota.text && !nota.activeFocus
                text: qsTr("Escreva aqui o que quiser lembrar deste dia.")
                color: Tema.sub; font.pixelSize: 13; wrapMode: Text.Wrap
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: (m) => { nota.forceActiveFocus(); m.accepted = false } }
        }
        Timer { id: guardar; interval: 600; onTriggered: Dados.gravarNota(nota.dia, nota.text) }
    }
    // troca de dia: o que estava sendo escrito é guardado no dia certo antes de abrir o outro
    function lerNota() {
        if (guardar.running) { guardar.stop(); Dados.gravarNota(nota.dia, nota.text) }
        nota.lendo = true
        nota.dia = d
        nota.text = Dados.notas[d] || ""
        nota.lendo = false
    }
    onDChanged: lerNota()
    Component.onCompleted: lerNota()
    Component.onDestruction: if (guardar.running) Dados.gravarNota(nota.dia, nota.text)

    // ───────── a Iryn ajudando ─────────
    Rectangle {
        width: parent.width
        height: 48
        radius: height / 2
        color: Kit.irynFundo
        Image { smooth: true;
            id: icIryn
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28; sourceSize: Qt.size(56, 56); asynchronous: true
            source: Ponte.icone("org.lavyn.Iryn")
        }
        Campo {
            id: campoIryn
            anchors { left: icIryn.right; leftMargin: 4; right: btIryn.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
            color: "transparent"
            corTexto: Kit.irynTexto
            dica: qsTr("“marca dentista sexta às 15h”")
            onConfirmado: lado.cal.pedirIryn(texto)
        }
        Botao {
            id: btIryn
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
            texto: qsTr("Pedir à Iryn"); tipo: "cheio"
            corFundo: Kit.irynBotao; corTexto: Kit.irynBotaoTexto
            onClicado: lado.cal.pedirIryn(campoIryn.texto)
        }
        Connections { target: lado.cal; function onIrynMarcou() { campoIryn.texto = "" } }
    }
}
