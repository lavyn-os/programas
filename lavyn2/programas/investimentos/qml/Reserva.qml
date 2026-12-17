// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Reserva de emergência: gasto do mês × meses guardados; quanto já tem e quanto falta.
Rolagem {
    id: pag
    property alias gasto: cGasto.texto
    property alias guardado: cGuardado.texto
    property int meses: [3, 6, 12][situacao.atual]
    readonly property var r: Dados.reserva(Dados.numero(gasto), meses, Dados.numero(guardado))
    coluna.spacing: 20
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Reserva de emergência"); sub: qsTr("Um dinheiro guardado para imprevistos, fácil de resgatar. A conta comum é de 3 a 12 meses de gastos.") }
    Cartao {
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)   // contorno fino, como as fichas
        width: parent.width; folgaV: 18; espaco: 14
        Flow {
            id: campos
            width: parent.width; spacing: 16
            readonly property real col: width >= 640 ? (width - 16) / 2 : width
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Gasto por mês (R$)") }
                Campo { id: cGasto; width: parent.width; texto: "3.000,00" }
                AvisoCampo { erro: Dados.erroValor(cGasto.texto) } }
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Já guardado (R$)") }
                Campo { id: cGuardado; width: parent.width; texto: "4.500,00" }
                AvisoCampo { erro: Dados.erroValor(cGuardado.texto) } }
        }
        Texto { papel: "legenda"; text: qsTr("Quantos meses de gastos") }
        GrupoBotoes { id: situacao; opcoes: [["3 meses"], ["6 meses"], ["12 meses"]]; atual: 1 }
        Texto { width: parent.width; papel: "legenda"
                text: [qsTr("Quem tem renda estável costuma usar 3 meses."), qsTr("6 meses é a conta mais usada."), qsTr("Autônomos e renda variável costumam usar 12 meses.")][situacao.atual] }
    }
    ListaGrupo {
        titulo: qsTr("Sua reserva")
        ItemLista { clicavel: false; tituloGrande: true; titulo: Dados.dinheiro(pag.r.meta); detalhe: qsTr("Meta de %1 meses").arg(pag.meses)}
        ItemLista {
            clicavel: false
            titulo: pag.r.falta > 0 ? qsTr("Faltam %1").arg(Dados.dinheiro(pag.r.falta)): qsTr("Meta alcançada")
            detalhe: Math.round(pag.r.progresso * 100) + qsTr(" % da meta")
            ProgressoOnda { width: 140; parte: pag.r.progresso; andando: false; reta: true }
        }
    }
}
