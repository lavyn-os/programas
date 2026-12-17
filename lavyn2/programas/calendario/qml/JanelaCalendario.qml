// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O Calendário (prévia aprovada pelo criador em 26/11/2026, agora no visual do 2.0): o mês com os feriados nacionais e
// do estado, o tempo em cada dia, o painel do dia (clima, alertas, agenda, anotações e a Iryn), a agenda dos próximos
// 60 dias, os contatos, as anotações, os feriados do ano, o tempo com os alertas do INMET e os ajustes.
// Os eventos ficam na agenda do sistema (as contas Google/Microsoft aparecem sozinhas), pelo motor do 1.0.
Janela {
    id: jan
    nome: "Calendário"
    larguraNormal: 1240; alturaNormal: 800
    // as páginas na BarraLateral do molde (nome + dica); os Ajustes ficam no Avançado
    readonly property var paginas: [
        { chave: "agenda", icone: "view-list-symbolic", nome: qsTr("Agenda"), dica: qsTr("O seu dia, compromisso a compromisso"), cor: "azul" },
        { chave: "calendario", icone: "x-office-calendar-symbolic", nome: qsTr("Calendário"), dica: qsTr("O mês com feriados e o tempo"), cor: "laranja" },
        { chave: "contatos", icone: "avatar-default-symbolic", nome: qsTr("Contatos"), dica: qsTr("Das suas contas"), cor: "verde" },
        { chave: "anotacoes", icone: "document-edit-symbolic", nome: qsTr("Anotações"), dica: qsTr("O que você anotou em cada dia"), cor: "amarelo" },
        { chave: "feriados", icone: "starred-symbolic", nome: qsTr("Feriados"), dica: qsTr("Nacionais e do seu estado"), cor: "vermelho" },
        { chave: "tempo", icone: "weather-few-clouds-symbolic", nome: qsTr("Tempo"), dica: qsTr("Previsão e alertas do INMET"), cor: "ciano" }]
    readonly property var todas: paginas.concat([{ chave: "ajustes", icone: "emblem-system-symbolic", nome: qsTr("Ajustes"), dica: qsTr("Estado, contas e semana"), cor: "cinza" }])
    readonly property var visiveis: avancado ? todas : paginas
    onAvancadoChanged: if (!avancado && atual === "ajustes") atual = "agenda"
    property string atual: "agenda"

    // ───────── datas (sempre "AAAA-MM-DD", no fuso deste PC) ─────────
    readonly property var meses: ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro",
                                  "outubro", "novembro", "dezembro"]
    readonly property var diasLongos: ["Segunda-feira", "Terça-feira", "Quarta-feira", "Quinta-feira", "Sexta-feira", "Sábado", "Domingo"]
    readonly property var siglas: ["DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SÁB"]
    function dois(n) { return String(n).padStart(2, "0") }
    function deIso(s) { const p = s.split("-"); return new Date(+p[0], +p[1] - 1, +p[2].substr(0, 2), 12) }
    function iso(d) { return d.getFullYear() + "-" + dois(d.getMonth() + 1) + "-" + dois(d.getDate()) }
    function somar(s, n) { const d = deIso(s); d.setDate(d.getDate() + n); return iso(d) }
    function semana(s) { return (deIso(s).getDay() + 6) % 7 }          // 0 = segunda, como no Python
    function diaLongo(s) { return diasLongos[semana(s)] }
    function ddmm(s) { return s.substr(8, 2) + "/" + s.substr(5, 2) }
    function hora(dt) { return dt.substr(11, 5) }
    function quando(dt) {                                                // "hoje 15:00", "amanhã 08:00", "03/12 10:00"
        if (!dt) return "—"
        const d = dt.substr(0, 10)
        return (d === hoje ? "hoje" : d === somar(hoje, 1) ? "amanhã" : ddmm(d)) + " " + hora(dt)
    }
    property string hoje: iso(new Date())
    Timer { interval: 60000; repeat: true; running: true; onTriggered: jan.hoje = jan.iso(new Date()) }
    property int ano: +hoje.substr(0, 4)
    property int mes: +hoje.substr(5, 2)                                 // 1 a 12
    property string sel: hoje
    readonly property string primeiro: ano + "-" + dois(mes) + "-01"
    readonly property string iniGrade: somar(primeiro, -((semana(primeiro) + 1) % 7))    // a grade começa no domingo
    readonly property string fimGrade: somar(iniGrade, 41)

    // ───────── dados ─────────
    property var eventos: ({})              // "AAAA-MM-DD" → [evento]
    property var contas: []                 // [{nome, cor}]
    property bool agendaPronta: false
    property int pedidoEventos: 0
    readonly property var feriadosGrade: (Dados.uf, Dados.feriadosEntre(iniGrade, fimGrade))
    function feriadosDoDia(d) {
        if (d >= iniGrade && d <= fimGrade) return feriadosGrade[d] || []
        return (Dados.feriadosEntre(d, d))[d] || []
    }
    property var prev: null                 // {cidade, dias: {AAAA-MM-DD: {min, max, chuva_mm, ceu, icone}}, agoraTemp}
    property var alertas: []
    property string cidade: ""
    property string fonte: "MET Norway · CC BY 4.0"
    property string fonteAlertas: "INMET · Avisos meteorológicos"
    function tempoDoDia(d) { return prev && prev.dias ? prev.dias[d] || null : null }
    function atualizar() {
        const n = ++pedidoEventos
        Motor.pedir("eventos", { ini: iniGrade, fim: fimGrade }, (r) => {
            if (n !== jan.pedidoEventos) return                     // já pediram outro mês
            if (r.erro) { jan.avisar(qsTr("A agenda não respondeu: %1").arg(r.erro), 5); return }
            const por = {}
            for (const e of r.eventos) (por[e.inicio.substr(0, 10)] = por[e.inicio.substr(0, 10)] || []).push(e)
            jan.eventos = por
            jan.contas = r.contas
            jan.agendaPronta = true
        })
    }
    function carregarTempo() {
        Motor.pedir("tempo", {}, (r) => {
            if (r.erro) return
            jan.cidade = r.cidade; jan.prev = r.prev; jan.alertas = r.alertas
            jan.fonte = r.fonte; jan.fonteAlertas = r.fonteAlertas
        })
    }
    onIniGradeChanged: atualizar()
    Component.onCompleted: {
        // a primeira vez (sem estado no calendario.json): o estado da cidade do tempo, como no 1.0
        Motor.pedir("cidade", {}, (r) => { if (!Dados.ufEscolhida) Dados.escolherUfPelaCidade(r.nome || "") })
        atualizar()
        carregarTempo()
    }
    // como o 1.0 ao abrir: a previsão e os alertas de novo a cada 30 minutos com a janela aberta
    Timer { interval: 30 * 60 * 1000; repeat: true; running: jan.visible; onTriggered: jan.carregarTempo() }

    // ───────── navegação ─────────
    function ir(chave) {
        if (!todas.find(x => x.chave === chave)) return
        if (chave === "ajustes") avancado = true
        atual = chave
        if (chave === "anotacoes") Dados.lerNotas()
    }
    property int passoMes: 1                     // M3E "eixo lateral": a grade entra pelo lado da direção escolhida
    function mudarMes(passo) {
        passoMes = passo >= 0 ? 1 : -1
        const m = mes - 1 + passo
        ano = ano + Math.floor(m / 12)
        mes = ((m % 12) + 12) % 12 + 1
    }
    function irPara(d) {
        sel = d
        ano = +d.substr(0, 4); mes = +d.substr(5, 2)
        ir("calendario")
    }

    // ───────── ações ─────────
    function criar(titulo, inicio, diaTodo, feito, extra) {
        Motor.pedir("criar", Object.assign({ titulo: titulo, inicio: inicio, dia_todo: diaTodo }, extra || {}), (r) => feito(!!r.ok))
    }
    // repetir (o FREQ do iCalendar) e aviso (minutos antes; -1 = sem aviso), na ordem das listas do diálogo
    readonly property var repeticoes: [["", qsTr("Não repete")], ["DAILY", qsTr("Todo dia")], ["WEEKLY", qsTr("Toda semana")],
                                       ["MONTHLY", qsTr("Todo mês")], ["YEARLY", qsTr("Todo ano")],
                                       // regras (RRULE do iCalendar sem o "FREQ=")
                                       ["WEEKLY;BYDAY=MO,TU,WE,TH,FR", qsTr("Dias úteis")],
                                       ["WEEKLY;INTERVAL=2", qsTr("A cada 2 semanas")],
                                       ["MONTHLY;INTERVAL=3", qsTr("A cada 3 meses")],
                                       ["MONTHLY;BYMONTHDAY=-1", qsTr("Último dia do mês")]]
    // as próximas datas de uma repetição a partir do dia (para a prévia embaixo da escolha)
    function proximasDatas(dia, rep, n) {
        if (!rep) return []
        const d0 = deIso(dia), saida = []
        for (let k = 0, guarda = 0; saida.length < n && guarda < 400; guarda++) {
            let d
            if (rep === "DAILY") d = new Date(d0.getFullYear(), d0.getMonth(), d0.getDate() + guarda, 12)
            else if (rep === "WEEKLY" || rep === "WEEKLY;INTERVAL=2")
                d = new Date(d0.getFullYear(), d0.getMonth(), d0.getDate() + guarda * (rep === "WEEKLY" ? 7 : 14), 12)
            else if (rep === "WEEKLY;BYDAY=MO,TU,WE,TH,FR") {
                d = new Date(d0.getFullYear(), d0.getMonth(), d0.getDate() + guarda, 12)
                if (d.getDay() === 0 || d.getDay() === 6) continue
            } else if (rep === "MONTHLY;BYMONTHDAY=-1") d = new Date(d0.getFullYear(), d0.getMonth() + guarda + 1, 0, 12)
            else {
                const passo = rep === "YEARLY" ? 12 : rep === "MONTHLY;INTERVAL=3" ? 3 : 1
                const m = d0.getMonth() + guarda * passo
                const ult = new Date(d0.getFullYear(), m + 1, 0).getDate()
                d = new Date(d0.getFullYear(), m, Math.min(d0.getDate(), ult), 12)
            }
            if (iso(d) >= dia) saida.push(d)
        }
        return saida.map(d => dois(d.getDate()) + "/" + dois(d.getMonth() + 1))
    }
    // modelos prontos: preenchem o diálogo (título, duração, local, repetir, aviso)
    readonly property var modelos: [
        { nome: qsTr("Sem modelo") },
        { nome: qsTr("Reunião · 1 h"), titulo: qsTr("Reunião"), min: 60, local: "", rep: 0, aviso: 10 },
        { nome: qsTr("Consulta médica"), titulo: qsTr("Consulta"), min: 60, local: "", rep: 0, aviso: 1440 },
        { nome: qsTr("Almoço · 1 h"), titulo: qsTr("Almoço"), min: 60, local: "", rep: 0, aviso: -1 },
        { nome: qsTr("Aula semanal · 2 h"), titulo: qsTr("Aula"), min: 120, local: "", rep: 2, aviso: 30 },
        { nome: qsTr("Pagar conta"), titulo: qsTr("Pagar conta"), min: 0, local: "", rep: 3, aviso: 1440 }]
    function usarModelo(i) {
        const m = modelos[i]
        if (!m || !m.titulo) return
        oque.texto = m.titulo
        localNovo.texto = m.local
        repNovo.atual = m.rep
        avisoNovo.atual = Math.max(0, avisos.findIndex(x => x[0] === m.aviso))
        if (m.min > 0) {
            const h = horaNovo.texto.trim() ? horaNovo.texto.trim().split("h").join(":") : "09:00"
            horaNovo.texto = h.indexOf(":") < 0 ? h + ":00" : h
            const p = horaNovo.texto.split(":"), t = (+p[0]) * 60 + (+p[1] || 0) + m.min
            fimNovo.texto = t < 24 * 60 ? dois(Math.floor(t / 60)) + ":" + dois(t % 60) : ""
        } else { horaNovo.texto = ""; fimNovo.texto = "" }
    }
    readonly property var avisos: [[-1, qsTr("Sem aviso")], [0, qsTr("Na hora")], [10, qsTr("10 minutos antes")],
                                   [30, qsTr("30 minutos antes")], [60, qsTr("1 hora antes")], [1440, qsTr("1 dia antes")]]
    function apagar(ev) { apagarDlg.ev = ev; apagarDlg.texto = ev.titulo; apagarDlg.abrir() }
    function novoEvento() { novo.origem = Qt.rect(0, 0, 0, 0); novo.ev = null; novo.abrir() }
    TextEdit { id: copiador; visible: false }
    function copiarTexto(t) {
        copiador.text = t || ""
        copiador.selectAll()
        copiador.copy()
        avisar(qsTr("Título copiado."))
    }
    function duplicarParaAmanha(ev) {
        if (!ev || !ev.inicio) return
        const diaOrig = ev.inicio.substr(0, 10)
        const amanha = somar(diaOrig, 1)
        const inicio = amanha + ev.inicio.substr(10)
        const fim = ev.fim && ev.fim.length >= 19 ? somar(ev.fim.substr(0, 10), 1) + ev.fim.substr(10) : null
        const extra = { fim: fim, local: ev.local || "", repetir: ev.repetir || "",
                        aviso: ev.aviso === null || ev.aviso === undefined ? null : ev.aviso }
        criar(ev.titulo || "Compromisso", inicio, !!ev.dia_todo, (ok) => {
            if (ok) { avisar(qsTr("Compromisso duplicado para %1.").arg(ddmm(amanha))); atualizar() }
            else avisar(qsTr("Não deu para duplicar o compromisso."))
        }, extra)
    }

    // ───────── busca rápida de compromissos e menus de contexto ─────────
    property string termoBusca: ""
    property var eventosBusca: []
    property bool buscandoEventos: false
    property bool _buscaCarregada: false
    function carregarEventosBusca() {
        if (buscandoEventos) return
        buscandoEventos = true
        Motor.pedir("eventos", { ini: somar(hoje, -90), fim: somar(hoje, 365) }, (r) => {
            jan.buscandoEventos = false
            jan._buscaCarregada = true
            jan.eventosBusca = (r && r.eventos) ? r.eventos : []
        })
    }
    function abrirBusca() {
        if (!_buscaCarregada) carregarEventosBusca()
        trilho.pesquisa.entrada.forceActiveFocus()
        trilho.pesquisa.entrada.selectAll()
    }
    function fecharBusca() { termoBusca = "" }
    readonly property var resultadosBusca: {
        const t = termoBusca.trim().toLowerCase()
        if (!t) return []
        const fonte = _buscaCarregada ? eventosBusca : Object.keys(eventos).reduce((a, d) => a.concat(eventos[d] || []), [])
        return fonte.filter(e => {
            const hay = ((e.titulo || "") + " " + (e.local || "") + " " + (e.agenda || "")).toLowerCase()
            return hay.indexOf(t) >= 0
        }).slice().sort((a, b) => a.inicio < b.inicio ? -1 : a.inicio > b.inicio ? 1 : 0).slice(0, 50)
    }
    property var _ctxAcao: null
    function abrirMenuEvento(origem, px, py, ev) {
        if (!ev) return
        _ctxAcao = (c) => {
            if (c === "editar") editar(ev, origem)
            else if (c === "duplicar") duplicarParaAmanha(ev)
            else if (c === "copiar") copiarTexto(ev.titulo || "")
            else if (c === "apagar") apagar(ev)
        }
        menuCtx.opcoes = [
            { icone: "document-edit-symbolic", texto: qsTr("Editar"), atalho: "Enter", chave: "editar" },
            { icone: "edit-copy-symbolic", texto: qsTr("Duplicar para amanhã"), chave: "duplicar" },
            { icone: "edit-copy-symbolic", texto: qsTr("Copiar título"), chave: "copiar" },
            { icone: "user-trash-symbolic", texto: qsTr("Apagar"), chave: "apagar", perigo: true }
        ]
        menuCtx.abrirEm(origem, px, py)
    }
    function abrirMenuDia(origem, px, py, dia) {
        _ctxAcao = (c) => {
            if (c === "novoDia") { sel = dia; novoEvento() }
            else if (c === "irHoje") irPara(hoje)
        }
        menuCtx.opcoes = [
            { icone: "list-add-symbolic", texto: qsTr("Novo compromisso neste dia"), atalho: "Ctrl+N", chave: "novoDia" },
            { icone: "go-jump-symbolic", texto: qsTr("Ir para hoje"), atalho: "T", chave: "irHoje" }
        ]
        menuCtx.abrirEm(origem, px, py)
    }
    readonly property bool _emEntrada: {
        const f = jan.activeFocusItem
        const digitando = !!(f && (f.cursorVisible !== undefined || f.echoMode !== undefined))
        return digitando || novo.aberto || apagarDlg.aberto || irynDlg.aberto || menuCtx.aberto || termoBusca.trim().length > 0
    }
    // peca (opcional): o evento clicado; o cartão do compromisso cresce dele (M3E, 10/12)
    function editar(ev, peca) {
        novo.origem = peca ? peca.mapToItem(novo, 0, 0, peca.width, peca.height) : Qt.rect(0, 0, 0, 0)
        novo.ev = ev
        novo.abrir()
        oque.texto = ev.titulo || ""
        diaNovo.texto = ddmm(novo.dia) + "/" + novo.dia.substr(0, 4)
        horaNovo.texto = ev.dia_todo ? "" : hora(ev.inicio)
        fimNovo.texto = ev.dia_todo || !ev.fim || ev.fim.substr(0, 10) !== ev.inicio.substr(0, 10) ? "" : hora(ev.fim)
        localNovo.texto = ev.local || ""
        repNovo.atual = Math.max(0, repeticoes.findIndex(x => x[0] === (ev.repetir || "")))
        const av = ev.aviso === null || ev.aviso === undefined ? -1 : ev.aviso
        const ia = avisos.findIndex(x => x[0] === av)
        avisoNovo.atual = ia < 0 ? 0 : ia
    }
    function adicionarConta() {
        Motor.pedir("contas_online", {}, (r) => {
            if (r.ok) jan.avisar(qsTr("Adicione a conta Google ou Microsoft. Os calendários aparecem aqui sozinhos."), 6)
            else jan.avisar(qsTr("As contas online não estão disponíveis neste sistema."))
        })
    }
    property var pedidoIryn: null
    signal irynMarcou()
    signal rolarLado()            // só no ensaio de fotos
    function pedirIryn(texto) {
        texto = texto.trim()
        if (!texto) return
        const r = Dados.entender(texto)
        if (!r.frase) { avisar(qsTr("A Iryn não achou a data. Tente: “reunião amanhã às 9h” ou “consulta dia 12 às 8h”."), 6); return }
        pedidoIryn = r
        irynDlg.texto = r.frase
        irynDlg.abrir()
    }
    function escolheuCidade(lugar) {
        Motor.pedir("escolher", lugar, () => {
            // os feriados acompanham o estado da cidade
            if (Dados.estados.some(e => e.uf === lugar.uf) && lugar.uf !== Dados.uf) Dados.uf = lugar.uf
            jan.avisar(qsTr("Cidade do tempo: %1").arg(lugar.nome))
            jan.carregarTempo()
            jan.ir("calendario")
        })
    }
    readonly property color corFeriado: Kit.erroFundo
    readonly property color textoFeriado: Kit.erroTexto

    Item {
        anchors.fill: parent
        // a faixa no topo só com alerta vermelho (Grande perigo) do INMET para a cidade
        Rectangle {
            id: faixa
            readonly property var alerta: jan.alertas.find(x => x.nivel >= 3) || null
            width: parent.width
            height: alerta ? 48 : 0
            clip: true
            color: "#B3261E"
            Behavior on height { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando) && Kit.molas); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } }
            Row {
                x: 16; height: 48; spacing: 10
                width: parent.width - 32
                Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: "dialog-warning-symbolic"; tam: 18; cor: "white" }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28 - verAlerta.width - 20
                    text: faixa.alerta ? qsTr("Alerta vermelho: %1 até %2").arg(faixa.alerta.fenomeno).arg(jan.quando(faixa.alerta.fim)): ""
                    color: "white"; font.pixelSize: 13; font.weight: Font.Medium; elide: Text.ElideRight
                }
                Botao {
                    id: verAlerta
                    anchors.verticalCenter: parent.verticalCenter
                    texto: qsTr("Ver o alerta"); tipo: "tonal"; tamanho: "pp"; corTexto: "white"; corFundo: Qt.rgba(1, 1, 1, 0.18)
                    onClicado: jan.ir("tempo")
                }
            }
        }
        Shortcut { sequence: "Ctrl+R"; onActivated: { jan.atualizar(); jan.carregarTempo(); jan._buscaCarregada = false } }
        Shortcut { sequence: "Ctrl+F"; enabled: !novo.aberto && !apagarDlg.aberto && !irynDlg.aberto; onActivated: jan.abrirBusca() }
        Shortcut { sequence: "Ctrl+N"; enabled: !novo.aberto && !apagarDlg.aberto && !irynDlg.aberto; onActivated: jan.novoEvento() }
        Shortcut { sequence: "T"; enabled: !jan._emEntrada; onActivated: jan.irPara(jan.hoje) }
        Shortcut { sequence: "PageUp"; enabled: !jan._emEntrada; onActivated: { jan.mudarMes(-1); if (jan.atual !== "calendario" && jan.atual !== "feriados") jan.ir("calendario") } }
        Shortcut { sequence: "PageDown"; enabled: !jan._emEntrada; onActivated: { jan.mudarMes(1); if (jan.atual !== "calendario" && jan.atual !== "feriados") jan.ir("calendario") } }
        Item {
            anchors { top: faixa.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
            // a BarraLateral do molde (Configurações C): nome + dica, anel aceso na escolhida; o "Novo compromisso" em cima
            BarraLateral {
                id: trilho
                height: parent.height
                itens: jan.visiveis
                atual: jan.atual
                comPesquisa: true
                dicaPesquisa: qsTr("Buscar compromissos… (Ctrl+F)")
                textoPesquisa: jan.termoBusca
                onPesquisaEditada: (t) => {
                    if (t.trim() && !jan._buscaCarregada) jan.carregarEventosBusca()
                    jan.termoBusca = t
                }
                onPesquisaConfirmada: {
                    if (jan.resultadosBusca.length > 0) {
                        jan.irPara(jan.resultadosBusca[0].inicio.substr(0, 10))
                        jan.fecharBusca()
                    }
                }
                onEscolhido: (c) => jan.ir(c)
                Botao { tipo: "cheio"; principal: true; icone: "list-add-symbolic"; texto: trilho.estreita ? "" : qsTr("Novo compromisso")
                        dica: qsTr("Novo compromisso (Ctrl+N)"); onClicado: jan.novoEvento() }
            }
            // cada página nasce na primeira visita e fica em folha contida (M3 Desktop); as listas releem ao abrir
            Rectangle {
                id: palco
                anchors { left: trilho.right; right: parent.right; top: parent.top; bottom: parent.bottom
                          topMargin: 4; rightMargin: 8; bottomMargin: 8 }
                radius: 24; color: Kit.fundo
                clip: true
                Repeater {
                    model: [
                        { chave: "calendario", comp: pMes }, { chave: "agenda", comp: pAgenda },
                        { chave: "contatos", comp: pContatos }, { chave: "anotacoes", comp: pAnotacoes },
                        { chave: "feriados", comp: pFeriados }, { chave: "tempo", comp: pTempo },
                        { chave: "ajustes", comp: pAjustes }]
                    Loader {
                        required property var modelData
                        anchors.fill: parent
                        readonly property bool minha: jan.atual === modelData.chave
                        active: minha || item !== null
                        sourceComponent: modelData.comp
                        opacity: minha ? 1 : 0
                        visible: opacity > 0.01
                        enabled: minha
                        onMinhaChanged: if (minha && item && item.abriu) item.abriu()
                        Behavior on opacity { OpacityAnimator { duration: Curvas.tPadrao } }
                        transform: Translate { y: minha ? 0 : 12
                            Behavior on y { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando) && Kit.molas); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } } }
                    }
                }
                BuscaTela {
                    id: telaBusca
                    anchors.fill: parent
                    origem: trilho.pesquisa
                    aberta: jan.termoBusca.trim().length > 0
                    onFechar: jan.fecharBusca()
                    Rolagem {
                        anchors.fill: parent
                        CabecalhoPagina {
                            programa: qsTr("Calendário"); titulo: qsTr("Buscar compromissos")
                            sub: qsTr("Resultados para “%1”.").arg(jan.termoBusca.trim())
                            resumo: [qsTr("%1 encontrados").arg(jan.resultadosBusca.length)]
                        }
                        ProgressoOnda { visible: jan.buscandoEventos; width: Math.min(parent.width, 320); indefinido: true; reta: true }
                        Vazio {
                            visible: !jan.buscandoEventos && jan.resultadosBusca.length === 0
                            width: parent.width; compacto: true
                            simbolo: "system-search-symbolic"; cor: "azul"
                            titulo: qsTr("Nenhum compromisso encontrado")
                            texto: qsTr("Tente outro termo ou limpe a busca com Esc.")
                        }
                        ListaGrupo {
                            visible: jan.resultadosBusca.length > 0
                            width: parent.width
                            Repeater {
                                model: jan.resultadosBusca
                                ItemLista {
                                    required property var modelData
                                    icone: "x-office-calendar-symbolic"; assunto: "azul"
                                    titulo: modelData.titulo || qsTr("Compromisso")
                                    detalhe: jan.ddmm(modelData.inicio.substr(0, 10)) + " · "
                                             + (modelData.dia_todo ? qsTr("dia todo") : jan.hora(modelData.inicio))
                                             + (modelData.local ? " · " + modelData.local : "")
                                             + (modelData.agenda ? " · " + modelData.agenda : "")
                                    onClicado: { jan.irPara(modelData.inicio.substr(0, 10)); jan.fecharBusca() }
                                    Simbolo { nome: "go-next-symbolic"; tam: 16; cor: Tema.sub }
                                }
                            }
                        }
                    }
                }
            }
        }
        MenuContexto {
            id: menuCtx
            onEscolhido: (c) => { if (jan._ctxAcao) jan._ctxAcao(c) }
        }
    }
    Component { id: pMes; PaginaMes { cal: jan } }
    Component { id: pAgenda; PaginaAgenda { cal: jan } }
    Component {
        id: pContatos
        PaginaLista {
            id: ct
            titulo: qsTr("Contatos"); sub: qsTr("Os contatos das suas contas. Os aniversários aparecem no calendário.")
            tituloVazio: "Ainda não há contatos"
            vazio: pronto ? qsTr("Adicione uma conta para trazer os seus.") : qsTr("Lendo os contatos…")
            botao: qsTr("Adicionar conta Google ou Microsoft")
            onBotaoClicado: jan.adicionarConta()
            icone: "avatar-default-symbolic"; varianteVazio: 3
            pronto: false
            property var lista: []
            function abriu() { Motor.pedir("contatos", {}, (r) => { ct.lista = r.contatos || []; ct.pronto = true }) }
            Component.onCompleted: abriu()
            itens: lista.map((c, i) => ({ titulo: c.nome, assunto: Kit.familiaApoio[i % Kit.familiaApoio.length],
                sub: [c.tel, c.mail, c.aniv ? qsTr("aniversário %1").arg(jan.ddmm(c.aniv)): ""].filter(x => x).join(" · ") }))
        }
    }
    Component {
        id: pAnotacoes
        PaginaLista {
            titulo: qsTr("Anotações"); sub: qsTr("O que você anotou em cada dia. Toque para abrir o dia.")
            tituloVazio: "Nenhuma anotação ainda"
            vazio: qsTr("Escreva no cartão “Anotações do dia”.")
            icone: "document-edit-symbolic"; varianteVazio: 1
            itens: Object.keys(Dados.notas).sort().reverse().map(d => ({
                titulo: d.substr(8, 2) + "/" + d.substr(5, 2) + "/" + d.substr(0, 4) + " · " + jan.diaLongo(d),
                sub: String(Dados.notas[d]).substr(0, 140), dia: d, assunto: "amarelo" }))
            onAbrirDia: (d) => jan.irPara(d)
        }
    }
    Component {
        id: pFeriados
        PaginaLista {
            readonly property string estado: Dados.nomeDoEstado(Dados.uf)
            titulo: qsTr("Feriados de %1").arg(jan.ano)
            sub: qsTr("Nacionais e de %1. Os municipais chegam numa próxima versão.").arg(estado)
            icone: "starred-symbolic"; varianteVazio: 5
            itens: (Dados.uf, Dados.feriadosDoAno(jan.ano)).map(f => ({
                titulo: jan.ddmm(f.data) + " · " + f.nome,
                sub: jan.diaLongo(f.data) + " · " + (f.tipo === "nacional" ? qsTr("Nacional") : f.tipo === "estadual" ? estado : qsTr("Ponto facultativo")),
                dia: f.data, assunto: f.tipo === "nacional" ? "vermelho" : f.tipo === "estadual" ? "laranja" : "cinza" }))
            onAbrirDia: (d) => jan.irPara(d)
        }
    }
    Component { id: pTempo; PaginaTempo { cal: jan } }
    Component { id: pAjustes; PaginaAjustes { cal: jan } }

    // ───────── diálogos ─────────
    Dialogo {
        id: novo
        property var ev: null                  // com um evento: editar em vez de marcar um novo
        readonly property string dia: ev && ev.inicio ? ev.inicio.substr(0, 10) : jan.sel
        titulo: (ev ? qsTr("Editar compromisso · ") : qsTr("Novo compromisso · ")) + jan.ddmm(dia)
        texto: qsTr("Escreva o que vai acontecer e, se quiser, a hora.")
        confirmar: ev ? qsTr("Salvar") : qsTr("Marcar")
        onAbertoChanged: if (aberto) { oque.texto = ""; horaNovo.texto = ""; fimNovo.texto = ""; localNovo.texto = ""
                                       repNovo.atual = 0; avisoNovo.atual = 0; modeloNovo.atual = 0; oque.entrada.forceActiveFocus() }
        Escolha { id: modeloNovo; visible: !novo.ev; opcoes: jan.modelos.map(x => x.nome); onEscolhido: (i) => jan.usarModelo(i) }
        // ao editar dá para levar o compromisso para outro dia (dd/mm ou dd/mm/aaaa)
        Campo { id: diaNovo; visible: !!novo.ev; width: parent.width; dica: qsTr("Dia (ex.: 15/12)") }
        Campo { id: oque; width: parent.width; dica: qsTr("O que vai acontecer?"); onConfirmado: horaNovo.entrada.forceActiveFocus() }
        Campo { id: horaNovo; width: parent.width; dica: qsTr("Hora (ex.: 15:00) — vazio = o dia todo") }
        Campo { id: fimNovo; width: parent.width; dica: qsTr("Até que horas? (ex.: 16:30) — vazio = 1 hora") }
        Campo { id: localNovo; width: parent.width; dica: qsTr("Local (opcional)") }
        Row {
            spacing: 8
            Escolha { id: repNovo; opcoes: jan.repeticoes.map(x => x[1]) }
            Escolha { id: avisoNovo; opcoes: jan.avisos.map(x => x[1]) }
        }
        Text {
            readonly property var datas: jan.proximasDatas(novo.dia, jan.repeticoes[repNovo.atual][0], 4)
            visible: datas.length > 0
            width: parent.width
            text: qsTr("Próximas: %1…").arg(datas.join(", "))
            color: Tema.sub; font.pixelSize: 12; elide: Text.ElideRight
        }
        onAceito: {
            // as mesmas regras do 1.0: "15", "15:30", "15h30"; o que não for número vira o dia todo
            const titulo = oque.texto.trim() || "Compromisso"
            // "15:30" → [15, 30]; vazio → []; o que não for hora → null; fora de 00:00–23:59 → "ruim"
            function lerHora(t) {
                const h = t.trim().split("h").join(":")
                if (!h) return []
                const i = h.indexOf(":")
                const a = i < 0 ? h : h.substr(0, i), b = i < 0 ? "" : h.substr(i + 1)
                const inteiro = /^\s*[+-]?\d+\s*$/
                if (!(inteiro.test(a) && (!b || inteiro.test(b)))) return null
                const hh = parseInt(a), mm = b ? parseInt(b) : 0
                // "99:99", "25h" ou "-3" não viram outra hora: recusa e avisa
                return hh < 0 || hh > 23 || mm < 0 || mm > 59 ? "ruim" : [hh, mm]
            }
            const h = lerHora(horaNovo.texto)
            if (h === "ruim") { jan.avisar(qsTr("Hora inválida. Use de 00:00 a 23:59.")); return }
            const diaTodo = !h || !h.length
            let dia = novo.dia
            if (novo.ev) {
                const m = /^\s*(\d{1,2})\/(\d{1,2})(?:\/(\d{4}))?\s*$/.exec(diaNovo.texto)
                const d = m ? new Date(m[3] ? +m[3] : +novo.dia.substr(0, 4), +m[2] - 1, +m[1], 12) : null
                if (!d || d.getDate() !== +m[1] || d.getMonth() !== +m[2] - 1) { jan.avisar(qsTr("Dia inválido. Use dd/mm ou dd/mm/aaaa.")); return }
                dia = jan.iso(d)
            }
            const inicio = dia + "T" + (diaTodo ? "00:00" : jan.dois(h[0]) + ":" + jan.dois(h[1])) + ":00"
            let fim = null
            if (!diaTodo) {
                const f = lerHora(fimNovo.texto)
                if (f === "ruim" || f === null) { jan.avisar(qsTr("Hora do fim inválida. Use de 00:00 a 23:59.")); return }
                if (f.length) {
                    fim = dia + "T" + jan.dois(f[0]) + ":" + jan.dois(f[1]) + ":00"
                    if (fim <= inicio) { jan.avisar(qsTr("O fim precisa ser depois do começo.")); return }
                }
            }
            const extra = { fim: fim, local: localNovo.texto.trim(), repetir: jan.repeticoes[repNovo.atual][0],
                            aviso: jan.avisos[avisoNovo.atual][0] < 0 ? null : jan.avisos[avisoNovo.atual][0] }
            if (novo.ev) {
                Motor.pedir("editar", Object.assign({ ev: novo.ev, titulo: titulo, inicio: inicio, dia_todo: diaTodo }, extra), (r) => {
                    jan.avisar(r.ok ? qsTr("Compromisso salvo.") : qsTr("Não deu para salvar o compromisso.")); if (r.ok) jan.atualizar()
                })
                return
            }
            jan.criar(titulo, inicio, diaTodo, (ok) => {
                if (ok) { jan.avisar(qsTr("Compromisso marcado.")); jan.atualizar() }
                else jan.avisar(qsTr("Não deu para salvar o compromisso."))
            }, extra)
        }
    }
    Dialogo {
        id: apagarDlg
        property var ev: null
        titulo: qsTr("Apagar este compromisso?"); confirmar: qsTr("Apagar")
        onAceito: {
            const ev = apagarDlg.ev
            Motor.pedir("apagar", { ev: ev }, (r) => { if (r.ok) { jan.avisar(qsTr("Apagado.")); jan.atualizar() } })
        }
    }
    Dialogo {
        id: irynDlg
        titulo: qsTr("Marcar este compromisso?"); confirmar: qsTr("Marcar")
        onAceito: {
            const r = jan.pedidoIryn
            jan.criar(r.titulo, r.inicio, r.diaTodo, (ok) => {
                if (!ok) { jan.avisar(qsTr("Não deu para salvar o compromisso.")); return }
                jan.irynMarcou()
                jan.avisar(qsTr("Marcado: %1").arg(r.frase))
                jan.sel = r.inicio.substr(0, 10)
                jan.ano = +jan.sel.substr(0, 4); jan.mes = +jan.sel.substr(5, 2)
                jan.atualizar()
            })
        }
    }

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
    readonly property var tamanhosFotos: passosTamanhos("30-mes", () => { jan.ir("calendario"); jan.irPara(jan.somar(jan.hoje, 2)) })
        .concat([["40-agenda-compacta", () => jan.ir("agenda")], ["41-agenda-maximizada", () => jan.tamanho(3)],
                 ["42-ajustes-maximizada", () => jan.ir("ajustes")], ["43-ajustes-compacta", () => jan.tamanho(1)],
                 ["44-mes-normal", () => { jan.ir("calendario"); jan.tamanho(0) }]])
    function passosTamanhos(prefixo, antes) {
        return [["compacta", 1], ["media", 2], ["normal", 0], ["maximizada", 3], ["normal", 0], ["media", 2], ["compacta", 1]]
            .map((c, k) => [prefixo + "-" + (k + 1) + "-" + c[0], () => { if (k === 0 && antes) antes(); jan.tamanho(c[1]) }])
    }
    // ensaio: LAVYN_CALENDARIO_PRINTS=pasta fotografa as páginas, os diálogos e a janela estreita, e sai
    readonly property string pastaFotos: Ponte.ambiente("LAVYN_CALENDARIO_PRINTS")
    Timer {
        property int passo: 0
        readonly property var roteiro: ["calendario", "agenda", "contatos", "anotacoes", "feriados", "tempo", "ajustes",
                                        "lado", "novo", "iryn", "estreita", "estreitaLado",
                                        // as gravações de verdade (eventos.json, anotacoes.json, calendario.json, cidade)
                                        "marcado", "irynMarcado", "apagado", "nota", "estadoTrocado", "cidadeEscolhida",
                                        // a Agenda de novo, por último (com o dia cheio, se a casa de ensaio tiver compromissos de hoje)
                                        "agendaHoje"]
        running: !!jan.pastaFotos && jan.visible
        interval: 2500; repeat: true
        onTriggered: {
            if (passo > 0 && passo <= roteiro.length) Ponte.foto(jan, jan.pastaFotos + "/" + jan.dois(passo) + "-" + roteiro[passo - 1] + ".png")
            if (passo >= roteiro.length) {
                // depois: os tamanhos da janela com o mês aberto e um dia escolhido
                const k = passo - roteiro.length
                if (k > 0) Ponte.foto(jan, jan.pastaFotos + "/" + jan.tamanhosFotos[k - 1][0] + ".png")
                if (k >= jan.tamanhosFotos.length) { Qt.quit(); return }
                jan.tamanhosFotos[k][1]()
                passo++; return
            }
            const r = roteiro[passo]
            novo.fechar(); irynDlg.fechar()
            if (r === "novo") { jan.ir("calendario"); jan.novoEvento(); oque.texto = "Aula de violão"; horaNovo.texto = "18:30" }
            else if (r === "iryn") jan.pedirIryn("marca dentista sexta às 15h")
            else if (r === "lado") { jan.ir("calendario"); jan.rolarLado() }
            else if (r === "estreita") { jan.width = 460; jan.height = 760 }
            else if (r === "estreitaLado") jan.rolarLado()
            else if (r === "marcado") { jan.width = 1180; jan.height = 780; jan.ir("calendario"); novo.abrir()
                                        oque.texto = "Aula de violão"; horaNovo.texto = "18h30"; novo.aceito(); novo.fechar() }
            else if (r === "irynMarcado") { jan.pedirIryn("marca dentista sexta às 15h"); irynDlg.aceito(); irynDlg.fechar() }
            else if (r === "apagado") { jan.irPara(jan.hoje); const l = jan.eventos[jan.hoje] || []
                                        const e = l.find(x => x.titulo === "Reunião da escola")
                                        if (e) { jan.apagar(e); apagarDlg.aceito(); apagarDlg.fechar() } }
            else if (r === "nota") { Dados.gravarNota(jan.somar(jan.hoje, 1), "Separar a roupa da viagem."); jan.ir("anotacoes") }
            else if (r === "estadoTrocado") { Dados.uf = "BA"; jan.ir("feriados") }
            // (no modo foto o motor não grava compromissos; quem fotografa pode semear o eventos.json da casa de ensaio)
            else if (r === "agendaHoje") jan.ir("agenda")
            else if (r === "cidadeEscolhida") Motor.pedir("procurar", { termo: "Maceió" }, (x) => {
                if ((x.lugares || []).length) jan.escolheuCidade(x.lugares[0]) })
            else jan.ir(r)
            passo++
        }
    }
}
