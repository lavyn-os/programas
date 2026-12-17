// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Estado vazio, sem internet, erro ou "pronto" — alinhado à Padronagem Única 2.0 (Pranchas 1 e 2):
// cartão limpo uniforme (Kit.cartao) com borda sutil 1 px; quando não há objeto 3D pronto, usa composição luminosa
// com placa em degradê + vidro translúcido + insígnia (fim das bolonas vazias chapadas).
Item {
    id: v
    property string titulo
    property string texto
    property string simbolo
    property int variante: 0
    property bool compacto: false
    property bool esperando: false
    property url objeto
    property Component desenho: null
    property int quadros: 1
    property int quadroL: 320
    property int quadroA: 240
    property string cor: "azul"
    property color fundo: Kit.cartao          // o fundo do cartão (as Configurações usam o violeta quase branco, 17/12)
    property var sugestoes: []
    property string rotuloSugestoes: qsTr("Comece com um destes:")
    property real topPadding: 0
    property real bottomPadding: 0
    property real spacing: 8
    signal sugestao(int i)
    default property alias acoes: lugar.data
    readonly property alias larguraAcoes: colT.width
    readonly property bool deLado: !compacto && width >= 520
    readonly property bool temObjeto: !!objeto.toString()
    readonly property bool temDesenho: desenho !== null
    width: parent ? parent.width : 400
    implicitHeight: topPadding + cartao.height + bottomPadding

    property real _p: 0
    NumberAnimation on _p { id: montar; from: 0; to: 1; duration: Tema.animar ? 900 : 1; running: false }
    function _etapa(a, b) { return Math.max(0, Math.min(1, (v._p - a) / (b - a))) }
    function tocar() { montar.restart(); if (temObjeto) obj.tocar(); if (des.item && des.item.tocar) des.item.tocar() }
    Component.onCompleted: tocar()
    onVisibleChanged: if (visible) tocar()

    Rectangle {
        id: cartao
        y: v.topPadding
        width: parent.width
        height: v.deLado ? Math.max(v.compacto ? 200 : 250, colT.implicitHeight + 56)
                         : arte.height + colT.implicitHeight + 56
        radius: Math.max(20, Kit.raioCartao)
        color: v.fundo
        opacity: v._etapa(0, 0.25)
        Item {
            id: arte
            width: v.deLado ? Math.min(v.compacto ? 200 : 280, parent.width * 0.36) : Math.min(240, parent.width - 32)
            height: Math.round(width * 3 / 4)
            x: v.deLado ? 20 : (parent.width - width) / 2
            y: v.deLado ? (parent.height - height) / 2 : 20
            Loader {
                id: des
                active: v.temDesenho && !v.temObjeto
                anchors.fill: parent; anchors.margins: 12
                sourceComponent: v.desenho
                readonly property real e: v._etapa(0.15, 0.5)
                opacity: e; scale: 0.7 + 0.3 * e
            }
            // Composição luminosa (Prancha 2 Opção A) quando não há objeto 3D nem desenho próprio
            Item {
                visible: !v.temObjeto && !v.temDesenho
                anchors.centerIn: parent
                width: Math.min(148, arte.width * 0.78); height: Math.round(width * 0.82)
                readonly property real e: v._etapa(0.15, 0.55)
                opacity: e; scale: 0.75 + 0.25 * e
                Rectangle {
                    anchors.centerIn: parent; anchors.verticalCenterOffset: parent.height * 0.44
                    width: parent.width * 0.64; height: 10; radius: 5
                    color: Kit.alfa(Kit.corForte(v.cor), Tema.escuro ? 0.24 : 0.14)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.84; height: parent.height * 0.80; radius: 18
                    color: Tema.escuro ? "#2B2F38" : "#FFFFFF"
                    border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.14 : 0.08)
                    Rectangle {
                        x: 10; y: 10; width: parent.width - 20; height: parent.height * 0.50; radius: 12
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Kit.corForte(v.cor) }
                            GradientStop { position: 1; color: Kit.misturar(Kit.corForte(v.cor), Tema.secCont, 0.45) }
                        }
                    }
                    Rectangle { x: 10; y: parent.height * 0.68; width: parent.width - 36; height: 6; radius: 3; color: Kit.alfa(Kit.corForte(v.cor), 0.24) }
                    Rectangle { x: 10; y: parent.height * 0.80; width: parent.width - 56; height: 5; radius: 2.5; color: Kit.alfa(Tema.texto, 0.12) }
                }
                Rectangle {
                    visible: !!v.simbolo
                    width: 38; height: 38; radius: 19
                    x: parent.width - 34; y: -2
                    color: Kit.corForte("laranja")
                    border.width: 2; border.color: Tema.escuro ? "#2B2F38" : "#FFFFFF"
                    Simbolo { anchors.centerIn: parent; nome: v.simbolo; tam: 18; cor: "#FFFFFF" }
                }
            }
            ObjetoReal {
                id: obj
                visible: v.temObjeto
                anchors.fill: parent
                folha: v.objeto; quadros: v.quadros; colunas: Math.min(8, v.quadros); quadroL: v.quadroL; quadroA: v.quadroA; fps: 15
                opacity: v._etapa(0.1, 0.4)
            }
        }
        Column {
            id: colT
            readonly property real e: v._etapa(0.45, 1)
            opacity: e
            transform: Translate { y: 12 * (1 - colT.e) }
            x: v.deLado ? arte.x + arte.width + 24 : 24
            y: v.deLado ? (parent.height - height) / 2 : arte.y + arte.height + 16
            width: parent.width - x - (v.deLado ? 28 : 24)
            spacing: v.spacing
            readonly property int alinhar: v.deLado ? Text.AlignLeft : Text.AlignHCenter
            Text { width: parent.width; visible: !!v.titulo; text: v.titulo; color: Tema.texto; wrapMode: Text.Wrap
                   horizontalAlignment: colT.alinhar; font.pixelSize: v.compacto ? 18 : 22; font.weight: Font.DemiBold }
            Text { width: parent.width; visible: !!v.texto; text: v.texto; color: Tema.sub; font.pixelSize: 14; wrapMode: Text.Wrap
                   horizontalAlignment: colT.alinhar }
            ProgressoOnda { visible: v.esperando; x: v.deLado ? 0 : (parent.width - width) / 2; width: 200; indefinido: true; andando: visible }
            Item { width: 1; height: 4; visible: v.sugestoes.length > 0 }
            Text { visible: v.sugestoes.length > 0; width: parent.width; horizontalAlignment: colT.alinhar
                   text: v.rotuloSugestoes; color: Tema.pri; font.pixelSize: 13; font.weight: Font.DemiBold }
            Flow {
                visible: v.sugestoes.length > 0
                width: parent.width; spacing: 8
                layoutDirection: Qt.LeftToRight
                Repeater {
                    model: v.sugestoes
                    Rectangle {
                        required property var modelData
                        required property int index
                        height: 38; radius: 19; width: rs.implicitWidth + 28
                        color: ms.containsMouse ? Tema.secCont : Kit.cartao
                        border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.14 : 0.08)
                        Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
                        Row { id: rs; anchors.centerIn: parent; spacing: 6
                            Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: "list-add-symbolic"; tam: 16; cor: Tema.pri }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData; color: Tema.texto; font.pixelSize: 13; font.weight: Font.Medium } }
                        MouseArea { id: ms; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: v.sugestao(index) }
                        Accessible.role: Accessible.Button; Accessible.name: modelData
                    }
                }
            }
            Item { width: 1; height: 4; visible: lugar.children.length > 0 }
            Row { id: lugar; x: v.deLado ? 0 : (parent.width - width) / 2; spacing: 8; visible: children.length > 0 }
        }
    }
}
