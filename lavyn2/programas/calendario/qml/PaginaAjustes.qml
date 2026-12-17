// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Ajustes do Calendário: o estado dos feriados e as contas ligadas
Rolagem {
    id: pg
    property var cal
    CabecalhoPagina { programa: qsTr("Calendário"); titulo: qsTr("Ajustes") }
    coluna.spacing: 24
    // os grupos de ajustes no padrão das Configurações (ListaGrupo com o título em cima)
    ListaGrupo {
        titulo: qsTr("Feriados")
        ItemLista {
            clicavel: false
            icone: "starred-symbolic"; titulo: qsTr("Estado"); detalhe: qsTr("Os feriados estaduais que aparecem no calendário")
            Escolha {
                // compacta: a escolha mais estreita, para a frase ao lado não quebrar letra por letra
                implicitWidth: Window.window && Window.window.width <= 600 ? 132 : 200
                opcoes: Dados.estados.map(e => e.nome)
                atual: Math.max(0, Dados.estados.findIndex(e => e.uf === Dados.uf))
                onEscolhido: (i) => Dados.uf = Dados.estados[i].uf
            }
        }
    }
    ListaGrupo {
        titulo: qsTr("Contas")
        Repeater {
            model: pg.cal.contas
            ItemLista {
                required property var modelData
                clicavel: false
                icone: "x-office-calendar-symbolic"
                titulo: modelData.nome; detalhe: qsTr("Agenda ligada")
                Rectangle { width: 12; height: 12; radius: 6; color: modelData.cor }    // a cor da agenda
            }
        }
        ItemLista {
            icone: "list-add-symbolic"
; titulo: qsTr("Adicionar conta Google ou Microsoft")
            onClicado: pg.cal.adicionarConta()
            Simbolo { nome: "go-next-symbolic"; tam: 16; cor: Tema.sub }
        }
    }
    Texto { width: parent.width; papel: "legenda"
            text: qsTr("Seus compromissos ficam neste computador e na sua conta. O Lavyn não tem servidor e não vê nada do que você marca.") }
}
