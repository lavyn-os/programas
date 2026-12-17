// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Viagens: o "Nova viagem" em destaque e as 5 páginas na navegação; tudo da viagem escolhida (sel)
Janela {
    id: jan
    nome: "Viagens"
    larguraNormal: 1120; alturaNormal: 760
    // MOLDE 08/12 (Configurações C) + opção A do criador: cada página com a cor do assunto e uma dica viva
    readonly property var paginas: [
        { chave: "inicio", icone: "airplane-mode-symbolic", nome: qsTr("Viagem"), arq: "Inicio.qml", cor: "azul",
          dica: tem ? v.destino : qsTr("A próxima viagem") },
        { chave: "roteiro", icone: "x-office-calendar-symbolic", nome: qsTr("Roteiro"), arq: "Roteiro.qml", cor: "verde",
          dica: (n => n ? (n === 1 ? qsTr("1 atividade") : qsTr("%1 atividades").arg(n)) : qsTr("O que fazer em cada dia"))((v.roteiro || []).length) },
        { chave: "malas", icone: "object-select-symbolic", nome: qsTr("Malas"), arq: "Malas.qml", cor: "laranja",
          dica: (m => m.total ? qsTr("%1 de %2 prontos").arg(m.feitas).arg(m.total) : qsTr("O que levar"))(tem ? Viagens.malasFeitas(sel) : { feitas: 0, total: 0 }) },
        { chave: "documentos", icone: "x-office-document-symbolic", nome: qsTr("Reservas"), arq: "Documentos.qml", cor: "ciano",
          dica: (n => n ? (n === 1 ? qsTr("1 anotada") : qsTr("%1 anotadas").arg(n)) : qsTr("Voo, hotel e documentos"))((v.docs || []).length) },
        { chave: "orcamento", icone: "lavyn-carteira-cartao-symbolic", nome: qsTr("Orçamento"), arq: "Orcamento.qml", cor: "lilas",
          dica: tem ? Viagens.dinheiro(Viagens.gasto(sel)) + (v.orcamento > 0 ? " / " + Viagens.dinheiro(v.orcamento) : "") : qsTr("Quanto ainda cabe") }]
    readonly property var paginaAtual: paginas.find(x => x.chave === atual) || paginas[0]
    property string atual: "inicio"
    function ir(chave) { if (paginas.find(x => x.chave === chave)) atual = chave }
    // a viagem escolhida: a mais próxima se nenhuma (ou se a escolhida foi apagada)
    property string sel: ""
    readonly property var v: { Viagens.lista; return sel ? Viagens.viagem(sel) : ({}) }
    readonly property bool tem: !!v.id
    function conferir() {
        const l = Viagens.lista
        if (!l.find(x => x.id === sel)) sel = l.length ? l[0].id : ""
    }
    Connections { target: Viagens; function onMudou() { jan.conferir() }
                  function onClimaFalhou(m) { jan.avisar(m) } }
    Component.onCompleted: conferir()
    onSelChanged: if (sel && !pastaFotos) Viagens.buscarClima(sel)
    function escolher(id) { sel = id; ir("inicio") }

    Item {
        anchors.fill: parent
        BarraLateral {
            id: trilho
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            itens: jan.paginas
            atual: jan.atual
            onEscolhido: (c) => jan.ir(c)
            Botao { tipo: "cheio"; icone: "list-add-symbolic"; texto: trilho.estreita ? "" : qsTr("Nova viagem")
                    dica: qsTr("Nova viagem"); onClicado: dialogo.abrirNova() }
        }
        Rectangle {
            id: palco
            anchors { left: trilho.right; right: parent.right; top: parent.top; bottom: parent.bottom
                      leftMargin: 4; rightMargin: 8; topMargin: 4; bottomMargin: 8 }
            radius: 24
            color: Kit.fundo
            border.width: 1
            border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.07)
            clip: true
            Repeater {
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
                    Behavior on opacity { OpacityAnimator { duration: Kit.tDesktopCurto } }
                    transform: Translate { y: minha ? 0 : 12
                        Behavior on y { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando)); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } } }
                }
            }
        }
    }
    // nova viagem ou editar a escolhida (o mesmo diálogo)
    Dialogo {
        id: dialogo
        property string editando: ""
        function abrirNova() { editando = ""; titulo = "Nova viagem"; confirmar = "Criar"; destino.texto = ""; ida.texto = ""; volta.texto = ""; abrir() }
        function abrirEditar() {
            editando = jan.sel; titulo = "Editar viagem"; confirmar = "Salvar"
            destino.texto = jan.v.destino; ida.texto = Qt.formatDate(new Date(jan.v.inicio + "T12:00"), "dd/MM/yyyy")
            volta.texto = Qt.formatDate(new Date(jan.v.fim + "T12:00"), "dd/MM/yyyy"); abrir()
        }
        texto: qsTr("Para onde e quando? As datas no formato 12/01/2027.")
        fecharAoAceitar: false
        podeConfirmar: destino.texto.trim() !== "" && ida.texto.trim() !== "" && volta.texto.trim() !== ""
        // o destino tem até 120 letras: o campo para no limite e avisa perto dele
        Campo { id: destino; width: parent.width; dica: qsTr("Destino (ex.: Lisboa, Portugal)"); entrada.maximumLength: 120 }
        Texto { visible: destino.texto.length >= 100; width: parent.width; leftPadding: 4; papel: "legenda"
                text: destino.texto.length >= 120 ? qsTr("Chegou ao limite de 120 letras.") : qsTr("%1 de 120 letras").arg(destino.texto.length) }
        Row {
            width: parent.width; spacing: 8
            Campo { id: ida; width: (parent.width - 8) / 2; dica: qsTr("Ida (DD/MM/AAAA)") }
            Campo { id: volta; width: (parent.width - 8) / 2; dica: qsTr("Volta (DD/MM/AAAA)") }
        }
        onAceito: {
            const r = editando ? Viagens.editar(editando, destino.texto, ida.texto, volta.texto) : Viagens.nova(destino.texto, ida.texto, volta.texto)
            if (r.startsWith("!")) { jan.avisar(r.slice(1)); return }
            fechar()
            if (!editando) { jan.escolher(r); jan.avisar(qsTr("Viagem para %1 criada.").arg(destino.texto.trim())) }
        }
    }
    readonly property alias dialogoViagem: dialogo
    Dialogo {
        id: apagar
        titulo: qsTr("Apagar esta viagem?"); texto: qsTr("O roteiro, as malas, as reservas anotadas e os gastos dela somem do computador.")
        confirmar: qsTr("Apagar"); perigo: true
        onAceito: { const d = jan.v.destino; Viagens.apagar(jan.sel); jan.avisar(qsTr("Viagem para %1 apagada.").arg(d)) }
    }
    function pedirApagar() { apagar.abrir() }

    // ensaio: LAVYN_VIAGENS_PRINTS=pasta fotografa as páginas (normal e compacta) e sai
    readonly property string pastaFotos: Ponte.ambiente("LAVYN_VIAGENS_PRINTS")
    function tamanho(i) {
        if (i === 3) { jan.showNormal(); jan.width = 1920; jan.height = 1080; return }
        jan.showNormal()
        const t = [[jan.larguraNormal, jan.alturaNormal], [460, 760], [840, 680]][i]
        jan.width = t[0]; jan.height = t[1]
    }
    readonly property var passos: {
        const r = []
        for (const t of [[0, "normal"], [1, "compacta"], [2, "media"]])
            for (const p of paginas) r.push([t[1] + "-" + p.chave, ((tt, pp) => () => { jan.tamanho(tt); jan.ir(pp) })(t[0], p.chave)])
        r.push(["maximizada-inicio", () => { jan.tamanho(3); jan.ir("inicio") }])
        r.push(["normal-avancado", () => { jan.tamanho(0); jan.ir("inicio"); jan.avancado = true }])
        r.push(["normal-nova-viagem", () => { jan.avancado = false; jan.tamanho(0); dialogo.abrirNova(); destino.texto = "Gramado, RS"; ida.texto = "10/07/2027"; volta.texto = "14/07/2027" }])
        r.push(["normal-gramado", () => { dialogo.aceito() }])
        r.push(["compacta-gramado-malas", () => { jan.tamanho(1); jan.ir("malas") }])
        r.push(["normal-apagar", () => { jan.tamanho(0); jan.ir("inicio"); apagar.abrir() }])
        r.push(["normal-vazio", () => { apagar.aceito(); apagar.fechar(); Viagens.lista.map(x => x.id).forEach(i => Viagens.apagar(i)) }])
        r.push(["compacta-vazio", () => { jan.tamanho(1) }])
        r.push(["fim", () => {}])
        return r
    }
    Timer {
        property int passo: 0
        running: !!jan.pastaFotos && jan.visible
        interval: 1200; repeat: true
        onTriggered: {
            if (passo > 0) Ponte.foto(jan, jan.pastaFotos + "/" + String(passo).padStart(2, "0") + "-" + jan.passos[passo - 1][0] + ".png")
            if (passo >= jan.passos.length - 1) { Qt.quit(); return }
            jan.passos[passo][1]()
            passo++
        }
    }
}
