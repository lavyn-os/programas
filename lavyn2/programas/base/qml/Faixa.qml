// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Padronagem Única 2.0 (Prancha 1, 12/12/2026): faixa herói horizontal fechada para páginas principais ou internas.
// Cartão fechado com degradê da cor do programa/assunto, halo luminoso + objeto 3D à direita e ações à esquerda.
Rectangle {
    id: f
    property string titulo
    // o sobretítulo do cartão (o nome do programa); vazio esconde, para a página que já mostra o nome logo acima (17/12)
    property string sobre: Qt.application.displayName.toUpperCase()
    property string texto
    property string cor: "azul"
    property url objeto
    property int quadros: 1
    property int quadroL: 320
    property int quadroA: 240
    property string simbolo
    property Component desenho: null
    default property alias botoes: lugar.data
    readonly property bool largo: width >= 600
    readonly property bool temArte: !!objeto.toString() || !!simbolo || desenho !== null
    readonly property real raioBanner: Math.max(20, Kit.raioCartao)
    readonly property color corForte: f.cor ? Kit.corForte(f.cor) : Tema.pri
    readonly property color corCont: f.cor ? Kit.corAssunto(f.cor).fundo : Tema.secCont
    width: parent ? parent.width : 600
    implicitHeight: largo ? Math.max(col.implicitHeight + 52, temArte ? 228 : 0) : col.implicitHeight + 52 + (temArte ? 176 : 0)
    radius: raioBanner
    color: Kit.cartao
    clip: true
    border.width: 1
    border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.09) : Kit.alfa(Tema.texto, 0.08)
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Tema.escuro ? "#171A21" : "#FFFFFF" }
        GradientStop { position: 1.0; color: Tema.escuro ? Kit.misturar("#1D212B", f.corForte, 0.14) : Kit.misturar("#F3F5F9", f.corForte, 0.08) }
    }

    property real flutua: 0
    SequentialAnimation on flutua { running: Tema.animar && f.visible && !Ponte.software; loops: 1
        NumberAnimation { to: -5; duration: 1800; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 1800; easing.type: Easing.InOutSine } }
    function tocar() { obj.tocar(); if (des.item && des.item.tocar) des.item.tocar() }
    onVisibleChanged: if (visible) Qt.callLater(tocar)
    Component.onCompleted: if (visible) Qt.callLater(tocar)

    Item {
        id: lugarArte
        visible: f.temArte
        width: 204; height: 164
        x: f.largo ? f.width - width - 24 : (f.width - width) / 2
        y: (f.largo ? (f.height - height) / 2 : 16) + f.flutua
        ObjetoReal {
            id: obj; visible: !!f.objeto.toString(); anchors.centerIn: parent; width: 196; height: 147
            folha: f.objeto; quadros: f.quadros; colunas: Math.min(8, f.quadros); quadroL: f.quadroL; quadroA: f.quadroA; fps: 15
        }
        Loader {
            id: des; active: f.desenho !== null && !f.objeto.toString(); anchors.centerIn: parent; width: 150; height: 128
            sourceComponent: f.desenho
        }
        Circulo {
            visible: !f.objeto.toString() && f.desenho === null && !!f.simbolo; anchors.centerIn: parent; tam: 76; simbolo: f.simbolo; cor: f.cor
        }
    }
    Column {
        id: col
        x: 28
        y: f.largo ? (f.height - height) / 2 : (f.temArte ? 192 : 24)
        width: (f.largo && f.temArte ? lugarArte.x - 24 : f.width - 28) - 28
        spacing: 6
        Text {
            text: f.sobre; visible: !!f.sobre
            color: f.corForte; font.pixelSize: 12; font.weight: Font.Bold; font.letterSpacing: 1.4
            width: parent.width; elide: Text.ElideRight
            horizontalAlignment: f.largo ? Text.AlignLeft : Text.AlignHCenter
        }
        Text {
            width: parent.width; text: f.titulo; color: Tema.texto; font.pixelSize: 30; font.weight: Font.Bold
            font.letterSpacing: -0.5; wrapMode: Text.Wrap
            horizontalAlignment: f.largo ? Text.AlignLeft : Text.AlignHCenter
        }
        Text {
            width: parent.width; visible: !!f.texto; text: f.texto; color: Tema.sub; font.pixelSize: 14; wrapMode: Text.Wrap
            horizontalAlignment: f.largo ? Text.AlignLeft : Text.AlignHCenter
        }
        Item { width: 1; height: 8; visible: lugar.children.length > 0 }
        Flow { id: lugar; width: parent.width; spacing: 8; visible: children.length > 0 }
    }
}
