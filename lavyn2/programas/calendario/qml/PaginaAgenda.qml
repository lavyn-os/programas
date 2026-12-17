// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A Agenda do dia (desenho próprio de 15/12, sobre a opção C de 08/12): o dia grande aberto, a faixa da semana com o
// tempo e os pontinhos de compromisso (hoje em destaque), e os compromissos de hoje
// entrando um a um na linha do tempo do molde (o que está começando ganha a barra de quanto falta), a Iryn no pé.
// Embaixo, os próximos 60 dias (compromissos, aniversários e feriados), como a Agenda de antes.
Rolagem {
    id: pg
    property var cal
    property bool pronto: false
    property var evs: []
    coluna.spacing: 20
    function abriu() {
        pronto = false
        const h = cal.hoje
        Motor.pedir("eventos", { ini: h, fim: cal.somar(h, 60) }, (r) => { pg.evs = r.eventos || []; pg.pronto = true })
        folhinha.virar()
    }
    Component.onCompleted: abriu()
    Connections { target: pg.cal; function onIrynMarcou() { pg.abriu() } }
    // os de hoje, na ordem da hora; "agora" em minutos (anda a cada minuto)
    property int agoraMin: { const d = new Date(); return d.getHours() * 60 + d.getMinutes() }
    Timer { interval: 60000; repeat: true; running: pg.visible; onTriggered: { const d = new Date(); pg.agoraMin = d.getHours() * 60 + d.getMinutes() } }
    readonly property var deHoje: evs.filter(e => e.inicio.substr(0, 10) === cal.hoje)
                                     .sort((a, b) => a.inicio < b.inicio ? -1 : a.inicio > b.inicio ? 1 : 0)
    function minutos(dt) { return +dt.substr(11, 2) * 60 + +dt.substr(14, 2) }
    function fimDe(e) { return e.fim && e.fim.substr(0, 10) === e.inicio.substr(0, 10) ? minutos(e.fim) : minutos(e.inicio) + 60 }
    // o próximo (ou o que está acontecendo): o primeiro com hora que ainda não acabou
    readonly property int proximo: deHoje.findIndex(e => !e.dia_todo && fimDe(e) > agoraMin)
    function corDa(e) { const c = cal.contas.find(x => x.nome === e.agenda); return c && c.cor ? c.cor : Tema.pri }
    function falta(e) {
        const m = minutos(e.inicio) - agoraMin
        if (m <= 0) return qsTr("acontecendo agora")
        return m < 60 ? qsTr("em %1 min").arg(m) : qsTr("em %1 h %2 min").arg(Math.floor(m / 60)).arg(m % 60)
    }
    readonly property var tempoHoje: cal.tempoDoDia(cal.hoje)
    function quantos(n) { return n === 1 ? qsTr("1 compromisso") : qsTr("%1 compromissos").arg(n) }

    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pg; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    CabecalhoPagina { id: tit; programa: qsTr("Calendário"); titulo: qsTr("Agenda"); sub: qsTr("O seu dia e os próximos 60 dias.")
                      resumo: pg.pronto ? [pg.quantos(pg.deHoje.length) + " " + qsTr("hoje")] : [] }
    // ───────── desenho próprio (15/12): o DIA GRANDE aberto (sem bloco de cor) e a faixa da semana ─────────
    Item {
        id: heroiDia
        width: parent.width
        height: Math.max(folhinha.height, textoDia.implicitHeight)
        // o número do dia, enorme e leve; ao abrir a página ele cai no lugar com a mola do Kit (o destaque da tela)
        Item {
            id: folhinha
            width: numDia.implicitWidth; height: numDia.implicitHeight
            property real queda: 0
            function virar() { if (Kit.molas) { queda = -36; opacity = 0; Qt.callLater(() => { queda = 0; opacity = 1 }) } }
            Behavior on queda { enabled: Kit.molas; SpringAnimation { spring: Kit.molaEspPadrao; damping: Kit.amortEspPadrao; epsilon: 0.2 } }
            Behavior on opacity { NumberAnimation { duration: Curvas.tMedio } }
            transform: Translate { y: folhinha.queda }
            Text {
                id: numDia
                text: +pg.cal.hoje.substr(8, 2)
                color: Tema.pri
                font.pixelSize: pg.coluna.width < 560 ? 96 : 140; font.weight: Font.Light
                font.features: { "tnum": 1 }
            }
        }
        Column {
            id: textoDia
            anchors { left: folhinha.right; leftMargin: 24; right: parent.right; verticalCenter: folhinha.verticalCenter }
            spacing: 4
            Text { width: parent.width; text: pg.cal.diaLongo(pg.cal.hoje); color: Tema.texto; elide: Text.ElideRight
                   font.pixelSize: pg.coluna.width < 560 ? 24 : 32; font.weight: Font.Bold; font.letterSpacing: -0.5 }
            Text { width: parent.width; text: qsTr("%1 de %2").arg(pg.cal.meses[+pg.cal.hoje.substr(5, 2) - 1]).arg(pg.cal.hoje.substr(0, 4))
                   color: Tema.sub; font.pixelSize: 17; elide: Text.ElideRight }
            Row {
                spacing: 8; topPadding: 6
                visible: !!pg.tempoHoje && pg.tempoHoje.max !== null
                Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: pg.tempoHoje ? pg.tempoHoje.icone : ""; tam: 20; cor: Tema.texto }
                Text { anchors.verticalCenter: parent.verticalCenter; color: Tema.texto; font.pixelSize: 15
                       text: pg.tempoHoje && pg.tempoHoje.max !== null ? Math.round(pg.tempoHoje.max) + "° · " + (pg.tempoHoje.ceu || "").toLowerCase() : "" }
            }
        }
    }
    // a semana de domingo a sábado; hoje em destaque (pílula cheia), um pontinho nos dias com compromisso
    Row {
        id: faixaSemana
        width: parent.width
        spacing: 6
        readonly property string ini: pg.cal.somar(pg.cal.hoje, -((pg.cal.semana(pg.cal.hoje) + 1) % 7))
        readonly property real lado: (width - 6 * spacing) / 7
        Repeater {
            model: 7
            delegate: Rectangle {
                id: diaS
                required property int index
                readonly property string d: pg.cal.somar(faixaSemana.ini, index)
                readonly property bool eHoje: d === pg.cal.hoje
                readonly property bool passou: d < pg.cal.hoje
                readonly property var t: pg.cal.tempoDoDia(d)
                readonly property int n: (pg.cal.eventos[d] || pg.evs.filter(e => e.inicio.substr(0, 10) === d)).length + pg.cal.feriadosDoDia(d).length
                width: faixaSemana.lado; height: 104
                radius: Kit.raioGrande
                color: eHoje ? Tema.pri : aDia.containsMouse ? Kit.alfa(Tema.texto, 0.06) : "transparent"
                border.width: eHoje ? 0 : 1
                border.color: Kit.alfa(Tema.texto, 0.08)
                Behavior on color { ColorAnimation { duration: 140 } }
                Column {
                    anchors.centerIn: parent
                    spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: pg.cal.siglas[diaS.index]
                           color: diaS.eHoje ? Tema.onPri : Tema.sub; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 1 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: +diaS.d.substr(8, 2)
                           color: diaS.eHoje ? Tema.onPri : diaS.passou ? Tema.sub : Tema.texto; font.pixelSize: 24
                           font.weight: diaS.eHoje ? Font.DemiBold : Font.Normal; font.features: { "tnum": 1 } }
                    Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 40; height: 18
                        // o tempo do dia (quando há previsão) ou só o pontinho de compromisso
                        Text { anchors.centerIn: parent; visible: !!diaS.t && diaS.t.max !== null && faixaSemana.lado >= 56
                               text: diaS.t && diaS.t.max !== null ? Math.round(diaS.t.max) + "°" : ""
                               color: diaS.eHoje ? Kit.alfa(Tema.onPri, 0.8) : Tema.sub; font.pixelSize: 12 }
                    }
                }
                Rectangle {
                    visible: diaS.n > 0
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
                    width: 6; height: 6; radius: 3
                    color: diaS.eHoje ? Tema.onPri : Tema.pri
                }
                MouseArea { id: aDia; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: pg.cal.irPara(diaS.d) }
                Accessible.role: Accessible.Button
                Accessible.name: pg.cal.diaLongo(diaS.d) + " " + (+diaS.d.substr(8, 2)) + (diaS.n ? ", " + (diaS.n === 1 ? qsTr("1 evento") : qsTr("%1 eventos").arg(diaS.n)) : "")
            }
        }
    }
    // ───────── hoje: os compromissos do dia em lista (a linha do tempo) ─────────
    Column {
        id: duas
        width: parent.width; spacing: 14
        Text { text: qsTr("Hoje"); color: Tema.pri; font.pixelSize: 15; font.weight: Font.DemiBold }
        ProgressoOnda { visible: !pg.pronto; width: Math.min(parent.width, 320); indefinido: true; andando: visible; reta: true }
        LinhaTempo {
            visible: pg.pronto && pg.deHoje.length > 0
            Repeater {
                model: pg.pronto ? pg.deHoje : []
                ItemTempo {
                    id: it
                    required property var modelData
                    required property int index
                    readonly property bool comeca: index === pg.proximo
                    ordem: index
                    tamTitulo: 28
                    titulo: modelData.dia_todo ? qsTr("Dia todo") : pg.cal.hora(modelData.inicio)
                    texto: modelData.titulo + (modelData.local ? " · " + modelData.local : "") + (it.comeca ? " · " + pg.falta(modelData) : "")
                    estado: modelData.agenda || ""
                    ligado: !!modelData.dia_todo || pg.fimDe(modelData) > pg.agoraMin
                    proximo: it.comeca
                    onClicado: pg.cal.editar(modelData, it)
                    // o que está começando: a barra de quanto falta (a última hora antes do começo)
                    Rectangle {
                        visible: it.comeca
                        width: 120; height: 6; radius: 3; color: Kit.trilho
                        Rectangle { height: 6; radius: 3; color: pg.corDa(it.modelData)
                                    width: parent.width * Math.max(0.05, Math.min(1, 1 - (pg.minutos(it.modelData.inicio) - pg.agoraMin) / 60))
                                    Behavior on width { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando) && Tema.animar); SpringAnimation { spring: Kit.molaQt("lenta", false, false)[0]; damping: Kit.molaQt("lenta", false, false)[1]; epsilon: 0.25 } } }
                    }
                }
            }
        }
        Vazio {
            visible: pg.pronto && !pg.deHoje.length
            width: parent.width
            objeto: "arte/calendario-folha.png"; quadros: 31; quadroL: 400; quadroA: 300; cor: "azul"
            titulo: qsTr("Nada marcado para hoje")
            texto: qsTr("Toque em “Novo compromisso” ou peça à Iryn.")
            sugestoes: [qsTr("reunião amanhã às 9h"), qsTr("consulta sexta às 15h")]
            onSugestao: (i) => pg.cal.pedirIryn(sugestoes[i])
        }
        // a Iryn criando compromissos pelo que se escreve
        Rectangle {
            width: parent.width; height: 56; radius: 28; color: Kit.irynFundo
            Image { id: icIryn; x: 14; anchors.verticalCenter: parent.verticalCenter; smooth: true
                    width: 28; height: 28; sourceSize: Qt.size(56, 56); asynchronous: true; source: Ponte.icone("org.lavyn.Iryn") }
            Campo {
                id: campoIryn
                anchors { left: icIryn.right; leftMargin: 4; right: btIryn.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
                color: "transparent"; corTexto: Kit.irynTexto
                dica: qsTr("“marca dentista sexta às 9h”")
                onConfirmado: pg.cal.pedirIryn(texto)
            }
            Botao { id: btIryn; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    texto: qsTr("Pedir à Iryn"); tipo: "cheio"; corFundo: Kit.irynBotao; corTexto: Kit.irynBotaoTexto
                    onClicado: pg.cal.pedirIryn(campoIryn.texto) }
            Connections { target: pg.cal; function onIrynMarcou() { campoIryn.texto = "" } }
        }
    }
    // ───────── os próximos 60 dias (a Agenda de antes): compromissos, aniversários e feriados ─────────
    readonly property var grupos: {
        if (!pronto) return []
        const por = {}
        for (const e of evs) {
            const d = e.inicio.substr(0, 10)
            if (d === cal.hoje) continue
            ;(por[d] = por[d] || []).push({ titulo: (e.dia_todo ? qsTr("dia todo") : cal.hora(e.inicio)) + " · " + e.titulo, sub: e.agenda,
                                            icone: "x-office-calendar-symbolic", assunto: "", dia: d })
        }
        const fer = (Dados.uf, Dados.feriadosEntre(cal.hoje, cal.somar(cal.hoje, 60)))
        for (const d in fer)
            for (const f of fer[d]) (por[d] = por[d] || []).unshift({ titulo: qsTr("dia todo") + " · " + f.nome, sub: qsTr("Feriado %1").arg(f.tipo),
                                                                      icone: "starred-symbolic", assunto: f.tipo === "facultativo" ? "cinza" : "vermelho", dia: d })
        return Object.keys(por).sort().map(d => ({ titulo: cal.diaLongo(d) + ", " + (+d.substr(8, 2)) + " de " + cal.meses[+d.substr(5, 2) - 1], itens: por[d] }))
    }
    Text { visible: pg.grupos.length > 0; topPadding: 8; text: qsTr("Próximos 60 dias"); color: Tema.pri; font.pixelSize: 15; font.weight: Font.DemiBold }
    Repeater {
        model: pg.grupos
        ListaGrupo {
            id: grupo
            required property var modelData
            width: pg.coluna.width
            titulo: modelData.titulo
            Repeater {
                model: grupo.modelData.itens
                ItemLista {
                    required property var modelData
                    icone: modelData.icone; assunto: modelData.assunto
                    titulo: modelData.titulo; detalhe: modelData.sub || ""
                    onClicado: pg.cal.irPara(modelData.dia)
                    Simbolo { nome: "go-next-symbolic"; tam: 16; cor: Tema.sub }
                }
            }
        }
    }
}
