// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Rolagem {
    id: pag
    readonly property var tipos: [["abrir", "Abrir programa", "system-run-symbolic"], ["desligar", "Desligar o computador", "system-shutdown-symbolic"],
        ["reiniciar", "Reiniciar o computador", "system-reboot-symbolic"], ["suspender", "Suspender o computador", "lavyn-sono-symbolic"],
        ["avisar", "Avisar", "lavyn-alarme-symbolic"]]
    function icone(t) { const x = tipos.find(y => y[0] === t); return x ? x[2] : "system-run-symbolic" }
    function assuntoDe(t) { return ({ abrir: "azul", desligar: "vermelho", reiniciar: "laranja", suspender: "lilas", avisar: "amarelo" })[t] || "azul" }
    coluna.spacing: 24
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Ações"); sub: qsTr("O computador faz sozinho num horário ou depois de uma contagem. Antes de desligar, reiniciar ou suspender, ele avisa 30 segundos antes.") }
    Flow {
        width: parent.width; spacing: 8
        Repeater {
            model: pag.tipos
            Botao { required property var modelData; texto: modelData[1]; icone: modelData[2]; onClicado: nova.pedir(modelData[0], modelData[1]) }
        }
    }
    // lista agrupada (Material 3 Expressive): o ícone no tom neutro do tema (sem carnaval)
    ListaGrupo {
        visible: Dados.d.acoes.length > 0
        Repeater {
            model: Dados.d.acoes
            ItemLista {
                required property var modelData
                icone: pag.icone(modelData.tipo); assunto: pag.assuntoDe(modelData.tipo); clicavel: false
                titulo: { Dados.tique; return Dados.textoAcao(modelData) }
                Row {
                    spacing: 8
                    Interruptor { anchors.verticalCenter: parent.verticalCenter; controlado: true; ligado: !!modelData.ativo
                                  onMudou: (v) => Dados.ligar("acoes", modelData.id, v) }
                    Botao { anchors.verticalCenter: parent.verticalCenter; tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Apagar")
                            onClicado: Dados.apagar("acoes", modelData.id) }
                }
            }
        }
    }
    Vazio {
        visible: !Dados.d.acoes.length
        width: parent.width
        simbolo: "lavyn-acoes-symbolic"; cor: "amarelo"
        titulo: qsTr("Nenhuma ação ainda")
        texto: qsTr("Escolha uma acima ou peça à Iryn: “desliga o PC em 1 hora”.")
    }
    Iryn {}
    Dialogo {
        id: nova
        parent: pag.Window.window ? pag.Window.window.contentItem : pag
        property string tipo
        function pedir(t, nome) { tipo = t; titulo = nome; modo.atual = 0; minutos.valor = 60; hora.texto = "23:00"; dias.marcados = []; aviso.texto = ""; abrir() }
        texto: qsTr("Quando o computador deve fazer isso?"); confirmar: qsTr("Marcar")
        fecharAoAceitar: false
        Escolha { id: app; visible: nova.tipo === "abrir"; width: parent.width; opcoes: nova.tipo === "abrir" ? Dados.apps().map(a => a.nome) : [] }
        Campo { id: aviso; visible: nova.tipo === "avisar"; width: parent.width; dica: qsTr("O que avisar? (ex.: Hora do remédio)") }
        Escolha { id: modo; opcoes: [qsTr("Depois de uma contagem"), qsTr("Num horário")] }
        Numero { id: minutos; visible: modo.atual === 0; maximo: 1440; unidade: "minutos" }
        Campo { id: hora; visible: modo.atual === 1; width: 140; tamLetra: 28; dica: qsTr("HH:MM") }
        Dias { id: dias; visible: modo.atual === 1 }
        onAceito: {
            const a = { tipo: tipo, alvo: "", modo: modo.atual === 0 ? "contagem" : "horario", minutos: minutos.valor, hora: hora.texto, dias: dias.marcados }
            if (tipo === "abrir") a.alvo = Dados.apps()[app.atual].id
            else if (tipo === "avisar") a.alvo = aviso.texto.trim()
            const t = Dados.novaAcao(a)
            const j = pag.Window.window
            if (!t) { j.avisar(qsTr("Hora inválida. Use o formato 23:00.")); return }
            fechar()
            j.avisar(qsTr("Ação marcada: %1").arg(t))
        }
    }
}
