// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O Relógio: o botão + (novo alarme) e as 8 páginas na lateral; a página aberta no resto da janela
Janela {
    id: jan
    nome: "Relógio"
    // as páginas na BarraLateral do molde (nome + dica); Ações, Foco e Sono ficam no Avançado
    readonly property var paginas: [
        { chave: "agora", icone: "lavyn-relogio-symbolic", nome: qsTr("Agora"), dica: qsTr("Hora atual, alarme e mundo"), cor: "azul", arq: "Agora.qml" },
        { chave: "alarmes", icone: "lavyn-alarme-symbolic", nome: qsTr("Alarmes"), dica: qsTr("Tocam com o Relógio fechado"), cor: "laranja", arq: "Alarmes.qml" },
        { chave: "mundo", icone: "lavyn-mundo-symbolic", nome: qsTr("Mundo"), dica: qsTr("A hora em outras cidades"), cor: "verde", arq: "Mundo.qml" },
        { chave: "timer", icone: "lavyn-ampulheta-symbolic", nome: qsTr("Timer"), dica: qsTr("Vários ao mesmo tempo"), cor: "ciano", arq: "Timer.qml" },
        { chave: "cronometro", icone: "lavyn-cronometro-symbolic", nome: qsTr("Cronômetro"), dica: qsTr("Com voltas"), cor: "lilas", arq: "Cronometro.qml" },
        { chave: "acoes", icone: "lavyn-acoes-symbolic", nome: qsTr("Ações"), dica: qsTr("Desligar ou abrir num horário"), cor: "amarelo", arq: "Acoes.qml", avancado: true },
        { chave: "foco", icone: "lavyn-foco-symbolic", nome: qsTr("Foco"), dica: qsTr("Ciclos de concentração"), cor: "vermelho", arq: "Foco.qml", avancado: true },
        { chave: "sono", icone: "lavyn-sono-symbolic", nome: qsTr("Sono"), dica: qsTr("Hora de dormir e acordar"), cor: "lilas", arq: "Sono.qml", avancado: true }]
    readonly property var visiveis: paginas.filter(p => avancado || !p.avancado)
    // voltando ao Normal numa página do Avançado: volta para o Agora
    onAvancadoChanged: if (!avancado && paginas.find(p => p.chave === atual).avancado) atual = "agora"
    property string atual: "agora"
    function ir(chave) {
        const p = paginas.find(x => x.chave === chave)
        if (!p) return
        if (p.avancado) avancado = true             // a Iryn ou um atalho levando a Ações/Foco/Sono abre o Avançado
        atual = chave
    }
    readonly property bool _emEntrada: {
        const f = jan.activeFocusItem
        const digitando = !!(f && (f.cursorVisible !== undefined || f.echoMode !== undefined))
        return digitando || novoAlarme.aberto || dlgRenomearTimer.aberto || menuCtx.aberto
    }
    property var _ctxAcao: null
    function abrirMenuAlarme(origem, px, py, al) {
        if (!al) return
        _ctxAcao = (c) => {
            if (c === "editar") editarAlarme(al)
            else if (c === "alternar") Dados.ligar("alarmes", al.id, !al.ativo)
            else if (c === "duplicar") {
                Dados.novoAlarme(al.hora, al.nome ? al.nome + qsTr(" (cópia)") : qsTr("Alarme (cópia)"),
                                 al.dias || [], al.som || "", al.soneca || 10)
                jan.avisar(qsTr("Alarme duplicado."))
            } else if (c === "apagar") Dados.apagar("alarmes", al.id)
        }
        menuCtx.opcoes = [
            { icone: "document-edit-symbolic", texto: qsTr("Editar"), chave: "editar" },
            { icone: al.ativo ? "media-playback-pause-symbolic" : "media-playback-start-symbolic",
              texto: al.ativo ? qsTr("Desligar") : qsTr("Ligar"), chave: "alternar" },
            { icone: "edit-copy-symbolic", texto: qsTr("Duplicar"), chave: "duplicar" },
            { icone: "user-trash-symbolic", texto: qsTr("Apagar"), chave: "apagar", perigo: true }
        ]
        menuCtx.abrirEm(origem, px, py)
    }
    function abrirMenuTimer(origem, px, py, tm) {
        if (!tm) return
        _ctxAcao = (c) => {
            if (c === "alternar") Dados.pausarTimer(tm.id)
            else if (c === "maisMin") Dados.maisMinuto(tm.id)
            else if (c === "renomear") {
                dlgRenomearTimer.timerId = tm.id
                nomeTimerCampo.texto = tm.nome || ""
                dlgRenomearTimer.abrir()
                nomeTimerCampo.entrada.forceActiveFocus()
                nomeTimerCampo.entrada.selectAll()
            } else if (c === "duplicar") {
                Dados.novoTimer(tm.nome || "", tm.total || 60)
                jan.avisar(qsTr("Timer duplicado."))
            } else if (c === "apagar") Dados.apagar("timers", tm.id)
        }
        menuCtx.opcoes = [
            { icone: tm.estado === "rodando" ? "media-playback-pause-symbolic" : "media-playback-start-symbolic",
              texto: tm.estado === "rodando" ? qsTr("Pausar") : qsTr("Continuar"), atalho: "Espaço", chave: "alternar" },
            { icone: "list-add-symbolic", texto: qsTr("+1 minuto"), chave: "maisMin" },
            { icone: "document-edit-symbolic", texto: qsTr("Renomear"), chave: "renomear" },
            { icone: "edit-copy-symbolic", texto: qsTr("Duplicar"), chave: "duplicar" },
            { icone: "user-trash-symbolic", texto: qsTr("Apagar"), chave: "apagar", perigo: true }
        ]
        menuCtx.abrirEm(origem, px, py)
    }
    function abrirMenuCidade(origem, px, py, cid, idx) {
        if (!cid) return
        _ctxAcao = (c) => {
            if (c === "fixar") { Dados.fixarCidade(cid.nome); jan.avisar(qsTr("%1 fixada como principal.").arg(cid.nome)) }
            else if (c === "apagar") Dados.tirarCidade(cid.nome)
        }
        menuCtx.opcoes = [
            { icone: "view-pin-symbolic", texto: qsTr("Fixar como principal"), chave: "fixar", habilitado: idx > 0 },
            { icone: "user-trash-symbolic", texto: qsTr("Apagar"), chave: "apagar", perigo: true }
        ]
        menuCtx.abrirEm(origem, px, py)
    }
    function focarBuscaMundo() {
        ir("mundo")
        Qt.callLater(() => {
            const idx = paginas.findIndex(p => p.chave === "mundo")
            if (idx >= 0) {
                const ldr = carregadores.itemAt(idx)
                if (ldr && ldr.item && ldr.item.focarBusca) ldr.item.focarBusca()
            }
        })
    }
    // o relógio de cada segundo só anda com a janela à vista
    Binding { target: Dados; property: "vivo"; value: jan.visible && jan.visibility !== Window.Minimized }

    Item {
        anchors.fill: parent
        Shortcut { sequence: "Ctrl+N"; enabled: !novoAlarme.aberto && !dlgRenomearTimer.aberto; onActivated: novoAlarme.abrir() }
        Shortcut { sequence: "Ctrl+F"; enabled: !novoAlarme.aberto && !dlgRenomearTimer.aberto; onActivated: jan.focarBuscaMundo() }
        Shortcut { sequence: "Ctrl+1"; onActivated: jan.ir(jan.paginas[0].chave) }
        Shortcut { sequence: "Ctrl+2"; onActivated: jan.ir(jan.paginas[1].chave) }
        Shortcut { sequence: "Ctrl+3"; onActivated: jan.ir(jan.paginas[2].chave) }
        Shortcut { sequence: "Ctrl+4"; onActivated: jan.ir(jan.paginas[3].chave) }
        Shortcut { sequence: "Ctrl+5"; onActivated: jan.ir(jan.paginas[4].chave) }
        Shortcut { sequence: "Ctrl+6"; onActivated: jan.ir(jan.paginas[5].chave) }
        Shortcut { sequence: "Ctrl+7"; onActivated: jan.ir(jan.paginas[6].chave) }
        Shortcut { sequence: "Ctrl+8"; onActivated: jan.ir(jan.paginas[7].chave) }
        Shortcut {
            sequence: "Space"
            enabled: !jan._emEntrada && (jan.atual === "cronometro" || jan.atual === "timer" || jan.atual === "foco")
            onActivated: {
                if (jan.atual === "cronometro") Dados.cronometro("alternar")
                else if (jan.atual === "foco") Dados.foco(!Dados.d.foco.fase)
                else if (jan.atual === "timer") {
                    const ts = Dados.d.timers || []
                    const alvo = ts.find(t => t.estado === "rodando") || ts[0]
                    if (alvo) Dados.pausarTimer(alvo.id)
                }
            }
        }
        Shortcut { sequence: "V"; enabled: !jan._emEntrada && jan.atual === "cronometro" && typeof Dados.d.cronometro.inicio === "number"; onActivated: Dados.cronometro("volta") }
        Shortcut { sequence: "R"; enabled: !jan._emEntrada && jan.atual === "cronometro"; onActivated: Dados.cronometro("zerar") }
        // a BarraLateral do molde (Configurações C): nome + dica, anel aceso na escolhida; o "Novo alarme" em cima
        BarraLateral {
            id: trilho
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            itens: jan.visiveis
            atual: jan.atual
            onEscolhido: (c) => jan.ir(c)
            // 16/12 (criador aprovou): o "Novo alarme" virou o botão que vira menu, embaixo à direita (mesmo número de botões)
        }
        // cada página nasce na primeira visita e fica em folha contida (M3 Desktop)
        Rectangle {
            id: palco
            anchors { left: trilho.right; right: parent.right; top: parent.top; bottom: parent.bottom
                      topMargin: 4; rightMargin: 8; bottomMargin: 8 }
            radius: 24; color: Kit.fundo
            border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.07)
            clip: true
            // botão que vira menu do M3 Expressive: Alarme (o principal, mais perto do botão), Timer e Cidade
            BotaoMenuFlutuante {
                anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
                itens: [{ texto: qsTr("Cidade"), icone: "lavyn-mundo-symbolic" },
                        { texto: qsTr("Timer"), icone: "lavyn-ampulheta-symbolic" },
                        { texto: qsTr("Alarme"), icone: "lavyn-alarme-symbolic" }]
                onEscolhido: (i) => i === 2 ? novoAlarme.abrir() : i === 1 ? jan.ir("timer") : jan.focarBuscaMundo()
                Accessible.role: Accessible.Button; Accessible.name: qsTr("Novo")
            }
            Repeater {
                id: carregadores
                model: jan.paginas
                Loader {
                    required property var modelData
                    anchors.fill: parent
                    readonly property bool minha: jan.atual === modelData.chave
                    active: minha || item !== null
                    source: modelData.arq
                    opacity: minha ? 1 : 0
                    visible: opacity > 0.01
                    enabled: minha
                    Behavior on opacity { OpacityAnimator { duration: Curvas.tPadrao } }
                    transform: Translate { y: minha ? 0 : 12
                        Behavior on y { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando)); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } } }
                }
            }
        }
        MenuContexto {
            id: menuCtx
            onEscolhido: (c) => { if (jan._ctxAcao) jan._ctxAcao(c) }
        }
    }
    Dialogo {
        id: dlgRenomearTimer
        property string timerId: ""
        titulo: qsTr("Renomear timer")
        texto: qsTr("Escolha um nome para identificar este timer.")
        confirmar: qsTr("Salvar")
        Campo { id: nomeTimerCampo; width: parent.width; dica: qsTr("Nome do timer"); onConfirmado: dlgRenomearTimer.aceito() }
        onAceito: {
            if (timerId) Dados.renomearTimer(timerId, nomeTimerCampo.texto)
        }
    }
    // novo alarme ou, com editarId, editar um que já existe (mesmo diálogo)
    readonly property var sonecas: [5, 10, 15, 20, 30]
    function editarAlarme(al) {
        novoAlarme.editarId = al.id
        novoAlarme.abrir()
        hora.texto = al.hora; nomeAl.texto = al.nome || ""; dias.marcados = (al.dias || []).slice()
        somAl.atual = Math.max(0, novoAlarme.listaSons.findIndex(x => x.id === (al.som || "")))
        sonecaAl.atual = Math.max(0, sonecas.indexOf(al.soneca || 10))
        acordarAl.ligado = !!al.acordar
    }
    Dialogo {
        id: novoAlarme
        property string editarId: ""
        property var listaSons: Dados.sons()
        property bool podeAcordar: Dados.podeAcordar()
        titulo: editarId ? qsTr("Editar alarme") : qsTr("Novo alarme"); texto: qsTr("Escolha a hora, o nome, os dias e o som."); confirmar: qsTr("Salvar")
        fecharAoAceitar: false
        onAbertoChanged: if (aberto) { listaSons = Dados.sons(); hora.texto = "07:00"; nomeAl.texto = ""; dias.marcados = []
                                       somAl.atual = 0; sonecaAl.atual = 1; acordarAl.ligado = false; podeAcordar = Dados.podeAcordar() }
                         else editarId = ""
        Campo { id: hora; width: 140; tamLetra: 28; dica: qsTr("HH:MM") }
        Campo { id: nomeAl; width: parent.width; dica: qsTr("Nome (ex.: Acordar, Remédio)") }
        Texto { width: parent.width; papel: "legenda"; text: qsTr("Repetir (sem marcar = só uma vez):") }
        Dias { id: dias }
        Row {
            spacing: 8
            Escolha { id: somAl; opcoes: novoAlarme.listaSons.map(x => x.nome) }
            Escolha { id: sonecaAl; opcoes: jan.sonecas.map(m => qsTr("Soneca de %1 min").arg(m)) }
        }
        // liga o computador da suspensão um minuto antes; sem a permissão instalada, o interruptor fica apagado e o aviso explica
        ListaGrupo {
            width: parent.width
            ItemLista { icone: "system-shutdown-symbolic"; titulo: qsTr("Acordar o computador"); clicavel: false
                        detalhe: novoAlarme.podeAcordar ? qsTr("Liga o computador da suspensão um minuto antes do alarme.")
                                                    : qsTr("Falta instalar a permissão uma vez: rode “sudo bash ferramentas/alarme-acordar-com-senha.sh”. Desligado da tomada ou desligado de vez, o computador não acorda.")
                        Interruptor { id: acordarAl; enabled: novoAlarme.podeAcordar; opacity: enabled ? 1 : 0.4 } }
        }
        onAceito: {
            const som = (novoAlarme.listaSons[somAl.atual] || { id: "" }).id
            const h = editarId ? Dados.editarAlarme(editarId, hora.texto, nomeAl.texto, dias.marcados, som, jan.sonecas[sonecaAl.atual])
                               : Dados.novoAlarme(hora.texto, nomeAl.texto, dias.marcados, som, jan.sonecas[sonecaAl.atual])
            if (!h) { jan.avisar(qsTr("Hora inválida. Use o formato 07:30.")); return }
            const al = editarId ? Dados.alarme(editarId) : Dados.d.alarmes.filter(x => x.hora === h).pop()   // o novo é o último com essa hora
            if (al && al.id && novoAlarme.podeAcordar) Dados.acordar(al.id, acordarAl.ligado)
            const editado = !!editarId
            fechar()
            jan.avisar(editado ? qsTr("Alarme salvo para %1.").arg(h) : qsTr("Alarme às %1 ligado.").arg(h))
            jan.ir("alarmes")
        }
    }
    readonly property alias dialogoNovoAlarme: novoAlarme

    // ensaio: LAVYN_RELOGIO_PRINTS=pasta fotografa as páginas e sai
    readonly property string pastaFotos: Ponte.ambiente("LAVYN_RELOGIO_PRINTS")
    readonly property var extras: [
        ["20-novo-alarme", () => { novoAlarme.abrir(); hora.texto = "06:45"; nomeAl.texto = "Remédio"; dias.marcados = [0, 2, 4] }],
        ["21-alarme-salvo", () => { novoAlarme.aceito() }],
        ["22-timer-rodando", () => { Dados.novoTimer("Ovo", 300); Dados.novoTimer("Chá", 180); jan.ir("timer") }],
        ["23-cronometro-pausado", () => { Dados.cronometro("zerar"); Dados.cronometro("alternar"); Dados.cronometro("volta"); jan.ir("cronometro") }],
        ["24-cronometro-parado", () => { Dados.cronometro("alternar") }],
        ["25-foco-rodando", () => { Dados.focoAjuste("foco_min", 30); Dados.foco(true); jan.ir("foco") }],
        ["26-iryn", () => { Dados.foco(false); Dados.fazer(Dados.entender("me lembre de beber água em 20 minutos")); jan.ir("acoes") }],
        ["27-agora", () => { jan.ir("agora") }]
        // revisão dos tamanhos (02/12): ida e volta pelos tamanhos da setinha, com a mesma página aberta
        ].concat(jan.passosTamanhos("30-alarmes", () => jan.ir("alarmes")), jan.passosTamanhos("40-timer", () => jan.ir("timer")),
                 jan.passosTamanhos("45-agora", () => jan.ir("agora")),
                 [["50-sono-compacta", () => jan.ir("sono")], ["51-acoes-compacta", () => jan.ir("acoes")],
                  ["52-mundo-maximizada", () => { jan.ir("mundo"); jan.tamanho(3) }], ["53-foco-maximizada", () => jan.ir("foco")],
                  ["54-agora-normal", () => { jan.ir("agora"); jan.tamanho(0) }]])
    // os tamanhos da setinha do título (0 Normal, 1 Compacta, 2 Média, 3 Maximizada), como a Janela da base faz
    function tamanho(i) {
        // sem tela de verdade (offscreen) a "tela" tem 800 × 600 e a maximizada fica presa nela: nas fotos, a
        // maximizada é uma janela de 1920 × 1080 (o tamanho de uma tela Full HD)
        if (i === 3) { jan.showNormal(); jan.width = 1920; jan.height = 1080; return }
        jan.showNormal()
        const t = [[jan.larguraNormal, jan.alturaNormal], [460, 720], [840, 640]][i]
        jan.width = t[0]; jan.height = t[1]
    }
    // compacta → média → normal → maximizada → normal → média → compacta, uma foto em cada passo
    function passosTamanhos(prefixo, antes) {
        return [["compacta", 1], ["media", 2], ["normal", 0], ["maximizada", 3], ["normal", 0], ["media", 2], ["compacta", 1]]
            .map((c, k) => [prefixo + "-" + (k + 1) + "-" + c[0], () => { if (k === 0 && antes) antes(); jan.tamanho(c[1]) }])
    }
    Timer {
        property int passo: 0
        running: !!jan.pastaFotos && jan.visible
        interval: 1500; repeat: true
        onTriggered: {
            if (passo > 0 && passo <= jan.paginas.length) Ponte.foto(jan, jan.pastaFotos + "/" + String(passo).padStart(2, "0") + "-" + jan.paginas[passo - 1].chave + ".png")
            if (passo >= jan.paginas.length) {
                // depois das páginas: as funções de verdade, gravando no relogio.json da casa de ensaio
                const k = passo - jan.paginas.length
                if (k > 0) Ponte.foto(jan, jan.pastaFotos + "/" + extras[k - 1][0] + ".png")
                if (k >= extras.length) { Qt.quit(); return }
                extras[k][1]()
                passo++
                return
            }
            jan.ir(jan.paginas[passo].chave)
            passo++
        }
    }
}
