// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Um alerta do INMET (30/11/2026): o tom da severidade no fundo, sem contorno; detalhado = riscos e o que fazer
Rectangle {
    id: c
    property var cal
    property var alerta
    property bool detalhado: true
    readonly property color cor: alerta.nivel >= 3 ? "#D32F2F" : alerta.nivel === 2 ? "#F08A00" : "#F5C400"
    width: parent ? parent.width : 300
    implicitHeight: col.implicitHeight + 24
    radius: Kit.raioCartao
    // o tom da severidade misturado à folha (opaco: não se mistura com o cartão de baixo)
    color: Kit.misturar(Kit.fundo, cor, alerta.nivel === 2 ? 0.22 : 0.20)
    Column {
        id: col
        x: 14; y: 12; width: parent.width - 28
        spacing: 6
        Item {
            width: parent.width; height: Math.max(tit.implicitHeight, 18)
            Rectangle { id: ponto; width: 12; height: 12; radius: 6; color: c.cor; anchors.verticalCenter: parent.verticalCenter }
            Text { id: sev; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: String(c.alerta.severidade).toUpperCase(); color: Tema.texto; font.pixelSize: 12; font.weight: Font.DemiBold
                font.letterSpacing: 0.4 }
            Text { id: tit; x: 20; width: parent.width - 20 - sev.width - 8; anchors.verticalCenter: parent.verticalCenter
                text: c.alerta.fenomeno; color: Tema.texto; font.pixelSize: 15; font.weight: Font.Bold; wrapMode: Text.Wrap }
        }
        Texto { width: parent.width; papel: "legenda"; text: qsTr("De %1 até %2").arg(c.cal.quando(c.alerta.inicio)).arg(c.cal.quando(c.alerta.fim))}
        Texto { width: parent.width; papel: "legenda"; text: c.alerta.area }
        Repeater {
            model: c.detalhado ? c.alerta.riscos : []
            Texto { required property string modelData; width: col.width; text: modelData; font.pixelSize: 14 }
        }
        Texto { visible: c.detalhado && c.alerta.instrucoes.length > 0; papel: "secao"; text: qsTr("O QUE FAZER"); topPadding: 4 }
        Repeater {
            model: c.detalhado ? c.alerta.instrucoes : []
            Texto { required property string modelData; width: col.width; text: "•  " + modelData; font.pixelSize: 14 }
        }
        Text {
            text: qsTr("Aviso oficial do INMET"); color: Tema.pri; font.pixelSize: 13; font.weight: Font.DemiBold
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally(c.alerta.link) }
            Accessible.role: Accessible.Link; Accessible.name: text
        }
    }
}
