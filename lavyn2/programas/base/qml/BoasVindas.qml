// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A apresentação da primeira vez (a do 1.0, apresentacao.py): a ilustração nossa, o que o programa faz em poucas
// linhas e um botão só, "Começar". Aparece uma vez (o mesmo apresentacao.json do 1.0).
// Uso: BoasVindas { objeto: "arte/bloco-folha.png"; quadros: 31; titulo: "…"; texto: "…"; destaques: [["icone", "frase"], …] }
// Desde 03/12/2026 a ilustração do 1.0 (mancha desfocada) não aparece mais: o topo é o objeto realista do programa
// (padrão Blender, folha de 320×240) ou nada. "ilustracao" fica só para não quebrar quem ainda passa o nome.
Item {
    id: b
    property string ilustracao                  // sem efeito desde 03/12 (era a ilustração do 1.0)
    property url objeto                         // a folha do objeto realista
    property int quadros: 1
    property string titulo
    property string texto
    property var destaques: []
    property bool aberto: false
    anchors.fill: parent
    z: 120
    visible: veu.opacity > 0.01
    Timer { interval: 400; running: !Ponte.jaViu(); onTriggered: { Ponte.marcarVisto(); b.aberto = true; cartao.forceActiveFocus(); obj.tocar() } }
    Rectangle {
        id: veu
        anchors.fill: parent; color: "black"
        opacity: b.aberto ? 0.32 : 0
        Behavior on opacity { OpacityAnimator { duration: b.aberto ? 200 : 150 } }
        MouseArea { anchors.fill: parent; onClicked: b.aberto = false }
    }
    Rectangle {
        id: cartao
        width: Math.min(460, b.width - 48); height: col.implicitHeight + 56
        anchors.centerIn: parent
        radius: Kit.raioCartao; color: Kit.lateral
        opacity: b.aberto ? 1 : 0
        scale: b.aberto ? 1 : 0.92
        Behavior on opacity { OpacityAnimator { duration: b.aberto ? 200 : 150 } }
        Behavior on scale { NumberAnimation { duration: b.aberto ? Curvas.tMola : 150; easing.type: Easing.BezierSpline
                                              easing.bezierCurve: b.aberto ? Curvas.mola : Curvas.fechar.concat([1, 1]) } }
        Keys.onEscapePressed: b.aberto = false
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            x: 32; y: 28; width: parent.width - 64
            spacing: 8
            Item {
                visible: !!b.objeto.toString()
                width: parent.width; height: 180
                ObjetoReal { id: obj; anchors.centerIn: parent; width: 240; height: 180; folha: b.objeto; quadros: b.quadros
                             colunas: Math.min(8, b.quadros); quadroL: 320; quadroA: 240; fps: 15 }
            }
            Text { width: parent.width; text: b.titulo; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                   color: Tema.texto; font.pixelSize: 24; font.weight: Font.Medium }
            Text { width: parent.width; text: b.texto; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                   color: Tema.sub; font.pixelSize: 14 }
            Item { width: 1; height: 12 }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Repeater {
                    model: b.destaques
                    Row {
                        required property var modelData
                        spacing: 12
                        Rectangle { width: 32; height: 32; radius: 16; color: Tema.cont
                                    Simbolo { anchors.centerIn: parent; nome: modelData[0]; tam: 16; cor: Tema.onCont } }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: Tema.texto; font.pixelSize: 13 }
                    }
                }
            }
            Item { width: 1; height: 18 }
            Botao { anchors.horizontalCenter: parent.horizontalCenter; texto: qsTr("Começar"); tipo: "cheio"; implicitWidth: 140
                    onClicado: b.aberto = false }
        }
    }
}
