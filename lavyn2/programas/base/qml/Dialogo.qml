// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Diálogo do kit: véu, cartão no meio, título, texto, os campos e os botões (Cancelar + o principal).
// Uso: Dialogo { id: d; titulo: "…"; confirmar: qsTr("Salvar"); onAceito: …; Campo {…} }  e  d.abrir()
Item {
    id: d
    property string titulo
    property string texto
    property string confirmar: qsTr("Confirmar")
    property string cancelar: qsTr("Cancelar")            // vazio: só o botão principal
    property bool podeConfirmar: true               // false: o principal fica apagado (falta algo nos campos)
    property bool perigo: false                     // apagar, parar no meio…: o principal em vermelho
    property bool fecharAoAceitar: true
    property int largura: 440                       // listas grandes (fusos, layouts) pedem 520
    property Item fundoVidro: null
    default property alias campos: lugar.data
    signal aceito()
    signal cancelado()                              // Cancelar, Esc ou clique fora (não ao aceitar)
    property bool aberto: false
    // M3E (10/12): com uma origem (retângulo em coordenadas do diálogo, ex.: o evento clicado), o cartão cresce dali
    // até o meio e volta para lá ao fechar (container transform); sem origem, o abrir de sempre
    property rect origem: Qt.rect(0, 0, 0, 0)
    readonly property bool temOrigem: origem.width > 0 && Kit.molas
    property real k: aberto ? 1 : 0
    Behavior on k { NumberAnimation { duration: d.temOrigem ? Kit.tEspLenta : 0; easing.type: Easing.BezierSpline
                                      easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspLenta) } }
    function abrir(): void { aberto = true; cartao.forceActiveFocus() }
    function fechar(): void { aberto = false }
    function cancelar_(): void { if (aberto) { aberto = false; cancelado() } }
    anchors.fill: parent
    visible: veu.opacity > 0.01
    z: 100
    Item {
        id: veu
        anchors.fill: parent
        readonly property real raio: Window.window && Window.window.raio !== undefined ? Math.max(0, Window.window.raio) : 0
        readonly property bool doTopo: d.aberto && d.mapToItem(null, 0, 0).y < 1
        opacity: d.aberto ? 1 : 0
        Behavior on opacity { OpacityAnimator { duration: d.aberto ? 200 : 150 } }
        VidroLocal {
            anchors.fill: parent; radius: veu.raio; fonte: d.fundoVidro; estatico: true; borda: false
            cor: "black"; veu: 0.34; visible: !!d.fundoVidro
        }
        Rectangle {
            anchors.fill: parent
            visible: !d.fundoVidro
            color: "black"; opacity: 0.32
            bottomLeftRadius: veu.raio; bottomRightRadius: veu.raio
            topLeftRadius: veu.doTopo ? veu.raio : 0; topRightRadius: veu.doTopo ? veu.raio : 0
            antialiasing: true
        }
        MouseArea { anchors.fill: parent; onClicked: d.cancelar_() }
    }
    Rectangle {
        id: cartao
        width: Math.min(d.largura, d.width - 48)
        height: col.implicitHeight + 48
        anchors.centerIn: parent
        radius: Kit.m.dialogo
        color: Ponte.papelMica !== "" ? "transparent" : Kit.dialogo
        layer.enabled: visible && opacity > 0.01 && !Ponte.software
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowOpacity: Tema.escuro ? 0.55 : 0.22; shadowVerticalOffset: 8; shadowColor: "#000000"; autoPaddingEnabled: true }
        Item {
            anchors.fill: parent; visible: Ponte.papelMica !== ""; z: -1
            layer.enabled: visible && !Ponte.software; layer.effect: Recorte { raio: cartao.radius }
            Image {
                x: (parent.width - width) / 2; y: (parent.height - height) / 2
                width: Math.max(Screen.width, parent.width); height: Math.max(Screen.height, parent.height)
                source: Ponte.papelMica; smooth: true; asynchronous: true; cache: true; fillMode: Image.Stretch
            }
            Rectangle { anchors.fill: parent; radius: cartao.radius; color: Kit.alfa(Kit.dialogo, Tema.escuro ? 0.82 : 0.84) }
            Rectangle { anchors.fill: parent; radius: cartao.radius; color: "transparent"; border.width: 1; border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.55) }
        }
        opacity: d.aberto ? 1 : 0
        scale: d.aberto ? 1 : d.temOrigem ? Math.max(0.2, Math.min(1, d.origem.width / Math.max(1, width))) : 0.92
        transform: Translate {
            x: d.temOrigem ? (d.origem.x + d.origem.width / 2 - d.width / 2) * (1 - Math.min(1, d.k)) : 0
            y: d.temOrigem ? (d.origem.y + d.origem.height / 2 - d.height / 2) * (1 - Math.min(1, d.k)) : 0
        }
        Behavior on opacity { OpacityAnimator { duration: d.aberto ? 200 : 150 } }
        Behavior on scale { NumberAnimation {
            duration: d.aberto ? (Kit.molas ? Kit.tEspPadrao : 200) : 150
            easing.type: d.aberto && Kit.molas ? Easing.BezierSpline : d.aberto ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: d.aberto ? (Kit.molas ? Kit.curvaEsp(Kit.curvaEspPadrao) : []) : Curvas.fechar.concat([1, 1])
        } }
        Keys.onEscapePressed: d.cancelar_()
        MouseArea { anchors.fill: parent }                 // o clique no cartão não fecha
        Column {
            id: col
            x: 24; y: 24; width: parent.width - 48
            spacing: 14
            Text { width: parent.width; text: d.titulo; color: Tema.texto; font.pixelSize: 22; wrapMode: Text.Wrap }
            Text { width: parent.width; text: d.texto; visible: !!d.texto; color: Tema.sub; font.pixelSize: 13; wrapMode: Text.Wrap }
            Column { id: lugar; width: parent.width; spacing: 10 }
            Row {
                anchors.right: parent.right
                spacing: 8
                Botao { texto: d.cancelar; visible: !!d.cancelar; tipo: "plano"; onClicado: d.cancelar_() }
                Botao { texto: d.confirmar; tipo: "cheio"; enabled: d.podeConfirmar
                        corFundo: d.perigo ? Kit.erro : Tema.pri; corTexto: d.perigo ? (Tema.escuro ? "#690005" : "white") : Tema.onPri
                        onClicado: { d.aceito(); if (d.fecharAoAceitar) d.fechar() } }
            }
        }
    }
}
