// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Visual Hoje Lapidado (14/12/2026): cabeçalho centralizado e claro/escuro coerente no topo da página inicial.
// Cartão fechado (radius >= 20 px) levemente tingido na cor do programa (sem desbotar até o branco puro),
// borda sutil de 1 px, objeto 3D centralizado com sombra de contato macia, kicker discreto, título firme,
// pesquisa opcional e atalhos em chips (1º botão cheio + chips limpos com ícone na cor do programa).
// Uso: Central { objeto: "arte/x-folha.png"; quadros: 38; titulo: "Olá!"; texto: "…"; pesquisa: true
//               textoPesquisa: jan.filtro; onPesquisaEditada: (t) => jan.filtro = t; atalhos: [...]; onAtalho: (c) => jan.ir(c) }
Rectangle {
    id: c
    property string titulo
    property string texto
    property url objeto
    property int quadros: 1
    property int quadroL: 320
    property int quadroA: 240
    property string simbolo: "starred-symbolic"
    property string cor: "azul"
    property bool pesquisa: false
    property string textoPesquisa
    property string dicaPesquisa: qsTr("Pesquisar")
    property var atalhos: []
    property bool orbita: false
    readonly property bool sobrio: Kit.nivelCor >= 2
    property alias campoPesquisa: pq
    signal atalho(string chave)
    signal pesquisaEditada(string t)
    signal pesquisaConfirmada()
    readonly property bool largo: width >= 600
    readonly property bool temObjeto: !!objeto.toString()
    readonly property real raioBanner: Math.max(20, Kit.raioCartao)
    width: parent ? parent.width : 600
    implicitHeight: col.implicitHeight + 44
    radius: raioBanner
    color: Kit.cartao
    clip: true
    border.width: 1
    border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.09) : Kit.alfa(Tema.pri, 0.14)

    property real flutua: 0
    SequentialAnimation on flutua { running: Tema.animar && c.visible && !Ponte.software; loops: 1
        NumberAnimation { to: -5; duration: 1900; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 1900; easing.type: Easing.InOutSine } }
    function tocar() { if (temObjeto) obj.tocar() }
    Component.onCompleted: Qt.callLater(tocar)
    onVisibleChanged: if (visible) Qt.callLater(tocar)

    // Fundo fechado levemente tingido na cor do programa (sem desbotar até o branco puro)
    Rectangle {
        id: cenaBanner
        anchors.fill: parent
        radius: c.raioBanner
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop {
                position: 0.0
                color: Tema.escuro
                       ? Kit.misturar(Kit.cartao, Tema.pri, 0.22)
                       : Kit.misturar("#FFFFFF", Tema.pri, 0.16)
            }
            GradientStop {
                position: 1.0
                color: Tema.escuro
                       ? Kit.misturar("#151822", Tema.pri, 0.08)
                       : Kit.misturar("#FFFFFF", Tema.pri, 0.05)
            }
        }
    }

    Column {
        id: col
        x: 22
        y: 22
        width: Math.max(180, c.width - 44)
        spacing: 8

        Item {
            id: arteBox
            anchors.horizontalCenter: parent.horizontalCenter
            width: c.sobrio ? 148 : (c.largo ? 176 : 148)
            height: Math.round(width * 3 / 4)

            // Sombra de contato macia sob o objeto 3D
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: c.temObjeto ? 2 : 4
                width: c.temObjeto ? Math.round(parent.width * 0.64) : 72
                height: 16
                opacity: 1.0 - Math.abs(c.flutua) * 0.04
                scale: 1.0 - Math.abs(c.flutua) * 0.015
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width; height: parent.height; radius: height / 2
                    color: Tema.escuro ? Qt.rgba(0, 0, 0, 0.20) : Qt.rgba(0.06, 0.09, 0.16, 0.07)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.74); height: 10; radius: 5
                    color: Tema.escuro ? Qt.rgba(0, 0, 0, 0.28) : Qt.rgba(0.06, 0.09, 0.16, 0.10)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.44); height: 5; radius: 2.5
                    color: Tema.escuro ? Qt.rgba(0, 0, 0, 0.34) : Qt.rgba(0.06, 0.09, 0.16, 0.13)
                }
            }

            ObjetoReal {
                id: obj
                visible: c.temObjeto
                anchors.horizontalCenter: parent.horizontalCenter
                y: c.flutua
                width: parent.width; height: parent.height
                folha: c.objeto; quadros: c.quadros; colunas: Math.min(8, c.quadros)
                quadroL: c.quadroL; quadroA: c.quadroA; fps: 15
            }

            Circulo {
                visible: !c.temObjeto
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: c.flutua - 4
                tam: 84; simbolo: c.simbolo; cor: c.cor
            }
        }

        Text {
            visible: !!text
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, parent.width)
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            text: Qt.application.displayName.toUpperCase()
            color: Tema.pri; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.3
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, parent.width)
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            text: c.titulo; color: Tema.texto
            font.pixelSize: c.sobrio ? 24 : (c.largo ? 28 : 24)
            font.weight: Font.DemiBold
            font.letterSpacing: -0.4
        }

        Text {
            visible: !!c.texto
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, parent.width)
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            text: c.texto; color: Tema.sub; font.pixelSize: 14; lineHeight: 1.2
        }

        Item { width: 1; height: 2; visible: c.pesquisa }
        Pesquisa {
            id: pq
            visible: c.pesquisa
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, 520); alto: 46
            fundo: Tema.escuro ? Qt.rgba(1, 1, 1, 0.08) : "#FFFFFF"
            border.width: 1
            border.color: pq.entrada.activeFocus
                          ? Kit.alfa(Tema.pri, 0.55)
                          : (Tema.escuro ? Qt.rgba(1, 1, 1, 0.11) : Kit.alfa(Tema.texto, 0.08))
            texto: c.textoPesquisa; dica: c.dicaPesquisa
            onEditado: (t) => c.pesquisaEditada(t); onConfirmado: c.pesquisaConfirmada()
        }

        Item { width: 1; height: 2; visible: c.atalhos.length > 0 }
        Item {
            id: areaAtalhos
            visible: c.atalhos.length > 0
            width: parent.width
            height: flowAtalhos.implicitHeight
            readonly property real somaChips: {
                let s = 0, n = 0
                for (let i = 0; i < flowAtalhos.children.length; ++i) {
                    const ch = flowAtalhos.children[i]
                    if (ch && ch.visible && ch.width > 0 && ch !== repAtalhos) {
                        s += ch.width; n++
                    }
                }
                return n > 0 ? s + (n - 1) * flowAtalhos.spacing : 0
            }
            Flow {
                id: flowAtalhos
                anchors.horizontalCenter: parent.horizontalCenter
                width: areaAtalhos.somaChips > 0 ? Math.min(areaAtalhos.somaChips, parent.width) : parent.width
                spacing: 8
                Repeater {
                    id: repAtalhos
                    model: c.atalhos
                    Item {
                        id: chip
                        required property var modelData
                        required property int index
                        readonly property bool primeiro: index === 0
                        readonly property string icNome: modelData.icone ? modelData.icone + (modelData.icone.endsWith("-symbolic") ? "" : "-symbolic") : ""
                        height: 36; width: rowA.implicitWidth + 28
                        Rectangle {
                            anchors.fill: parent; radius: 18
                            color: chip.primeiro
                                   ? (mA.containsMouse ? Kit.misturar(Tema.pri, "#FFFFFF", Tema.escuro ? 0.12 : 0.08) : Tema.pri)
                                   : (Tema.escuro
                                      ? (mA.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.06))
                                      : (mA.containsMouse ? Kit.misturar("#FFFFFF", Tema.pri, 0.08) : "#FFFFFF"))
                            border.width: chip.primeiro ? 0 : 1
                            border.color: mA.containsMouse
                                          ? Kit.alfa(Tema.pri, 0.35)
                                          : (Tema.escuro ? Qt.rgba(1, 1, 1, 0.10) : Kit.alfa(Tema.texto, 0.08))
                            Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
                        }
                        Toque { raio: 18; apertado: mA.pressed; dentro: mA.containsMouse }
                        Row {
                            id: rowA; anchors.centerIn: parent; spacing: 7
                            Simbolo {
                                visible: !!chip.icNome
                                anchors.verticalCenter: parent.verticalCenter
                                nome: chip.icNome; tam: 16
                                cor: chip.primeiro ? Tema.onPri : Tema.pri
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.nome; font.pixelSize: 13
                                font.weight: chip.primeiro ? Font.DemiBold : Font.Medium
                                color: chip.primeiro ? Tema.onPri : Tema.texto
                            }
                        }
                        MouseArea { id: mA; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.atalho(modelData.chave) }
                        Accessible.role: Accessible.Button; Accessible.name: modelData.nome
                    }
                }
            }
        }
    }
}
