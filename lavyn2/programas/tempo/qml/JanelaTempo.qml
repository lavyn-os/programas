// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// O Tempo do Lavyn (o nosso, no lugar do gnome-weather): agora, as próximas 12 horas e os próximos dias, da mesma
// previsão do Calendário, do relógio da barra e da Iryn (MET Norway, CC BY 4.0). A cidade escolhida aqui vale para todos.
Janela {
    id: jan
    nome: "Tempo"
    larguraNormal: 1240; alturaNormal: 800
    readonly property int vao: Kit.estilo === "a" ? 8 : Kit.estilo === "c" ? 16 : 12   // o vão entre os cartões muda com o estilo da interface
    property var p: null                 // a previsão
    property bool carregando: false
    property var achados: []
    property var salvas: []              // as cidades já escolhidas (até 8), para trocar com um clique
    property bool fora: false
    property string avisoBusca: ""          // depois de procurar fora do Brasil: a fonte, "nenhuma" ou "sem internet"
    readonly property var semana: ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"]
    function atualizar() {
        carregando = true
        Motor.pedir("previsao", {}, (r) => { carregando = false; if (r.semCidade) { p = null; cidades.abrir() } else if (r.erro) avisar(r.erro, 5); else { p = r; atualizarChuva() } })
    }
    // "vai chover em X min" (Open-Meteo, 15 em 15 min) e o radar animado (RainViewer sobre o mapa do OpenStreetMap)
    property string avisoChuva: ""
    property var radar: null
    property int quadro: 0
    function atualizarChuva() {
        Motor.pedir("chuva", {}, (r) => { avisoChuva = r.aviso || "" })
        Motor.pedir("radar", {}, (r) => { if (!r.erro && (r.quadros || []).length) { radar = r; quadro = 0 } })
    }
    Timer { interval: 15 * 60 * 1000; running: jan.visible && !!jan.p; repeat: true; onTriggered: jan.atualizarChuva() }
    function nomeDoDia(iso, i) {
        if (i === 0) return qsTr("Hoje")
        if (i === 1) return qsTr("Amanhã")
        const d = new Date(iso + "T12:00:00")
        const n = semana[d.getDay()]
        return n.charAt(0).toUpperCase() + n.slice(1)
    }
    function quando(dt) { return dt ? dt.substr(8, 2) + "/" + dt.substr(5, 2) + " " + dt.substr(11, 5) : "" }
    function graus(t) { return t === null || t === undefined ? "–" : Math.round(t) + "°" }
    Component.onCompleted: atualizar()
    Timer { interval: 30 * 60 * 1000; running: jan.visible; repeat: true; onTriggered: jan.atualizar() }
    noTituloDireita: [
        // a cidade na barra de título (opção C): tocar troca
        // (o nome só enquanto cabe ao lado do "Normal | Avançado"; mais estreita, fica o símbolo e o nome vai para a paisagem)
        Botao { anchors.verticalCenter: parent ? parent.verticalCenter : undefined; visible: !!jan.p; tipo: "tonal"; tamanho: "pp"
                texto: jan.cidadeNoTitulo ? jan.cidadeCurta : ""; icone: "find-location-symbolic"
                dica: qsTr("Trocar a cidade"); onClicado: cidades.abrir() },
        Botao { anchors.verticalCenter: parent ? parent.verticalCenter : undefined; implicitWidth: 32; implicitHeight: 32; tipo: "icone"
                icone: "view-refresh-symbolic"; tamIcone: 16; dica: qsTr("Atualizar"); onClicado: jan.atualizar() }
    ]
    readonly property string cidadeCurta: { const c = p ? p.cidade.split(",")[0] : ""; return c.length > 18 ? c.substr(0, 17) + "…" : c }
    readonly property bool cidadeNoTitulo: width >= 900
    // a hora de agora em minutos e a do nascer/pôr ("HH:MM"): o arco do sol da opção C
    function minutos(t) { if (!t) return -1; const k = String(t).split(":"); return +k[0] * 60 + +k[1] }
    property int agoraMin: { const d = new Date(); return d.getHours() * 60 + d.getMinutes() }
    Timer { interval: 60000; running: jan.visible; repeat: true; onTriggered: { const d = new Date(); jan.agoraMin = d.getHours() * 60 + d.getMinutes() } }
    readonly property real fracSol: { if (!p) return -1; const n = minutos(p.nascer), q = minutos(p.por)
        return n < 0 || q <= n ? -1 : (agoraMin - n) / (q - n) }
    // sem o nascer e o pôr (dia polar, previsão antiga): vale o relógio, dia das 6h às 18h
    readonly property bool semSol: !p || minutos(p.nascer) < 0 || minutos(p.por) <= minutos(p.nascer)
    readonly property bool dia: semSol ? agoraMin >= 360 && agoraMin <= 1080 : fracSol >= 0 && fracSol <= 1
    function faltaSol() {
        if (!p || semSol) return ""
        if (!dia) return qsTr("O sol nasce às %1").arg(p.nascer)
        const m = minutos(p.por) - agoraMin
        return qsTr("Faltam %1 h %2 min de sol").arg(Math.floor(m / 60)).arg(m % 60)
    }
    Rectangle {
        id: folhaTempo
        anchors { fill: parent; margins: 8; topMargin: 4 }
        radius: 24
        color: Kit.fundo
        border.width: 1
        border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.07)
        clip: true
        Rolagem {
            id: pagina
            anchors.fill: parent
            visible: !!jan.p
            coluna.spacing: jan.vao + 4
        // ───────── opção C (escolha do criador, 08/12): a paisagem com o arco do sol entre o nascer e o pôr (o sol
        // anda do nascer até a hora de agora ao abrir, uma vez), e ao lado as barras de umidade, vento, sensação e chuva
        Flow {
            id: topoC
            width: parent.width; spacing: jan.vao
            readonly property bool lado: width >= 760
            Paisagem { id: paisagem; width: topoC.lado ? Math.round((topoC.width - jan.vao) * 0.6) : topoC.width; height: topoC.lado ? 470 : 360 }
            Column {
                id: barras
                width: topoC.lado ? topoC.width - paisagem.width - jan.vao : topoC.width; spacing: jan.vao
                readonly property real alto: topoC.lado ? (paisagem.height - 3 * jan.vao) / 4 : 96
                Repeater {
                    model: jan.p ? [[qsTr("Umidade"), jan.p.umidade !== null && jan.p.umidade !== undefined ? Math.round(jan.p.umidade) + " %" : "–", (jan.p.umidade || 0) / 100],
                                    [qsTr("Vento"), jan.p.vento !== null && jan.p.vento !== undefined ? Math.round(jan.p.vento * 3.6) + " km/h" : "–", Math.min(1, (jan.p.vento || 0) * 3.6 / 60)],
                                    [qsTr("Sensação"), jan.graus(jan.p.sensacao), jan.p.sensacao === null || jan.p.sensacao === undefined ? 0 : Math.max(0, Math.min(1, (jan.p.sensacao + 5) / 50))],
                                    [qsTr("Chuva hoje"), jan.p.dias.length ? String(jan.p.dias[0].chuva || 0).replace(".", ",") + " mm" : "–", jan.p.dias.length ? Math.min(1, (jan.p.dias[0].chuva || 0) / 30) : 0]] : []
                    Rectangle {
                        id: barra
                        required property var modelData
                        required property int index
                        width: barras.width; height: barras.alto; radius: 20; color: Kit.cartao
                        property real e: 0
                        Component.onCompleted: entra.start()
                        SequentialAnimation { id: entra
                            PauseAnimation { duration: Tema.animar ? 260 + barra.index * 90 : 0 }
                            NumberAnimation { target: barra; property: "e"; to: 1; duration: Tema.animar ? 700 : 0; easing.type: Easing.OutCubic } }
                        Column {
                            x: jan.vao + 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 2 * (jan.vao + 10); spacing: 4
                            Text { width: parent.width; text: barra.modelData[0]; color: Tema.sub; font.pixelSize: 13; elide: Text.ElideRight }
                            Text { width: parent.width; text: barra.modelData[1]; color: Tema.texto; font.pixelSize: 28; font.features: { "tnum": 1 }
                                   fontSizeMode: Text.HorizontalFit; minimumPixelSize: 16 }
                            Item { width: 1; height: 4 }
                            Rectangle { width: parent.width; height: Kit.estilo === "c" ? 10 : Kit.estilo === "a" ? 4 : 8; radius: height / 2; color: Kit.trilho
                                Rectangle { height: parent.height; radius: height / 2; color: Tema.pri; width: Math.max(8, parent.width * barra.modelData[2] * barra.e) } }
                        }
                    }
                }
            }
        }
        // ───────── os 6 dias em cartões (hoje no tom da cor principal) ─────────
        Grid {
            id: seis
            width: parent.width
            readonly property var lista: jan.p ? jan.p.dias.filter(d => d.min !== null).slice(0, 6) : []
            columns: width >= 720 ? 6 : 3
            spacing: jan.vao
            Repeater {
                model: seis.lista
                Rectangle {
                    id: cd
                    required property var modelData
                    required property int index
                    width: (seis.width - (seis.columns - 1) * seis.spacing) / seis.columns; height: Kit.estilo === "a" ? 152 : Kit.estilo === "c" ? 180 : 168
                    radius: 20
                    color: index === 0 ? Tema.secCont : Kit.cartao      // receita 15/12: sem contorno
                    opacity: 0; transform: Translate { id: sobe; y: 14 }
                    Component.onCompleted: entrada.start()
                    ParallelAnimation { id: entrada
                        SequentialAnimation { PauseAnimation { duration: Tema.animar ? 380 + cd.index * 70 : 0 }
                            ParallelAnimation {
                                NumberAnimation { target: cd; property: "opacity"; to: 1; duration: Tema.animar ? 320 : 0 }
                                NumberAnimation { target: sobe; property: "y"; to: 0; duration: Tema.animar ? 420 : 0; easing.type: Easing.OutCubic } } } }
                    Column {
                        anchors.centerIn: parent; spacing: 8
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: jan.nomeDoDia(cd.modelData.data, cd.index)
                               color: cd.index === 0 ? Tema.onSecCont : Tema.texto; font.pixelSize: 15; font.weight: Font.DemiBold }
                        Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nome: cd.modelData.icone; tam: 32
                                  cor: cd.index === 0 ? Tema.onSecCont : Tema.texto }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: jan.graus(cd.modelData.max)
                               color: cd.index === 0 ? Tema.onSecCont : Tema.texto; font.pixelSize: 22 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: jan.graus(cd.modelData.min); color: Tema.sub; font.pixelSize: 13 }
                    }
                }
            }
        }
        // ───────── chuva chegando e o radar das últimas 2 horas, em sequência ─────────
        ListaGrupo {
            titulo: qsTr("Chuva")
            visible: jan.avisoChuva !== "" || !!jan.radar
            ItemLista {
                visible: jan.avisoChuva !== ""
                clicavel: false
                icone: "weather-showers-symbolic"; assunto: "azul"
                titulo: jan.avisoChuva
                detalhe: qsTr("Previsão de 15 em 15 minutos · Open-Meteo")
            }
            Cartao {
                visible: !!jan.radar
                width: parent ? parent.width : 0
                Item {
                    width: Math.min(parent ? parent.width : 512, 512); height: width
                    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                    Image { anchors.fill: parent; source: jan.radar ? "file://" + jan.radar.mapa : ""; smooth: true; asynchronous: true }
                    Repeater {
                        model: jan.radar ? jan.radar.quadros : []
                        Image {
                            required property var modelData
                            required property int index
                            anchors.fill: parent; source: "file://" + modelData.arquivo; smooth: true; asynchronous: true
                            opacity: index === jan.quadro ? 0.85 : 0
                            Behavior on opacity { NumberAnimation { duration: Tema.animar ? 300 : 0 } }
                        }
                    }
                    Timer {
                        interval: jan.radar && jan.quadro === jan.radar.quadros.length - 1 ? 1600 : 600
                        running: jan.visible && !!jan.radar && Tema.animar; repeat: true
                        onTriggered: jan.quadro = (jan.quadro + 1) % jan.radar.quadros.length
                    }
                }
                Texto {
                    papel: "legenda"
                    text: jan.radar ? qsTr("Radar às %1 · %2").arg(jan.radar.quadros[Math.min(jan.quadro, jan.radar.quadros.length - 1)].hora).arg(jan.radar.fonte) : ""
                }
            }
        }
        // ───────── os avisos do INMET para a cidade (os mesmos do Calendário) ─────────
        ListaGrupo {
            titulo: qsTr("Alertas do INMET")
            visible: !!jan.p && (jan.p.alertas || []).length > 0
            Repeater {
                model: jan.p ? jan.p.alertas || [] : []
                ItemLista {
                    required property var modelData
                    clicavel: false
                    icone: "dialog-warning-symbolic"
                    assunto: modelData.nivel >= 3 ? "vermelho" : modelData.nivel === 2 ? "laranja" : "amarelo"
                    titulo: modelData.fenomeno + " · " + modelData.severidade
                    detalhe: (modelData.fim ? qsTr("até %1").arg(jan.quando(modelData.fim)) : "") + (modelData.riscos ? " · " + modelData.riscos : "")
                }
            }
        }
        // umidade, vento e máxima/mínima; sensação, nascer e pôr do sol: contêineres agrupados lado a lado
        // (cantos grandes só nas pontas)
        // Avançado: máxima/mínima, nascer e pôr do sol e sensação em contêineres agrupados
        Repeater {
            model: jan.p && jan.avancado ? [[[qsTr("Umidade"), jan.p.umidade !== null && jan.p.umidade !== undefined ? Math.round(jan.p.umidade) + " %" : "–"],
                             [qsTr("Vento"), jan.p.vento !== null && jan.p.vento !== undefined ? Math.round(jan.p.vento * 3.6) + " km/h" : "–"],
                             [qsTr("Máx. e mín. hoje"), jan.p.dias.length ? jan.graus(jan.p.dias[0].max) + " / " + jan.graus(jan.p.dias[0].min) : "–"]],
                            [[qsTr("Sensação"), jan.graus(jan.p.sensacao)],
                             [qsTr("Nascer do sol"), jan.p.nascer || "–"],
                             [qsTr("Pôr do sol"), jan.p.por || "–"]]] : []
        Row {
            id: detalhes
            required property var modelData
            width: pagina.coluna.width; spacing: 2
            readonly property var itens: modelData
            Repeater {
                model: detalhes.itens
                Item {
                    required property var modelData
                    required property int index
                    width: (detalhes.width - 2 * detalhes.spacing) / 3; height: 88
                    readonly property real rE: index === 0 ? Kit.raioGrande : Kit.raioPequeno
                    readonly property real rD: index === 2 ? Kit.raioGrande : Kit.raioPequeno
                    Canto { anchors.fill: parent; cor: Kit.cartao; raioSE: parent.rE; raioIE: parent.rE; raioSD: parent.rD; raioID: parent.rD
                            larguraBorda: 1; corBorda: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06) }
                    Column {
                        x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 40; spacing: 2
                        Text { width: parent.width; text: modelData[0]; color: Tema.sub; font.pixelSize: 13; elide: Text.ElideRight }
                        Text { width: parent.width; height: 34; text: modelData[1]; color: Tema.texto; font.pixelSize: 26; font.features: { "tnum": 1 }
                               fontSizeMode: Text.HorizontalFit; minimumPixelSize: 16; verticalAlignment: Text.AlignVCenter }   // encolhe para caber
                    }
                }
            }
        }
        }
        // ───────── as próximas horas ─────────
        ListaGrupo {
            titulo: qsTr("Próximas horas")
            // as horas quebram em linhas iguais (nada rola para o lado): uma linha na janela larga, 3 na compacta
            Rectangle {
                width: parent.width; height: horas.implicitHeight + 32; radius: 20; color: Kit.cartao
                Flow {
                    id: horas
                    x: 16; y: 16; width: parent.width - 32
                    spacing: jan.vao - 4
                    readonly property int n: Math.max(1, jan.p ? jan.p.horas.length : 1)
                    readonly property int porLinha: Math.ceil(n / Math.ceil(n / Math.max(1, Math.floor((width + spacing) / (68 + spacing)))))
                    readonly property real lado: Math.floor((width - (porLinha - 1) * spacing) / porLinha)
                    Repeater {
                        model: jan.p ? jan.p.horas : []
                        Rectangle {
                            id: hora
                            required property var modelData
                            required property int index
                            readonly property bool agora: index === 0
                            width: horas.lado; height: 104
                            radius: 18
                            color: agora ? Tema.pri : Tema.secCont
                            Column {
                                anchors.centerIn: parent; spacing: 8
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: hora.agora ? qsTr("Agora") : hora.modelData.hora + " h"
                                       color: hora.agora ? Tema.onPri : Tema.onSecCont; font.pixelSize: 12 }
                                Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nome: hora.modelData.icone; tam: 24
                                          cor: hora.agora ? Tema.onPri : Tema.onSecCont }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: jan.graus(hora.modelData.temp)
                                       color: hora.agora ? Tema.onPri : Tema.onSecCont; font.pixelSize: 16; font.weight: Font.Medium }
                            }
                        }
                    }
                }
            }
        }
        // ───────── os próximos dias: a lista agrupada, a faixa da mínima à máxima no fim ─────────
        ListaGrupo {
            id: dias
            titulo: qsTr("Próximos dias em detalhe")
            visible: jan.avancado
            readonly property var lista: jan.p ? jan.p.dias.filter(d => d.min !== null).slice(0, 8) : []
            readonly property real menor: Math.min(...lista.map(d => d.min), 99)
            readonly property real maior: Math.max(...lista.map(d => d.max), -99)
            readonly property real larguraFaixa: Math.max(60, Math.min(240, width * 0.26))
            Repeater {
                model: dias.lista
                ItemLista {
                    required property var modelData
                    required property int index
                    clicavel: false
                    icone: modelData.icone
                    titulo: jan.nomeDoDia(modelData.data, index)
                    detalhe: modelData.chuva >= 0.5 ? modelData.ceu + " · " + String(modelData.chuva).replace(".", ",") + " mm" : modelData.ceu
                    Row {
                        spacing: 12
                        Text { width: 36; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                               text: jan.graus(modelData.min); color: Tema.sub; font.pixelSize: 15 }
                        // a faixa da mínima à máxima, na escala da semana (na cor principal, sem degradê)
                        Rectangle {
                            id: faixa
                            anchors.verticalCenter: parent.verticalCenter
                            width: dias.larguraFaixa; height: 8; radius: 4; color: Kit.trilho
                            readonly property real escala: Math.max(1, dias.maior - dias.menor)
                            Rectangle {
                                height: parent.height; radius: 4
                                x: parent.width * (modelData.min - dias.menor) / faixa.escala
                                width: Math.max(8, parent.width * (modelData.max - modelData.min) / faixa.escala)
                                color: Tema.pri
                            }
                        }
                        Text { width: 36; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                               text: jan.graus(modelData.max); color: Tema.texto; font.pixelSize: 15; font.weight: Font.Medium }
                    }
                }
            }
        }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; papel: "legenda"
                text: jan.p ? qsTr("Previsão: %1 · atualizada %2").arg(jan.p.fonte).arg(Qt.formatTime(new Date(jan.p.quando * 1000), qsTr("HH:mm"))): "" }
        }
        // sem cidade ainda / carregando: a tela vazia do molde (C) com o objeto realista do Tempo (entra e faz a ação)
        Vazio {
            anchors.centerIn: parent; visible: !jan.p
            width: Math.min(720, parent.width - 48)
            objeto: "arte/tempo-folha.png"; quadros: 32; cor: "laranja"
            esperando: jan.carregando
            titulo: jan.carregando ? qsTr("Buscando a previsão…") : qsTr("Escolha a sua cidade")
            texto: qsTr("A cidade escolhida vale também para o relógio da barra, o Calendário e a Iryn.")
            Botao { visible: !jan.carregando; texto: qsTr("Escolher a cidade"); icone: "find-location-symbolic"; tipo: "cheio"; onClicado: cidades.abrir() }
        }
    }
    // ───────── a paisagem da opção C: céu (dia: o tom laranja; noite: o azul), o arco pontilhado do nascer ao pôr,
    // o sol que anda até a hora de agora (uma vez, ao abrir), duas colinas, a temperatura grande e o céu ─────────
    component Paisagem: Rectangle {
        id: pz
        radius: Kit.raioCartao; clip: true
        readonly property bool noite: !jan.dia
        color: Kit.corAssunto(noite ? "azul" : "laranja").fundo
        // 09/12/2026: com espaço, o arco fica à direita do texto (antes a linha pontilhada passava por cima do céu)
        readonly property real x0: width >= 520 ? Math.round(width * 0.42) : 40
        readonly property real x1: width - 40
        readonly property real base: height - 110
        readonly property real alto: Math.min(base - 40, height * 0.62)
        property real f: 0                                     // onde o sol está no arco agora (anima de 0 até fracSol)
        readonly property real alvo: Math.max(0, Math.min(1, jan.semSol ? (jan.agoraMin - 360) / 720 : jan.fracSol))
        function tocar() { f = 0; anda.restart() }
        NumberAnimation { id: anda; target: pz; property: "f"; to: pz.alvo; duration: Tema.animar ? 1600 : 0; easing.type: Easing.InOutCubic }
        onAlvoChanged: if (!anda.running) f = alvo
        Component.onCompleted: Qt.callLater(tocar)
        function px(t) { return x0 + t * (x1 - x0) }
        function py(t) { return base - 4 * alto * t * (1 - t) }     // a mesma parábola do arco pontilhado
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {                                        // o arco do sol, pontilhado
                strokeColor: Kit.corForte(pz.noite ? "azul" : "laranja"); strokeWidth: 2.5; fillColor: "transparent"
                strokeStyle: ShapePath.DashLine; dashPattern: [1.6, 3.2]; capStyle: ShapePath.RoundCap
                startX: pz.x0; startY: pz.base
                PathQuad { x: pz.x1; y: pz.base; controlX: (pz.x0 + pz.x1) / 2; controlY: pz.base - 2 * pz.alto }
            }
            ShapePath {                                        // a colina de trás
                strokeColor: "transparent"; fillColor: Kit.misturar(Kit.corAssunto("verde").fundo, Kit.corForte("verde"), Tema.escuro ? 0.25 : 0.12)
                startX: 0; startY: pz.height - 150
                PathQuad { x: pz.width * 0.35; y: pz.height - 120; controlX: pz.width * 0.16; controlY: pz.height - 200 }
                PathQuad { x: pz.width; y: pz.height - 160; controlX: pz.width * 0.7; controlY: pz.height - 60 }
                // os cantos de baixo acompanham o canto do cartão (o recorte do Rectangle é reto)
                PathLine { x: pz.width; y: pz.height - pz.radius }
                PathArc { x: pz.width - pz.radius; y: pz.height; radiusX: pz.radius; radiusY: pz.radius }
                PathLine { x: pz.radius; y: pz.height }
                PathArc { x: 0; y: pz.height - pz.radius; radiusX: pz.radius; radiusY: pz.radius }
            }
            ShapePath {                                        // a colina da frente
                strokeColor: "transparent"; fillColor: Kit.misturar(Kit.corAssunto("verde").fundo, Kit.corForte("verde"), Tema.escuro ? 0.45 : 0.32)
                startX: 0; startY: pz.height - 90
                PathQuad { x: pz.width * 0.55; y: pz.height - 85; controlX: pz.width * 0.28; controlY: pz.height - 130 }
                PathQuad { x: pz.width; y: pz.height - 95; controlX: pz.width * 0.8; controlY: pz.height - 50 }
                // os cantos de baixo acompanham o canto do cartão (o recorte do Rectangle é reto)
                PathLine { x: pz.width; y: pz.height - pz.radius }
                PathArc { x: pz.width - pz.radius; y: pz.height; radiusX: pz.radius; radiusY: pz.radius }
                PathLine { x: pz.radius; y: pz.height }
                PathArc { x: 0; y: pz.height - pz.radius; radiusX: pz.radius; radiusY: pz.radius }
            }
        }
        // o sol (de dia) ou a lua (de noite): um círculo com halo, andando pelo arco
        Item {
            id: astro
            width: 120; height: 120
            x: pz.px(pz.noite ? 0.5 : pz.f) - width / 2; y: pz.py(pz.noite ? 0.5 : pz.f) - height / 2
            Rectangle { anchors.centerIn: parent; width: 120; height: 120; radius: 60; color: pz.noite ? "#FFFFFF" : "#FFC24A"; opacity: 0.22 }
            Rectangle { anchors.centerIn: parent; width: 68; height: 68; radius: 34
                        gradient: Gradient { GradientStop { position: 0; color: pz.noite ? "#F4F1E6" : "#FFD66B" }
                                             GradientStop { position: 1; color: pz.noite ? "#CFCBBE" : "#F59A23" } } }
        }
        Text { x: pz.x0 - 12; y: pz.base + 14; text: jan.p && jan.p.nascer ? jan.p.nascer.replace(":", "h") : ""; color: Tema.sub; font.pixelSize: 13 }
        Text { x: pz.x1 - width + 12; y: pz.base + 14; text: jan.p && jan.p.por ? jan.p.por.replace(":", "h") : ""; color: Tema.sub; font.pixelSize: 13 }
        Column {
            x: 32; y: 22; spacing: 2; width: pz.width - 64
            Text { visible: !jan.cidadeNoTitulo; width: parent.width; elide: Text.ElideRight; text: jan.p ? jan.p.cidade : ""
                   color: Tema.sub; font.pixelSize: 14; font.weight: Font.Medium }
            Text { text: jan.p ? jan.graus(jan.p.temp) : ""; color: Tema.texto; font.pixelSize: pz.width < 520 ? 72 : 96; font.weight: Font.Light }
            Text { width: parent.width; text: jan.p ? jan.p.ceu : ""; color: Tema.texto; font.pixelSize: 20; wrapMode: Text.Wrap }
            Text { width: parent.width; text: jan.faltaSol(); color: Tema.sub; font.pixelSize: 13; visible: !!text }
        }
    }
    // procurar cidade no meio da barra de título (criador, 08/12): Enter abre a escolha já com o nome procurado
    PesquisaTitulo {
        id: pesquisaCidade
        dica: qsTr("Procurar cidade")
        onEditado: (t) => texto = t
        onConfirmado: { const t = texto.trim(); texto = ""; cidades.abrir(); if (t) termo.texto = t }
    }
    // ───────── escolher a cidade ─────────
    Dialogo {
        id: cidades
        titulo: qsTr("Escolher a cidade")
        texto: qsTr("Vale para o relógio da barra, o Calendário e a Iryn. Todos os municípios do Brasil; de outros países, procure na internet.")
        confirmar: qsTr("Fechar")
        cancelar: ""
        Campo {
            id: termo; width: parent.width; dica: qsTr("Nome da cidade (ex.: Recife)")
            onTextoChanged: { jan.fora = false; jan.avisoBusca = ""; buscaJa.restart() }
            onConfirmado: buscaJa.triggered()
        }
        // a resposta só vale se o texto ainda for o mesmo (uma busca antiga não cobre a nova)
        Timer { id: buscaJa; interval: 250
                onTriggered: { const t = termo.texto, f = jan.fora
                    Motor.pedir(f ? "procurar_fora" : "procurar", { termo: t }, (r) => {
                        if (termo.texto !== t || jan.fora !== f) return
                        jan.achados = r.lugares || []
                        if (f) jan.avisoBusca = r.erro ? qsTr("Sem internet para procurar fora do Brasil.")
                                              : !jan.achados.length ? qsTr("Nenhuma cidade com esse nome.") : qsTr("Busca: Open-Meteo e GeoNames · CC BY 4.0")
                    }) } }
        // todas as achadas (até 12, como no 1.0); a lista rola se não couber na janela
        Flickable {
            id: rolaAchados
            width: parent.width; visible: jan.achados.length > 0
            height: Math.min(grupoAchados.implicitHeight, Math.max(120, jan.height - 400))
            contentHeight: grupoAchados.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        ListaGrupo {
            id: grupoAchados
            width: rolaAchados.width
            Repeater {
                model: jan.achados
                ItemLista {
                    required property var modelData
                    titulo: modelData.nome + (modelData.uf ? " · " + modelData.uf : "")
                    onClicado: Motor.pedir("escolher", modelData, (r) => { if (r.erro) { jan.avisar(r.erro, 5); return }
                        cidades.fechar(); jan.avisar(qsTr("Cidade trocada para %1.").arg(modelData.nome)); jan.atualizar() })
                }
            }
        }
        }
        // cidades salvas: aparecem enquanto não se procura nada; tocar troca, o x esquece
        Texto { width: parent.width; visible: !termo.texto && jan.salvas.length > 0; papel: "legenda"; text: qsTr("Cidades salvas") }
        ListaGrupo {
            width: parent.width; visible: !termo.texto && jan.salvas.length > 0
            Repeater {
                model: termo.texto ? [] : jan.salvas
                ItemLista {
                    required property var modelData
                    titulo: modelData.nome + (modelData.uf ? " · " + modelData.uf : "")
                    onClicado: Motor.pedir("escolher", modelData, (r) => { if (r.erro) { jan.avisar(r.erro, 5); return }
                        cidades.fechar(); jan.avisar(qsTr("Cidade trocada para %1.").arg(modelData.nome)); jan.atualizar() })
                    Botao { tipo: "icone"; implicitWidth: 32; implicitHeight: 32; tamIcone: 16; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                 icone: "window-close-symbolic"; dica: qsTr("Esquecer esta cidade")
                                 onClicado: Motor.pedir("esquecer", modelData, (r) => jan.salvas = r.lugares || []) }
                }
            }
        }
        Texto { width: parent.width; visible: !!jan.avisoBusca; papel: "legenda"; text: jan.avisoBusca }
        Botao { visible: termo.texto.length >= 2 && !jan.fora; texto: qsTr("Procurar em outros países"); icone: "find-location-symbolic"; tipo: "plano"
                onClicado: { jan.fora = true; buscaJa.triggered() } }
        onAbertoChanged: if (aberto) { termo.texto = ""; jan.achados = []; termo.entrada.forceActiveFocus()
                                        Motor.pedir("salvas", {}, (r) => jan.salvas = r.lugares || []) }
    }
    // ensaio: LAVYN_TEMPO_PRINTS=pasta fotografa (agora e a troca de cidade) e sai
    readonly property string pastaFotos: Ponte.ambiente("LAVYN_TEMPO_PRINTS")
    function rolarFim(y) { pagina.contentY = y === undefined ? Math.max(0, pagina.contentHeight - pagina.height) : y }
    // revisão dos tamanhos (02/12): os tamanhos da setinha do título (0 Normal, 1 Compacta, 2 Média, 3 Maximizada),
    // como a Janela da base faz; compacta → média → normal → maximizada → normal → média → compacta, uma foto em cada
    function tamanho(i) {
        // sem tela de verdade (offscreen) a "tela" tem 800 × 600 e a maximizada fica presa nela: nas fotos, a
        // maximizada é uma janela de 1920 × 1080 (o tamanho de uma tela Full HD)
        if (i === 3) { jan.showNormal(); jan.width = 1920; jan.height = 1080; return }
        jan.showNormal()
        const t = [[jan.larguraNormal, jan.alturaNormal], [460, 720], [840, 640]][i]
        jan.width = t[0]; jan.height = t[1]
    }
    readonly property var tamanhosFotos: passosTamanhos("20-agora", () => rolarFim(0))
        .concat(passosTamanhos("30-dias", () => rolarFim(300)),
                [["40-sem-cidade-compacta", () => { jan.p = null; jan.tamanho(1) }], ["41-sem-cidade-maximizada", () => jan.tamanho(3)],
                 ["42-sem-cidade-normal", () => jan.tamanho(0)]])
    function passosTamanhos(prefixo, antes) {
        return [["compacta", 1], ["media", 2], ["normal", 0], ["maximizada", 3], ["normal", 0], ["media", 2], ["compacta", 1]]
            .map((c, k) => [prefixo + "-" + (k + 1) + "-" + c[0], () => { if (k === 0 && antes) antes(); jan.tamanho(c[1]) }])
    }
    Timer {
        property int passo: 0
        running: !!jan.pastaFotos && jan.visible
        interval: passo > 5 ? 1500 : 4000; repeat: true           // os passos de tamanho não esperam a previsão
        onTriggered: {
            if (passo === 0) { passo++; return }
            if (passo === 1) { Ponte.foto(jan, jan.pastaFotos + "/01-tempo.png"); jan.avancado = true; Qt.callLater(rolarFim); passo++; return }
            if (passo === 2) { Ponte.foto(jan, jan.pastaFotos + "/02-dias.png"); jan.avancado = false; cidades.abrir(); termo.texto = "reci"; passo++; return }
            if (passo === 3) { Ponte.foto(jan, jan.pastaFotos + "/03-cidade.png")
                const a = jan.achados.find(l => l.nome === "Recife"); if (a) Motor.pedir("escolher", a, () => {}); cidades.fechar(); jan.width = 520; jan.height = 720; rolarFim(0); passo++; return }
            if (passo === 4) { Ponte.foto(jan, jan.pastaFotos + "/04-estreita.png"); passo++; return }
            // os tamanhos da janela (com a página no meio da rolagem), depois a casa sem cidade
            const k = passo - 5
            if (k > 0) Ponte.foto(jan, jan.pastaFotos + "/" + jan.tamanhosFotos[k - 1][0] + ".png")
            if (k < jan.tamanhosFotos.length) { jan.tamanhosFotos[k][1](); passo++; return }
            Ponte.foto(jan, jan.pastaFotos + "/05-sem-cidade.png"); Qt.quit()
        }
    }
}
