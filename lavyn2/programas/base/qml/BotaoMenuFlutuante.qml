// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Botão flutuante que vira menu (FAB menu do M3 Expressive, 10/12): o botão redondo de 56 px vira um "fechar" e as
// opções sobem uma a uma, em pílulas, com a mola rápida. Sem animações: as opções só aparecem.
//   BotaoMenuFlutuante { anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
//                        icone: "list-add-symbolic"; itens: [{ texto: qsTr("Pasta"), icone: "folder-new-symbolic" }, …]
//                        onEscolhido: (i) => … }
Item {
    id: fm
    property string icone: "list-add-symbolic"
    property var itens: []
    property bool aberto: false
    signal escolhido(int i)
    width: 56; height: 56
    z: 700
    Shortcut { sequence: "Esc"; enabled: fm.aberto; onActivated: fm.aberto = false }
    Column {
        anchors.right: parent.right; anchors.bottom: botao.top; anchors.bottomMargin: 8
        spacing: 4
        Repeater {
            model: fm.itens
            Rectangle {
                id: op
                required property var modelData
                required property int index
                readonly property int ordem: fm.itens.length - 1 - index        // o mais perto do botão sai primeiro
                anchors.right: parent.right
                height: 56; radius: 28; width: linhaOp.implicitWidth + 40
                color: Tema.pri
                opacity: fm.aberto ? 1 : 0; visible: opacity > 0.01
                scale: fm.aberto || !Kit.molas ? 1 : 0.6
                transformOrigin: Item.Right
                Behavior on opacity { SequentialAnimation {
                    PauseAnimation { duration: fm.aberto && Kit.molas ? op.ordem * 30 : 0 }
                    NumberAnimation { duration: Kit.molas ? Kit.tEfeitoRapido : 0 } } }
                Behavior on scale { enabled: Kit.molas; SequentialAnimation {
                    PauseAnimation { duration: fm.aberto ? op.ordem * 30 : 0 }
                    NumberAnimation { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspRapida) } } }
                Row {
                    id: linhaOp; anchors.centerIn: parent; spacing: 10
                    Simbolo { nome: op.modelData.icone || ""; visible: !!op.modelData.icone; cor: Tema.onPri; tam: 20; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: op.modelData.texto || ""; color: Tema.onPri; font.pixelSize: 15; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { anchors.fill: parent; enabled: fm.aberto; cursorShape: Qt.PointingHandCursor
                            onClicked: { fm.aberto = false; fm.escolhido(op.index) } }
            }
        }
    }
    Rectangle {
        id: botao
        anchors.right: parent.right; anchors.bottom: parent.bottom
        width: 56; height: 56
        // aberto: vira um círculo menor, na cor principal cheia (o "fechar")
        radius: fm.aberto ? 28 : 16
        color: fm.aberto ? Tema.pri : Tema.cont
        Behavior on radius { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        Behavior on color { ColorAnimation { duration: Kit.tEfeitoRapido } }
        Simbolo {
            anchors.centerIn: parent; tam: 24
            nome: fm.aberto ? "window-close-symbolic" : fm.icone
            cor: fm.aberto ? Tema.onPri : Tema.onCont
            rotation: fm.aberto && Kit.molas ? 90 : 0
            Behavior on rotation { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: fm.aberto = !fm.aberto }
    }
}
