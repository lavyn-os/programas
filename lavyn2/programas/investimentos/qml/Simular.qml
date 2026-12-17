// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Juros compostos: valor inicial, quanto põe por mês, a taxa ao ano e o prazo; o resultado e as barras que crescem
// (escolha A do criador em 08/12); no Avançado, também a curva mês a mês. Tudo no PC.
Rolagem {
    id: pag
    property alias inicial: cInicial.texto
    property alias aporte: cAporte.texto
    property alias taxa: cTaxa.texto
    property alias meses: cMeses.valor
    readonly property var r: Dados.juros(Dados.numero(inicial), Dados.numero(aporte), Dados.numero(taxa), meses)
    coluna.spacing: 20
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Juros compostos"); sub: qsTr("Veja quanto um valor pode virar com o tempo. É só uma conta: o rendimento real muda.") }
    Cartao {
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)   // contorno fino, como as fichas
        width: parent.width; folgaV: 18; espaco: 14
        Flow {
            id: campos
            width: parent.width; spacing: 16
            readonly property real col: width >= 640 ? (width - 16) / 2 : width
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Valor inicial (R$)") }
                Campo { id: cInicial; width: parent.width; texto: "1.000,00"; dica: "0,00" }
                AvisoCampo { erro: Dados.erroValor(cInicial.texto) } }
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Por mês (R$)") }
                Campo { id: cAporte; width: parent.width; texto: "200,00"; dica: "0,00" }
                AvisoCampo { erro: Dados.erroValor(cAporte.texto) } }
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Taxa ao ano (%)") }
                Row { spacing: 8; width: parent.width
                    Campo { id: cTaxa; width: parent.width - usarSelic.width - 8; texto: Dados.porcento(Dados.taxa("selic")).replace(" %", "") }
                    Botao { id: usarSelic; tipo: "tonal"; texto: "Selic"; dica: qsTr("Usar a Selic de hoje")
                            onClicado: cTaxa.texto = Dados.porcento(Dados.taxa("selic")).replace(" %", "") } }
                AvisoCampo { erro: Dados.erroTaxa(cTaxa.texto) } }
            Column { width: campos.col; spacing: 6
                Texto { papel: "legenda"; text: qsTr("Prazo") }
                Numero { id: cMeses; valor: 60; minimo: 1; maximo: 600; unidade: "meses" } }
        }
    }
    // o resultado (escolha A do criador em 08/12): o valor no fim, quanto a pessoa colocou e os juros nas pílulas da
    // cor de cada parte, e as barras que crescem mês a mês
    Cartao {
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)   // contorno fino, como as fichas
        width: parent.width; folgaV: 18; espaco: 10
        Texto { papel: "secao"; text: qsTr("Resultado") }
        Text { width: parent.width; text: Dados.dinheiro(pag.r.final); color: Tema.texto; font.pixelSize: 40; font.weight: Font.Light
               elide: Text.ElideRight; font.features: { "tnum": 1 } }
        Texto { width: parent.width; papel: "legenda"; text: qsTr("No fim de %1%2").arg(pag.meses).arg((pag.meses === 1 ? qsTr(" mês") : " meses")) }
        Flow {
            width: parent.width; spacing: 8; topPadding: 2; bottomPadding: 6
            Repeater {
                model: [[barras.corGuardado, qsTr("Você colocou %1").arg(Dados.dinheiro(pag.r.investido))],
                        [barras.corJuros, qsTr("Juros %1 (antes do imposto)").arg(Dados.dinheiro(pag.r.juros))]]
                Rectangle {
                    required property var modelData
                    height: Kit.altura - 4; radius: height / 2; width: Math.min(linhaP.implicitWidth + 28, parent.width); color: Tema.secCont
                    Row { id: linhaP; anchors.centerIn: parent; spacing: 8
                          Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: modelData[0] }
                          Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: Tema.onSecCont; font.pixelSize: 13
                                 font.weight: Font.Medium } }
                }
            }
        }
        BarrasJuros { id: barras; width: parent.width; height: 200; comLegenda: false; serie: pag.r.serie
                      inicial: Dados.numero(pag.inicial); aporte: Dados.numero(pag.aporte) }
    }
    // Avançado (Normal | Avançado na barra de título): a curva mês a mês, com o maior e o menor valor
    Cartao {
        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)   // contorno fino, como as fichas
        visible: !!pag.Window.window && pag.Window.window.avancado === true
        width: parent.width; folgaV: 18; espaco: 14
        Texto { papel: "secao"; text: qsTr("A curva mês a mês") }
        Grafico { width: parent.width; height: 200; pontos: pag.r.serie; formatar: (v) => Dados.dinheiro(v) }
    }
}
