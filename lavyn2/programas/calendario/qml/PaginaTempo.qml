// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O Tempo no Calendário: os próximos 7 dias, os alertas do INMET para a região e a troca da cidade (todos os
// municípios do Brasil; de outros países só quando a pessoa pede, enviando apenas o nome digitado)
Rolagem {
    id: pg
    property var cal
    property var achados: []
    property bool fora: false            // a busca em outros países já foi feita para este termo
    property bool buscandoFora: false
    property string erroFora: ""
    CabecalhoPagina { programa: qsTr("Calendário"); titulo: qsTr("Tempo")
                      sub: pg.cal.cidade ? qsTr("Cidade: %1").arg(pg.cal.cidade): qsTr("Escolha a sua cidade para ver o tempo.") }
    // ───────── os próximos 7 dias (descem para a linha de baixo quando não cabem; nada passa dos lados) ─────────
    Flow {
        width: parent.width
        spacing: 10
        visible: !!pg.cal.prev
        Repeater {
            model: {
                const r = []
                for (let k = 0; k < 7; k++) {
                    const d = pg.cal.somar(pg.cal.hoje, k)
                    const v = pg.cal.tempoDoDia(d)
                    if (v && v.max !== null) r.push({ d: d, k: k, v: v })
                }
                return r
            }
            Rectangle {
                required property var modelData
                id: cartaoDia
                readonly property string _corClima: {
                    const ic = (modelData.v.icone || "") + " " + (modelData.v.ceu || "")
                    if (/storm|thunder|trov/i.test(ic)) return "vermelho"
                    if (/rain|shower|chuv/i.test(ic)) return "azul"
                    if (/cloud|overcast|nubl|fog|neb/i.test(ic)) return "lilas"
                    if (/few-clouds|partly|parc/i.test(ic)) return "laranja"
                    return "amarelo"
                }
                readonly property var _tons: Kit.corAssunto(_corClima)
                width: 124; height: 168
                radius: Kit.raioCartao + 6
                color: modelData.k === 0 ? Kit.misturar(Kit.cartao, Tema.pri, Tema.escuro ? 0.16 : 0.10) : Kit.cartao
                readonly property color tinta: Tema.texto
                Column {
                    x: 14; y: 14; width: parent.width - 28
                    spacing: 8
                    Text { text: modelData.k === 0 ? qsTr("HOJE") : pg.cal.diaLongo(modelData.d).split("-")[0].toUpperCase()
                           color: modelData.k === 0 ? Tema.pri : Tema.sub; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 0.6 }
                    Item {
                        width: 40; height: 40
                        Forma {
                            anchors.fill: parent
                            tipo: modelData.k === 0 ? "circulo" : "quadrado"        // círculo para hoje, squircle limpo nos demais
                            cor: modelData.k === 0 ? Tema.pri : cartaoDia._tons.fundo
                        }
                        Simbolo { anchors.centerIn: parent; nome: modelData.v.icone; tam: 22
                                  cor: modelData.k === 0 ? Tema.onPri : cartaoDia._tons.tinta }
                    }
                    Text { text: modelData.v.max + "° / " + modelData.v.min + "°"; color: parent.parent.tinta; font.pixelSize: 20; font.weight: Font.DemiBold }
                    Text { width: parent.width; text: modelData.v.ceu; color: parent.parent.tinta; opacity: 0.8; font.pixelSize: 12
                           wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                }
            }
        }
    }
    Texto { visible: !!pg.cal.prev; papel: "legenda"; text: qsTr("Previsão: %1").arg(pg.cal.fonte)}
    // ───────── os alertas ─────────
    Texto { visible: !!pg.cal.cidade; papel: "secao"; text: qsTr("ALERTAS PARA A SUA REGIÃO"); topPadding: 12 }
    Repeater {
        model: pg.cal.cidade ? pg.cal.alertas : []
        CartaoAlerta { required property var modelData; width: pg.coluna.width; cal: pg.cal; alerta: modelData }
    }
    Texto { visible: !!pg.cal.cidade && !pg.cal.alertas.length; papel: "legenda"; text: qsTr("Sem alertas para a sua região.") }
    Texto { visible: !!pg.cal.cidade; width: parent.width; papel: "legenda"
            text: qsTr("Alertas: %1. Os avisos da Defesa Civil chegam numa próxima versão.").arg(pg.cal.fonteAlertas)}
    // ───────── trocar a cidade ─────────
    Texto { papel: "secao"; text: qsTr("TROCAR A CIDADE"); topPadding: 12 }
    Campo {
        id: busca
        width: Math.min(parent.width, 420)
        dica: qsTr("Sua cidade (ex.: Recife PE)")
        onTextoChanged: { pg.fora = false; pg.erroFora = ""; pg.achados = []; procuraJa.restart() }
    }
    Timer {
        id: procuraJa; interval: 200
        onTriggered: {
            const termo = busca.texto.trim()
            Motor.pedir("procurar", { termo: termo }, (r) => { if (busca.texto.trim() === termo) pg.achados = r.lugares || [] })
        }
    }
    ListaGrupo {
        visible: pg.achados.length > 0
        Repeater {
            model: pg.achados
            ItemLista { required property var modelData; icone: "mark-location-symbolic"
                        titulo: modelData.nome; detalhe: modelData.uf
                        onClicado: pg.cal.escolheuCidade(modelData)
                        Simbolo { nome: "go-next-symbolic"; tam: 16; cor: Tema.sub } }
        }
    }
    ProgressoOnda { visible: pg.buscandoFora; width: Math.min(parent.width, 320); indefinido: true; reta: true }
    Botao {
        visible: busca.texto.trim().length >= 2 && !pg.fora
        enabled: !pg.buscandoFora
        texto: qsTr("Procurar em outros países"); icone: "system-search-symbolic"; tipo: "tonal"
        dica: qsTr("Envia só o nome digitado para a busca aberta do Open-Meteo")
        onClicado: {
            const termo = busca.texto.trim()
            pg.buscandoFora = true
            Motor.pedir("procurar_fora", { termo: termo }, (r) => {
                pg.buscandoFora = false
                if (busca.texto.trim() !== termo) return
                pg.fora = true
                pg.erroFora = r.erro ? "Sem internet para procurar fora do Brasil." : ""
                pg.achados = pg.achados.concat(r.lugares || [])
                pg.achadosFora = (r.lugares || []).length
            })
        }
    }
    property int achadosFora: 0
    Texto { visible: pg.fora; papel: "legenda"
            text: pg.achadosFora ? qsTr("Busca: Open-Meteo e GeoNames · CC BY 4.0") : (pg.erroFora || qsTr("Nenhuma cidade com esse nome.")) }
}
