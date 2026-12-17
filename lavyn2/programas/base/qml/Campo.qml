// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Campo de escrever: pílula tonal; com foco, o tom da cor principal
Rectangle {
    id: c
    property alias texto: entrada.text
    property string dica
    property int tamLetra: 13
    property alias entrada: entrada
    property color corTexto: Tema.texto
    property bool senha: false
    property bool mostrarOlho: senha
    property bool revelada: false
    signal confirmado()
    implicitHeight: Math.max(Kit.altura, entrada.implicitHeight + 16)
    implicitWidth: 240
    // M3E: com foco a pílula vira um retângulo de cantos grandes (forma que se transforma); erro = quique para os lados
    property bool erro: false
    radius: entrada.activeFocus && Kit.molas ? Math.min(height / 2, 16) : height / 2
    Behavior on radius { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
    border.width: erro ? 2 : 0
    border.color: Kit.erro
    onErroChanged: if (erro && Kit.molas) tremer.restart()
    transform: Translate { id: desloca }
    SequentialAnimation {
        id: tremer
        NumberAnimation { target: desloca; property: "x"; to: 8; duration: 60; easing.type: Easing.OutCubic }
        NumberAnimation { target: desloca; property: "x"; to: 0; duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEspRapida }
    }
    color: entrada.activeFocus ? Kit.alfa(Tema.pri, Tema.escuro ? 0.16 : 0.13) : Tema.tonal
    Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
    TextInput {
        id: entrada
        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: c.senha && c.mostrarOlho ? 44 : 16
        verticalAlignment: TextInput.AlignVCenter
        color: c.corTexto; font.pixelSize: c.tamLetra
        selectionColor: Kit.alfa(Tema.pri, 0.35); selectedTextColor: c.corTexto
        clip: true
        cursorDelegate: Cursor {}
        echoMode: c.senha && !c.revelada ? TextInput.Password : TextInput.Normal
        onAccepted: c.confirmado()
        Accessible.name: c.dica
    }
    Text {
        anchors.fill: entrada; verticalAlignment: Text.AlignVCenter
        text: c.dica; visible: !entrada.text && !entrada.preeditText
        color: Kit.alfa(c.corTexto, 0.6); font.pixelSize: c.tamLetra; elide: Text.ElideRight
    }
    MouseArea { anchors.fill: parent; anchors.rightMargin: c.senha && c.mostrarOlho ? 40 : 0; cursorShape: Qt.IBeamCursor; onPressed: (m) => { entrada.forceActiveFocus(); m.accepted = false } }
    Item {
        visible: c.senha && c.mostrarOlho
        anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
        width: 32; height: 32
        Image {
            anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36, 36); fillMode: Image.PreserveAspectFit; smooth: true
            scale: mOlhoCampo.pressed && Kit.molas ? 0.86 : 1.0
            Behavior on scale { enabled: Kit.molas; ScaleAnimator { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspRapida) } }
            source: Ponte.simbolo(c.revelada ? "view-conceal-symbolic" : "view-reveal-symbolic", Kit.alfa(c.corTexto, 0.72))
        }
        MouseArea {
            id: mOlhoCampo
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: c.revelada = !c.revelada
        }
    }
}
