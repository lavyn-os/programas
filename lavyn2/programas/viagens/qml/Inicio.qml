// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A viagem escolhida: contagem regressiva, clima do destino, o resumo das outras páginas e as outras viagens
Rolagem {
    id: pag
    readonly property var jan: Window.window
    readonly property var v: jan ? jan.v : ({})
    readonly property string id_: v.id || ""
    readonly property var cont: { v; return id_ ? Viagens.contagem(id_) : ({}) }
    readonly property var clima: { v; return id_ ? Viagens.clima(id_) : ({}) }
    readonly property var outras: Viagens.lista.filter(x => x.id !== id_)
    coluna.spacing: 24
    SemViagem { visible: !pag.id_ }
    // OPÇÃO A do criador (cartão de embarque): o destino, o período e a contagem grande; à direita, o mapa estilizado
    // com a rota (desenho próprio de 15/12); o clima de hoje num cartãozinho
    Rectangle {
        id: embarque
        visible: !!pag.id_
        width: parent.width
        readonly property bool largo: width >= 640
        height: Math.max(largo ? 288 : 420, colEmbarque.implicitHeight + 56 + (largo ? 0 : aviao.height - 24))   // estreito: o avião embaixo dos botões
        radius: Kit.raioCartao      // a contagem é conteúdo (número grande) e fica; sem contorno (receita 15/12)
        clip: true
        // desenho próprio (15/12): a faixa do DESTINO na tinta verde-mar do programa, com o mapa estilizado à direita
        color: Kit.misturar(Kit.cartao, Tema.pri, Tema.escuro ? 0.12 : 0.07)
        // o mapa com a rota pontilhada entre a casa e o destino; o aviãozinho voa uma vez e para (no lugar do arco
        // parado com o avião de papel)
        Rota {
            id: rotaViagem
            visible: embarque.largo
            x: embarque.width * 0.56; y: 22
            width: embarque.width * 0.44 - 28
            height: embarque.height - (climaHoje.visible ? climaHoje.height + 60 : 44)
            destino: (pag.v.destino || "").split(",")[0]
        }
        Column {
            id: colEmbarque
            x: 32; y: 28; width: embarque.largo ? embarque.width * 0.6 : embarque.width - 64
            spacing: 6
            Text { text: pag.cont.fase === "durante" ? qsTr("Viagem em andamento") : pag.cont.fase === "depois" ? qsTr("Viagem feita") : qsTr("Sua próxima viagem")
                   font.capitalization: Font.AllUppercase       // sobretítulo no padrão dos programas (17/12)
                   color: Tema.pri; font.pixelSize: 12; font.weight: Font.Bold; font.letterSpacing: 1.4 }
            Text { width: parent.width; text: pag.v.destino || ""; color: Tema.texto; font.pixelSize: 38; font.weight: Font.Bold; font.letterSpacing: -0.6
                   wrapMode: Text.WordWrap; maximumLineCount: 2; lineHeight: 0.95   // 17/12: quebra em vez de cortar o destino
                   elide: Text.ElideRight; Accessible.role: Accessible.Heading }
            Text { width: parent.width; text: (pag.v, Viagens.periodo(pag.id_)); color: Tema.sub; font.pixelSize: 13; wrapMode: Text.Wrap }
            // selo "sem internet" (Wanderlog): tudo da viagem fica neste PC; só o clima precisa de rede
            Text { width: parent.width; text: qsTr("Disponível sem internet"); color: Tema.sub; font.pixelSize: 12
                   wrapMode: Text.Wrap; Accessible.name: qsTr("Roteiro, malas, gastos e documentos ficam neste PC e abrem sem internet") }
            Item { width: 1; height: 8 }
            Row {
                spacing: 14
                Text { id: numero; text: pag.cont.numero || ""; color: Tema.pri; font.pixelSize: 72; font.weight: Font.Light
                       // a contagem entra suavemente quando muda (outra viagem, outro dia)
                       onTextChanged: mola.restart()
                       SequentialAnimation { id: mola
                           NumberAnimation { target: numero; property: "scale"; to: 0.92; duration: 1 }
                           NumberAnimation { target: numero; property: "scale"; to: 1; duration: Kit.tDesktopPainel; easing.type: Easing.OutCubic } } }
                Text { anchors.verticalCenter: parent.verticalCenter; width: Math.max(80, embarque.width * 0.6 - numero.width - 46)
                       text: pag.cont.texto || ""; color: Tema.sub; font.pixelSize: 14; wrapMode: Text.Wrap }
            }
            Row {
                spacing: 8
                Botao { tipo: "tonal"; icone: "send-to-symbolic"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Compartilhar")
                        dica: qsTr("Compartilhar (copia o resumo)")
                        onClicado: { copia.text = Viagens.resumo(pag.id_); copia.selectAll(); copia.copy(); pag.jan.avisar(qsTr("Resumo da viagem copiado. É só colar na conversa.")) } }
                Botao { tipo: "icone"; icone: "document-edit-symbolic"; dica: qsTr("Editar destino e datas"); onClicado: pag.jan.dialogoViagem.abrirEditar() }
                Botao { tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Apagar a viagem"); onClicado: pag.jan.pedirApagar() }
            }
        }
        // compacta (sem espaço para o mapa): fica o avião de papel realista, como antes
        ObjetoReal {
            id: aviao
            visible: !embarque.largo
            width: 220; height: width * 0.75
            x: embarque.width - width - 20; y: colEmbarque.y + colEmbarque.implicitHeight - 16    // 17/12: abaixo dos botões, sem cobrir a contagem
            folha: "arte/aviao-papel-folha.png"; quadros: 34; colunas: 8; quadroL: 320; quadroA: 240; fps: 15
        }
        Connections { target: pag; function onId_Changed() { if (pag.id_) { aviao.tocar(); rotaViagem.tocar() } } }
        Component.onCompleted: if (pag.id_) { aviao.tocar(); Qt.callLater(rotaViagem.tocar) }
        // o clima de hoje no destino (o resto da semana fica no Avançado)
        Rectangle {
            id: climaHoje
            readonly property var hoje: (pag.clima.dias || [])[0]
            visible: !!hoje
            width: 210; height: 92; radius: 20; color: Kit.cartao
            anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
            Column {
                x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 4; width: parent.width - 36
                Text { width: parent.width; elide: Text.ElideRight; text: pag.clima.titulo || ""; color: Tema.sub; font.pixelSize: 12 }
                Row { spacing: 8
                      Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: climaHoje.hoje ? climaHoje.hoje.icone : ""; tam: 24; cor: Tema.pri }
                      Text { anchors.verticalCenter: parent.verticalCenter; text: climaHoje.hoje ? climaHoje.hoje.max + "°" : ""; color: Tema.texto; font.pixelSize: 24 }
                      Text { anchors.verticalCenter: parent.verticalCenter; text: climaHoje.hoje ? qsTr("mín. %1°").arg(climaHoje.hoje.min) : ""; color: Tema.sub; font.pixelSize: 12 } }
                Text { width: parent.width; elide: Text.ElideRight; text: climaHoje.hoje ? climaHoje.hoje.texto : ""; color: Tema.sub; font.pixelSize: 12 }
            }
        }
    }
    // as 4 partes da viagem numa lista com ícone (antes, cartões cheios de cor): o resumo de cada uma e uma
    // barrinha fina de progresso no fim da linha; tocar abre a página
    ListaGrupo {
        id: cartoes
        visible: !!pag.id_
        titulo: qsTr("Preparativos")
        Repeater {
            model: {
                pag.v
                if (!pag.id_) return []
                const m = Viagens.malasFeitas(pag.id_), r = (pag.v.roteiro || []).length, d = (pag.v.docs || []).length
                const g = Viagens.gasto(pag.id_), o = pag.v.orcamento || 0
                return [
                    { chave: "roteiro", cor: "verde", icone: "x-office-calendar-symbolic", nome: qsTr("Roteiro"),
                      texto: r ? (r === 1 ? qsTr("1 atividade nos dias") : qsTr("%1 atividades nos dias").arg(r)) : qsTr("Nada planejado ainda"),
                      parte: Math.min(1, r / Math.max(1, Viagens.dias(pag.id_).length)) },
                    { chave: "malas", cor: "laranja", icone: "object-select-symbolic", nome: qsTr("Malas"),
                      texto: qsTr("%1 de %2 itens prontos").arg(m.feitas).arg(m.total), parte: m.total ? m.feitas / m.total : 0 },
                    { chave: "documentos", cor: "ciano", icone: "x-office-document-symbolic", nome: qsTr("Reservas"),
                      texto: d ? (d === 1 ? qsTr("1 anotação") : qsTr("%1 anotações").arg(d)) : qsTr("Nenhuma anotada"), parte: d ? 1 : 0 },
                    { chave: "orcamento", cor: "lilas", icone: "lavyn-carteira-cartao-symbolic", nome: qsTr("Orçamento"),
                      texto: o > 0 ? qsTr("%1 de %2").arg(Viagens.dinheiro(g)).arg(Viagens.dinheiro(o)) : qsTr("%1 gastos").arg(Viagens.dinheiro(g)),
                      parte: o > 0 ? Math.min(1, g / o) : 0 }]
            }
            ItemLista {
                id: ct
                required property var modelData
                required property int index
                icone: modelData.icone; titulo: modelData.nome; detalhe: modelData.texto
                onClicado: pag.jan.ir(ct.modelData.chave)
                Row {
                    spacing: 12
                    Rectangle {
                        y: 6; width: 90; height: 6; radius: 3; color: Kit.alfa(Tema.pri, 0.15)
                        Rectangle { height: parent.height; radius: 3; color: Tema.pri
                                    width: parent.width * barra.e * ct.modelData.parte }
                        // o progresso enche quando a lista aparece
                        QtObject { id: barra; property real e: Tema.animar ? 0 : 1 }
                        NumberAnimation { running: Tema.animar; target: barra; property: "e"; from: 0; to: 1
                                          duration: Curvas.tMola + 80 * ct.index; easing.type: Easing.OutCubic }
                    }
                    Simbolo { nome: "go-next-symbolic"; tam: 18; cor: Tema.sub }
                }
            }
        }
    }
    // o clima do destino (open-meteo, só leitura); sem internet fica a última previsão guardada
    // AVANÇADO: a previsão da semana inteira e o botão de atualizar
    Column {
        visible: !!pag.id_ && !!pag.jan && pag.jan.avancado
        width: parent.width; spacing: 8
        Item {
            width: parent.width; height: Kit.altura
            Texto { anchors { left: parent.left; right: atualizar.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    leftPadding: 4; papel: "legenda"; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    text: Viagens.buscando ? qsTr("Buscando o clima…") : pag.clima.titulo || qsTr("Clima do destino") }
            Botao { id: atualizar; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    tipo: "icone"
                    icone: "view-refresh-symbolic"; dica: qsTr("Atualizar o clima"); enabled: !Viagens.buscando
                    onClicado: Viagens.buscarClima(pag.id_, true) }
        }
        Flow {
            id: dias
            width: parent.width; spacing: 8
            visible: (pag.clima.dias || []).length > 0
            // as caixas dividem a linha por igual (no mínimo 104 px cada; nada sobra à direita)
            readonly property int n: Math.max(1, (pag.clima.dias || []).length)
            readonly property int porLinha: Math.max(1, Math.min(n, Math.floor((width + spacing) / (104 + spacing))))
            readonly property real lado: Math.floor((width - (porLinha - 1) * spacing) / porLinha)
            Repeater {
                model: pag.clima.dias || []
                Rectangle {
                    required property var modelData
                    width: dias.lado; height: 132; radius: 20; color: Kit.cartao
                    Column {
                        anchors.centerIn: parent; spacing: 6
                        Texto { anchors.horizontalCenter: parent.horizontalCenter; papel: "legenda"; text: modelData.nome }
                        Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nome: modelData.icone; tam: 28; cor: Tema.pri }
                        Texto { anchors.horizontalCenter: parent.horizontalCenter; papel: "forte"; text: modelData.max + "° · " + modelData.min + "°" }
                        Texto { anchors.horizontalCenter: parent.horizontalCenter; papel: "legenda"; text: modelData.texto }
                    }
                }
            }
        }
        Texto { visible: !(pag.clima.dias || []).length && !Viagens.buscando; width: parent.width; leftPadding: 4; papel: "legenda"; wrapMode: Text.Wrap
                text: qsTr("Sem previsão guardada. Com internet, o clima chega sozinho (open-meteo, sem conta e sem enviar nada seu).") }
    }
    ListaGrupo {
        visible: !!pag.id_ && pag.outras.length > 0
        titulo: qsTr("Outras viagens")
        Repeater {
            model: pag.outras
            ItemLista {
                required property var modelData
                icone: "airplane-mode-symbolic"; titulo: modelData.destino
                detalhe: { Viagens.lista; return Viagens.periodo(modelData.id) }
                onClicado: pag.jan.escolher(modelData.id)
            }
        }
    }
    TextEdit { id: copia; visible: false }
}
