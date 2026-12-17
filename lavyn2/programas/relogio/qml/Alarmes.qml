// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Alarmes: a lista agrupada (Material 3 Expressive) com a hora grande, o nome e os dias, e o interruptor de cada um;
// sem alarmes, a ilustração. O "Novo alarme" é o botão de destaque da navegação.
Rolagem {
    id: pag
    readonly property var lista: Dados.d.alarmes.slice().sort((a, b) => a.hora < b.hora ? -1 : a.hora > b.hora ? 1 : 0)
    readonly property int ligados: lista.filter(a => a.ativo).length
    coluna.spacing: 24
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Alarmes"); sub: qsTr("Tocam mesmo com o Relógio fechado. O som vai subindo devagar.")
             resumo: pag.lista.length ? [pag.ligados === 1 ? qsTr("1 ligado") : qsTr("%1 ligados").arg(pag.ligados), qsTr("%1 no total").arg(pag.lista.length)] : [] }
    // a linha do tempo do molde (C): a hora grande, o nome e os dias; o próximo ligado pulsa. Avançado: a soneca e o som
    LinhaTempo {
        visible: pag.lista.length > 0
        Repeater {
            model: pag.lista
            ItemTempo {
                id: itemAl
                required property var modelData
                required property int index
                readonly property bool av: pag.Window.window ? pag.Window.window.avancado : false
                ordem: index
                titulo: modelData.hora
                texto: (modelData.nome || qsTr("Alarme")) + " · " + Dados.diasTexto(modelData.dias || [])
                       + (modelData.acordar ? " · " + qsTr("acorda o computador") : "")
                       + (av ? " · " + qsTr("soneca %1 min").arg(modelData.soneca || 10) : "")
                estado: modelData.ativo ? qsTr("Ligado") : qsTr("Desligado")
                ligado: !!modelData.ativo
                proximo: modelData.ativo && pag.lista.findIndex(x => x.ativo) === index
                onClicado: pag.Window.window.editarAlarme(modelData)
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: (pt) => pag.Window.window.abrirMenuAlarme(itemAl, pt.position.x, pt.position.y, itemAl.modelData)
                }
                Row {
                    spacing: 8
                    Interruptor { anchors.verticalCenter: parent.verticalCenter; controlado: true; ligado: !!modelData.ativo
                                  onMudou: (v) => Dados.ligar("alarmes", modelData.id, v) }
                    Botao { anchors.verticalCenter: parent.verticalCenter; tipo: "icone"; icone: "document-edit-symbolic"; dica: qsTr("Editar")
                            onClicado: pag.Window.window.editarAlarme(modelData) }
                    Botao { id: btMaisAl; anchors.verticalCenter: parent.verticalCenter; tipo: "icone"; icone: "view-more-symbolic"; dica: qsTr("Mais opções")
                            onClicado: pag.Window.window.abrirMenuAlarme(btMaisAl, 0, btMaisAl.height + 4, modelData) }
                }
            }
        }
    }
    // sem alarmes: a tela vazia do molde (C) com o relógio realista (entra e faz a ação) e sugestões prontas
    Vazio {
        visible: !pag.lista.length
        width: parent.width
        objeto: "arte/relogio-pulso-folha.png"; quadros: 35; quadroL: 400; quadroA: 300; cor: "laranja"
        titulo: qsTr("Nenhum alarme ainda")
        texto: qsTr("Toque em “Novo alarme” ou peça à Iryn: “me acorda às 6h”.")
        sugestoes: [qsTr("Acordar às 06:00"), qsTr("Remédio às 12:00")]
        onSugestao: (i) => { Dados.novoAlarme(i === 0 ? "06:00" : "12:00", i === 0 ? qsTr("Acordar") : qsTr("Remédio"), [], "", 10) }
        Botao { tipo: "tonal"; icone: "list-add-symbolic"; texto: qsTr("Criar alarme"); onClicado: pag.Window.window.dialogoNovoAlarme.abrir() }
    }
}
