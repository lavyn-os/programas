// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Popup / Notificação Especial 3D Realista estilo iOS (conexão de fones/AirPods, pendrive, câmera ou celular).
// Toca a ação 3D do ObjetoReal uma única vez ao surgir e assenta (0% CPU parado); em modo software (< 800 MB)
// já exibe o quadro final nítido com zero desperdício de memória.
Rectangle {
    id: p
    property string categoria: qsTr("DISPOSITIVO CONECTADO")
    property string titulo: ""
    property string subtitulo: ""
    property bool conectado: true
    property url objeto
    property int quadros: 1
    property int colunas: Math.min(8, quadros)
    property int quadroL: 320
    property int quadroA: 240
    property int fps: 26
    // Lista opcional de medidores técnicos: [{ rotulo: "Fones", valor: 1.0, texto: "100%" }, ...]
    // Usa sempre barra linear reta fina em pílula (5 px, OutCubic, sem onda nem mola).
    property var medidores: []
    property string acao: qsTr("Abrir")
    property string acaoSecundaria: ""
    property bool compacto: false          // true = Notificação especial horizontal compacta; false = Card estilo AirPods
    signal acionado()
    signal secundaria()
    signal fechado()

    function tocar() {
        obj.tocar()
        if (Tema.animar && !Ponte.software) surgir.restart()
    }
    function definirQuadro(q) { obj.parar(); obj.quadro = q }

    width: compacto ? 436 : 356
    height: compacto ? Math.max(92, colCompacta.implicitHeight + 28) : colCheia.implicitHeight + 40
    radius: compacto ? 24 : 30
    color: Tema.escuro ? "#191D25" : "#FFFFFF"
    border.width: 1
    border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.10) : Kit.alfa(Tema.texto, 0.08)
    clip: false

    layer.enabled: visible && !Ponte.software
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 1.0
        shadowOpacity: Tema.escuro ? 0.56 : 0.22
        shadowVerticalOffset: 10
        shadowColor: "#000000"
        autoPaddingEnabled: true
    }

    NumberAnimation on scale { id: surgir; running: false; from: 0.94; to: 1.0; duration: 240; easing.type: Easing.OutCubic }

    // ── Modo Card Completo (estilo AirPods conectado) ──
    Column {
        id: colCheia
        visible: !p.compacto
        x: 24; y: 20; width: p.width - 48
        spacing: 10

        Item {
            width: parent.width; height: 28
            Rectangle {
                height: 26; width: rowCat.implicitWidth + 20; radius: 13
                anchors.verticalCenter: parent.verticalCenter
                color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.06) : Kit.alfa(Tema.texto, 0.05)
                Row {
                    id: rowCat
                    anchors.centerIn: parent; spacing: 7
                    Rectangle {
                        visible: p.conectado
                        width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter
                        color: "#2EAD5B"
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: p.categoria; color: Tema.sub
                        font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 0.9
                    }
                }
            }
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 28; height: 28; radius: 14
                color: mxF.containsMouse ? (Tema.escuro ? Qt.rgba(1, 1, 1, 0.12) : Kit.alfa(Tema.texto, 0.08))
                                         : (Tema.escuro ? Qt.rgba(1, 1, 1, 0.06) : Kit.alfa(Tema.texto, 0.04))
                Simbolo { anchors.centerIn: parent; nome: "window-close-symbolic"; tam: 13; cor: Tema.sub }
                MouseArea { id: mxF; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.fechado() }
            }
        }

        // Palco 3D limpo de estúdio (preserva a sombra natural real do objeto)
        Item {
            width: parent.width; height: 176
            // sem o círculo atrás (criador, 17/12/2026): a ilustração fica solta
            ObjetoReal {
                id: obj
                visible: !!p.objeto.toString() && !p.compacto
                anchors.centerIn: parent
                width: 228; height: 171
                folha: p.objeto; quadros: p.quadros; colunas: p.colunas
                quadroL: p.quadroL; quadroA: p.quadroA; fps: p.fps
            }
        }

        Column {
            width: parent.width; spacing: 4
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                text: p.titulo; color: Tema.texto; font.pixelSize: 21; font.weight: Font.DemiBold
                font.letterSpacing: -0.4
            }
            Text {
                visible: !!p.subtitulo
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; lineHeight: 1.2
                text: p.subtitulo; color: Tema.sub; font.pixelSize: 13
            }
        }

        // Medidores lineares retos (bateria dos fones/estojo ou espaço em disco)
        Column {
            visible: (p.medidores || []).length > 0
            width: parent.width; spacing: 8; topPadding: 2
            Repeater {
                model: p.medidores || []
                Item {
                    required property var modelData
                    width: parent.width; height: 22
                    Text {
                        x: 0; anchors.verticalCenter: parent.verticalCenter
                        text: modelData.rotulo || ""; color: Tema.sub; font.pixelSize: 12; font.weight: Font.Medium
                    }
                    Rectangle {
                        x: 68; width: parent.width - 118; height: 5; radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.12) : Kit.alfa(Tema.texto, 0.09)
                        Rectangle {
                            width: Math.max(5, parent.width * Math.max(0, Math.min(1, modelData.valor || 0)))
                            height: 5; radius: 2.5
                            color: modelData.alerta ? Kit.erro : Tema.pri
                            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        }
                    }
                    Text {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: modelData.texto || ""; color: Tema.texto; font.pixelSize: 12; font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }

        Item { width: 1; height: 2 }

        Row {
            width: parent.width; spacing: 8
            Botao {
                visible: !!p.acaoSecundaria
                tipo: "tonal"
                width: (parent.width - 8) / 2
                implicitHeight: 42
                texto: p.acaoSecundaria
                onClicado: p.secundaria()
            }
            Botao {
                visible: !!p.acao
                tipo: "cheio"
                width: p.acaoSecundaria ? (parent.width - 8) / 2 : parent.width
                implicitHeight: 42
                texto: p.acao
                onClicado: p.acionado()
            }
        }
    }

    // ── Modo Notificação Especial 3D Compacta ──
    Item {
        id: boxCompacto
        visible: p.compacto
        anchors.fill: parent
        Item {
            id: miniPalco
            x: 14; anchors.verticalCenter: parent.verticalCenter; width: 76; height: 60
            Rectangle {
                anchors.centerIn: parent; width: 64; height: 64; radius: 32
                color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.05) : Kit.misturar("#FFFFFF", Tema.pri, 0.05)
            }
            ObjetoReal {
                visible: !!p.objeto.toString() && p.compacto
                anchors.fill: parent
                folha: p.objeto; quadros: p.quadros; colunas: p.colunas
                quadroL: p.quadroL; quadroA: p.quadroA; fps: p.fps
                Component.onCompleted: if (visible) Qt.callLater(tocar)
            }
        }
        Column {
            id: colCompacta
            x: 100; anchors.verticalCenter: parent.verticalCenter
            width: p.width - 100 - (btC.visible ? btC.width + 24 : 18)
            spacing: 3
            Row {
                spacing: 6
                Rectangle {
                    visible: p.conectado; width: 6; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter
                    color: "#2EAD5B"
                }
                Text { text: p.categoria; color: Tema.sub; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 0.7 }
            }
            Text { width: parent.width; elide: Text.ElideRight; text: p.titulo; color: Tema.texto; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text { visible: !!p.subtitulo; width: parent.width; elide: Text.ElideRight; text: p.subtitulo; color: Tema.sub; font.pixelSize: 13 }
        }
        Botao {
            id: btC
            visible: !!p.acao
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            tipo: "cheio"; implicitHeight: 34
            texto: p.acao
            onClicado: p.acionado()
        }
    }
}
