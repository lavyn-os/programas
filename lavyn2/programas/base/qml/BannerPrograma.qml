// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Padronagem Única 2.0 (Prancha 1, 12/12/2026): Banner Herói Horizontal Fechado.
// Cartão contido (radius >= 20 px) com degradê na cor do programa, halo luminoso + ilustração 3D à direita,
// 1 botão principal cheio e pílulas secundárias em vidro estático (VidroLocal) sobre o fundo colorido.
Rectangle {
    id: b
    property string titulo
    property string texto
    property string acao                       // vazio: sem botão principal
    property string iconeAcao
    property var chips: []                     // pílulas informativas/secundárias em vidro sobre o banner (ex.: ["18 fontes"])
    property url objeto                        // a folha do objeto realista; vazio: composição luminosa
    property int quadros: 1
    property int quadroL: 400
    property int quadroA: 300
    property string simbolo: "starred-symbolic"
    property bool baixo: false
    property int tamTitulo: estreito || baixo ? 28 : 34
    property int pesoTitulo: Font.Bold
    signal acionado()
    signal chipClicado(int i)
    readonly property bool estreito: width < 640
    readonly property bool temObjeto: !!objeto.toString()
    readonly property int alturaBase: baixo ? 200 : 252
    readonly property real raioBanner: Math.max(20, Kit.raioCartao)
    width: parent ? parent.width : 600
    height: estreito ? arteBox.height + 16 + texto_.implicitHeight + 32
          : Math.max(alturaBase, texto_.implicitHeight + (baixo ? 44 : 60))
    radius: raioBanner
    color: Kit.cartao
    clip: true
    border.width: 1
    border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.09) : Kit.alfa(Tema.texto, 0.08)

    onVisibleChanged: if (visible && temObjeto) Qt.callLater(obj.tocar)
    Component.onCompleted: if (visible && temObjeto) Qt.callLater(obj.tocar)

    Item {
        id: cenaBanner
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            radius: b.raioBanner
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Tema.escuro ? "#171A21" : "#FFFFFF" }
                GradientStop { position: 1.0; color: Tema.escuro ? Kit.misturar("#1D212B", Tema.pri, 0.12) : Kit.misturar("#F3F5F9", Tema.pri, 0.06) }
            }
        }
        Item {
            id: arteBox
            height: b.estreito ? (b.baixo ? 140 : 170) : b.alturaBase - (b.baixo ? 28 : 44)
            width: Math.round(height * 4 / 3)
            x: b.estreito ? (b.width - width) / 2 : b.width - width - 20
            y: b.estreito ? 14 : Math.round((b.height - height) / 2)
            ObjetoReal {
                id: obj
                visible: b.temObjeto
                anchors.fill: parent
                folha: b.objeto
                quadros: b.quadros; colunas: Math.min(8, b.quadros); quadroL: b.quadroL; quadroA: b.quadroA; fps: 15
            }
            Item {
                visible: !b.temObjeto
                anchors.centerIn: parent
                width: 132; height: 108
                Rectangle {
                    anchors.centerIn: parent; anchors.verticalCenterOffset: 42
                    width: 84; height: 12; radius: 6
                    color: Kit.alfa(Tema.pri, Tema.escuro ? 0.25 : 0.14)
                }
                Rectangle {
                    anchors.centerIn: parent; width: 108; height: 84; radius: 20
                    color: Tema.escuro ? "#2B2F38" : "#FFFFFF"
                    border.width: 1; border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.85)
                    Rectangle {
                        x: 10; y: 10; width: parent.width - 20; height: 42; radius: 12
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Tema.pri }
                            GradientStop { position: 1; color: Kit.misturar(Tema.pri, Tema.secCont, 0.45) }
                        }
                    }
                    Rectangle { x: 10; y: 58; width: parent.width - 42; height: 7; radius: 3.5; color: Kit.alfa(Tema.pri, 0.22) }
                    Rectangle { x: 10; y: 69; width: parent.width - 62; height: 6; radius: 3; color: Kit.alfa(Tema.texto, 0.12) }
                }
                Rectangle {
                    width: 40; height: 40; radius: 20
                    x: parent.width - 34; y: 0
                    color: Tema.pri
                    border.width: 2; border.color: Tema.escuro ? "#2B2F38" : "#FFFFFF"
                    Simbolo { anchors.centerIn: parent; nome: b.simbolo; tam: 18; cor: "#FFFFFF" }
                }
            }
        }
    }

    Column {
        id: texto_
        x: b.estreito || b.baixo ? 24 : 32
        width: b.estreito ? b.width - 2 * x : Math.max(220, arteBox.x - x - 20)
        y: b.estreito ? arteBox.y + arteBox.height + 8 : Math.round((b.height - implicitHeight) / 2)
        spacing: b.baixo ? 6 : 8
        Text {
            text: Qt.application.displayName.toUpperCase()
            color: Tema.pri; font.pixelSize: 12; font.weight: Font.Bold; font.letterSpacing: 1.4
            width: parent.width; elide: Text.ElideRight
        }
        Text {
            width: parent.width; text: b.titulo; visible: !!b.titulo; wrapMode: Text.Wrap
            color: Tema.texto; font.pixelSize: b.tamTitulo; font.weight: b.pesoTitulo
            font.letterSpacing: -0.6; font.features: { "tnum": 1 }
        }
        Text {
            width: parent.width; text: b.texto; visible: !!b.texto; wrapMode: Text.Wrap; lineHeight: 1.2
            color: Tema.sub; font.pixelSize: b.baixo ? 14 : 15
        }
        Item { width: 1; height: 4; visible: !!b.acao || b.chips.length > 0 }
        Flow {
            width: parent.width; spacing: 8
            visible: !!b.acao || b.chips.length > 0
            Botao { visible: !!b.acao; tipo: "cheio"; texto: b.acao; icone: b.iconeAcao; onClicado: b.acionado() }
            Repeater {
                model: b.chips
                Item {
                    id: chipB
                    required property var modelData
                    required property int index
                    height: Kit.altura; width: txC.implicitWidth + 28
                    VidroLocal {
                        anchors.fill: parent; radius: height / 2
                        fonte: cenaBanner; estatico: true
                        cor: Tema.escuro ? Qt.rgba(1, 1, 1, 0.12) : "#FFFFFF"
                        veu: Tema.escuro ? (mC.containsMouse ? 0.24 : 0.14) : (mC.containsMouse ? 0.72 : 0.54)
                    }
                    Text { id: txC; anchors.centerIn: parent; text: modelData; color: Tema.texto; font.pixelSize: 13; font.weight: Font.Medium }
                    MouseArea { id: mC; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.chipClicado(chipB.index) }
                }
            }
        }
    }
}
