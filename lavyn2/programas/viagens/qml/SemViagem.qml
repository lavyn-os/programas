// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Ainda não há viagem: cabeçalho ABERTO (sem fundo nem borda), a faixa do destino com a rota e as partes da viagem
// numa lista com ícone; tocar em qualquer uma começa a viagem nova (o "Nova viagem" também fica na barra lateral)
Column {
    id: sv
    property string frase: qsTr("Anote o destino e as datas. Roteiro, malas, reservas e gastos ficam todos aqui, só no seu computador.")
    readonly property var jan: Window.window
    width: parent ? parent.width : 0
    spacing: 24
    Column {
        id: topoNovo
        width: parent.width
        spacing: 6
        Text { text: qsTr("VIAGENS"); color: Tema.pri; font.pixelSize: 12; font.weight: Font.Bold; font.letterSpacing: 1.4 }
        Text {
            width: parent.width
            text: qsTr("Para onde vamos?")
            color: Tema.texto; font.pixelSize: sv.width < 600 ? 30 : 40; font.weight: Font.Bold; font.letterSpacing: -0.8; wrapMode: Text.Wrap
            Accessible.role: Accessible.Heading
        }
        Text { width: parent.width; text: sv.frase; color: Tema.sub; font.pixelSize: 15; wrapMode: Text.Wrap }
    }
    // desenho próprio (15/12, "crie diferentes designs"): a faixa do DESTINO — o mapa estilizado com a rota
    // pontilhada e o aviãozinho — ao lado do convite para a primeira viagem
    Rectangle {
        id: faixa
        width: parent.width
        readonly property bool largo: width >= 640
        height: largo ? 236 : 150 + textoFaixa.implicitHeight + 56   // 150 = a rota no estreito (sem ler rotaVazia.height: laço)
        radius: Kit.raioCartao
        color: Kit.misturar(Kit.cartao, Tema.pri, Tema.escuro ? 0.12 : 0.07)
        clip: true
        Column {
            id: textoFaixa
            x: 28; y: faixa.largo ? (faixa.height - implicitHeight) / 2 : rotaVazia.height + 28
            width: faixa.largo ? faixa.width * 0.42 : faixa.width - 56
            spacing: 6
            Text { text: qsTr("Nenhuma viagem marcada"); color: Tema.pri; font.pixelSize: 13; font.weight: Font.DemiBold }
            Text { width: parent.width; text: qsTr("Escolha o destino"); color: Tema.texto; font.pixelSize: 26; wrapMode: Text.Wrap }
            Text { width: parent.width; text: qsTr("Com o destino e as datas, a rota aparece aqui com a contagem dos dias.")
                   color: Tema.sub; font.pixelSize: 13; wrapMode: Text.Wrap }
            Item { width: 1; height: 6 }
            Botao { tipo: "cheio"; icone: "list-add-symbolic"; texto: qsTr("Planejar uma viagem")
                    onClicado: if (sv.jan) sv.jan.dialogoViagem.abrirNova() }
        }
        Rota {
            id: rotaVazia
            x: faixa.largo ? faixa.width * 0.46 : 12
            y: faixa.largo ? 18 : 12
            width: faixa.largo ? faixa.width * 0.54 - 24 : faixa.width - 24
            height: faixa.largo ? faixa.height - 36 : 150
            destino: qsTr("Seu destino")
        }
        onVisibleChanged: if (visible) Qt.callLater(rotaVazia.tocar)
        Component.onCompleted: if (visible) Qt.callLater(rotaVazia.tocar)
    }
    // as partes da viagem viram uma lista com ícone (antes, cartões cheios de cor); tocar começa a viagem nova
    ListaGrupo {
        id: grade
        titulo: qsTr("O que cada viagem guarda")
        Repeater {
            model: [["x-office-calendar-symbolic", qsTr("Roteiro"), qsTr("O que fazer em cada dia")],
                    ["object-select-symbolic", qsTr("Malas"), qsTr("A lista do que levar")],
                    ["x-office-document-symbolic", qsTr("Reservas"), qsTr("Voo, hotel e documentos")],
                    ["lavyn-carteira-cartao-symbolic", qsTr("Orçamento"), qsTr("Quanto ainda cabe")]]
            ItemLista {
                required property var modelData
                icone: modelData[0]; titulo: modelData[1]; detalhe: modelData[2]
                onClicado: if (sv.jan) sv.jan.dialogoViagem.abrirNova()
                Accessible.name: qsTr("Nova viagem: %1").arg(modelData[1])
                Simbolo { nome: "go-next-symbolic"; tam: 18; cor: Tema.sub }
            }
        }
    }
}
