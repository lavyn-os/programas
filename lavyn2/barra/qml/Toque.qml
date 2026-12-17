// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Ondulação: nasce onde o cursor apertou, enche a forma e se dissolve ao soltar (docs/movimento-chromeos.md, item 5)
// M3 Expressive (10/12): camada de estado TONAL (cor de destaque, nunca contorno) no passar/foco/arrasto, onda com brilho
// leve (sparkle) e "raioVivo": a forma que se transforma ao apertar (mola rápida), para quem quiser usar no fundo
Item {
    id: eu
    property real raio: height / 2
    property bool apertado: false
    property point onde: Qt.point(width / 2, height / 2)
    property bool dentro: false
    property bool foco: false
    property bool arrastando: false
    readonly property bool m3e: Tema.expressivo && Tema.animar && !Tema.minimo
    // apertado: o canto fecha um pouco (pílula → quadrado arredondado), volta suave com OutCubic
    property real raioVivo: m3e && Tema.efEsticar && apertado ? Math.min(raio, height * 0.3) : raio
    Behavior on raioVivo { enabled: eu.m3e; NumberAnimation { duration: Tema.quique ? Curvas.tMolaRapida : Curvas.tRapido; easing.type: Easing.BezierSpline; easing.bezierCurve: Tema.quique ? Curvas.molaRapida : Curvas.semQuiqueRapida } }
    anchors.fill: parent
    readonly property bool viva: onda.opacity > 0.01
    onApertadoChanged: {
        if (apertado) { sumir.stop(); onda.opacity = 0.12; cresce.restart(); if (m3e && Tema.efBrilhoToque && !Ponte.software) brilho.restart() }
        else sumir.restart()
    }
    Rectangle {                     // camada de estado tonal (M3: 8 % passar, 10 % foco, 16 % arrasto)
        anchors.fill: parent; radius: eu.raioVivo
        color: eu.m3e ? Tema.pri : Tema.texto
        opacity: eu.arrastando ? 0.16 : eu.foco ? 0.10 : eu.dentro ? 0.08 : 0
        Behavior on opacity { OpacityAnimator { duration: Curvas.tRapido; easing.type: Easing.BezierSpline; easing.bezierCurve: Curvas.efeito } }
    }
    Item {
        anchors.fill: parent
        visible: eu.viva
        layer.enabled: eu.viva && !Ponte.software
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mascara }
        Rectangle {
            id: onda
            readonly property real maior: 2 * Math.hypot(Math.max(eu.onde.x, eu.width - eu.onde.x),
                                                          Math.max(eu.onde.y, eu.height - eu.onde.y))
            property real parte: 0
            width: Ponte.software ? eu.width : maior * parte; height: Ponte.software ? eu.height : width
            radius: Ponte.software ? eu.raio : width / 2
            x: Ponte.software ? 0 : eu.onde.x - width / 2; y: Ponte.software ? 0 : eu.onde.y - height / 2
            color: eu.m3e ? Tema.pri : Tema.texto; opacity: 0
            NumberAnimation on parte { id: cresce; running: false; from: 0.05; to: 1; duration: Curvas.tOnda
                easing.type: Easing.BezierSpline; easing.bezierCurve: Curvas.entrar }
            OpacityAnimator on opacity { id: sumir; running: false; to: 0; duration: Curvas.tOnda }
        }
        // brilho: poucos pontinhos claros que acendem na frente da onda e se apagam (discreto, sem cor nova)
        Repeater {
            model: eu.m3e && Tema.efBrilhoToque && !Ponte.software ? 7 : 0
            Rectangle {
                required property int index
                readonly property real ang: index * 2.39996 + 0.7
                readonly property real dist: onda.width / 2 * (0.55 + 0.4 * ((index * 37) % 10) / 10)
                x: eu.onde.x + Math.cos(ang) * dist - 1.5; y: eu.onde.y + Math.sin(ang) * dist - 1.5
                width: 3; height: 3; radius: 1.5; color: Tema.onPri
                opacity: brilhoV.v * (index % 2 ? 0.55 : 0.35)
            }
        }
        QtObject { id: brilhoV; property real v: 0 }
        SequentialAnimation {
            id: brilho
            NumberAnimation { target: brilhoV; property: "v"; from: 0; to: 1; duration: Curvas.tOnda * 0.3 }
            NumberAnimation { target: brilhoV; property: "v"; to: 0; duration: Curvas.tOnda * 0.7; easing.type: Easing.BezierSpline; easing.bezierCurve: Curvas.efeito }
        }
    }
    Rectangle { id: mascara; anchors.fill: parent; radius: eu.raioVivo; visible: false; layer.enabled: eu.viva && !Ponte.software }
}
