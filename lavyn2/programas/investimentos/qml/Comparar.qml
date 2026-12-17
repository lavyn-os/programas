// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Poupança × CDB × Tesouro Selic com o mesmo valor e o mesmo prazo, já sem o imposto de renda (tabela regressiva).
// Mostra os números lado a lado; não diz qual escolher.
Rolagem {
    id: pag
    property alias valor: cValor.texto
    property alias meses: cMeses.valor
    property alias pct: cPct.valor
    readonly property var lista: Dados.comparar(Dados.numero(valor), meses, pct)
    readonly property real maior: Math.max.apply(null, lista.map(x => x.final))
    coluna.spacing: 20
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Comparar"); sub: qsTr("Poupança, CDB e Tesouro Selic com o mesmo valor e prazo, já sem o imposto. Taxas de hoje: Selic ")
                                     + Dados.porcento(Dados.taxa("selic")) + ", CDI " + Dados.porcento(Dados.taxa("cdi")) + "." }
    Cartao {
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)   // contorno fino, como as fichas
        width: parent.width; folgaV: 18; espaco: 14
        Flow {
            id: campos
            width: parent.width; spacing: 16
            readonly property real col: width >= 760 ? (width - 32) / 3 : width >= 500 ? (width - 16) / 2 : width
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Valor (R$)") }
                Campo { id: cValor; width: parent.width; texto: "10.000,00" }
                AvisoCampo { erro: Dados.erroValor(cValor.texto) } }
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Prazo") }
                Numero { id: cMeses; valor: 24; minimo: 1; maximo: 600; unidade: "meses" } }
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("CDB rende (% do CDI)") }
                Numero { id: cPct; valor: 100; minimo: 50; maximo: 150; unidade: "%" } }
        }
    }
    ListaGrupo {
        titulo: qsTr("Em %1%2").arg(pag.meses).arg((pag.meses === 1 ? qsTr(" mês") : " meses"))
        Repeater {
            model: pag.lista
            ItemLista {
                required property var modelData
                clicavel: false; tituloGrande: pag.width > 560
                titulo: Dados.dinheiro(modelData.final)
                detalhe: qsTr("%1 · ganho de %2\n%3").arg(modelData.nome).arg(Dados.dinheiro(modelData.ganho)).arg(modelData.detalhe)
                // a barrinha só compara o tamanho (mesma cor para todos)
                Rectangle {
                    visible: pag.width > 560
                    width: 120; height: 8; radius: 4; color: Kit.alfa(Tema.pri, 0.15)
                    Rectangle { width: Math.max(8, parent.width * (pag.maior > 0 ? modelData.final / pag.maior : 0)); height: 8; radius: 4; color: Tema.pri }
                }
            }
        }
    }
    Texto {
        width: parent.width; papel: "legenda"
        text: qsTr("Conta aproximada: prazo em meses de 30 dias, taxas constantes, sem a TR da poupança. A poupança rende 0,5 % ao mês com a Selic acima de 8,5 % ao ano; abaixo disso, 70 % da Selic.")
    }
}
