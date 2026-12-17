// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// Indicador de carregamento do Material 3 Expressive (10/12/2026): uma forma que GIRA e MUDA de forma (flor de 8,
// biscoito de 5, trevo de 4, pílula…) com a mola de efeito; substitui as rodinhas. Sem animações: fica parado.
Item {
    id: c
    property bool andando: visible
    property color cor: Tema.pri
    property bool comFundo: false                  // a versão "contida": um círculo tonal atrás
    implicitWidth: 48; implicitHeight: 48
    readonly property var formas: [[8, 0.10], [5, 0.16], [4, 0.20], [6, 0.12], [2, 0.18], [9, 0.08]]   // [pontas, fundura]
    property int passo: 0
    property real mistura: 1
    readonly property var de: formas[(passo + formas.length - 1) % formas.length]
    readonly property var para: formas[passo % formas.length]
    readonly property bool _anda: andando && Kit.molas && c.visible
    Timer { interval: 650; repeat: true; running: c._anda; onTriggered: { c.passo++; morfo.restart() } }
    NumberAnimation { id: morfo; target: c; property: "mistura"; from: 0; to: 1; duration: Kit.tEspRapida
                      easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspRapida) }
    Rectangle { visible: c.comFundo; anchors.fill: parent; radius: width / 2; color: Kit.alfa(c.cor, 0.16) }
    Shape {
        id: forma
        anchors.centerIn: parent
        width: c.width * (c.comFundo ? 0.62 : 0.86); height: width
        preferredRendererType: Shape.CurveRenderer
        RotationAnimation on rotation { running: c._anda; from: 0; to: 360; duration: 1600; loops: Animation.Infinite }
        ShapePath {
            fillColor: c.cor; strokeColor: "transparent"
            PathPolyline {
                path: {
                    const pts = [], R = forma.width / 2, n = 72, t = c.mistura
                    for (let i = 0; i <= n; i++) {
                        const a = i / n * 2 * Math.PI
                        const r1 = 1 - c.de[1] * (1 - Math.cos(c.de[0] * a)) / 2
                        const r2 = 1 - c.para[1] * (1 - Math.cos(c.para[0] * a)) / 2
                        const r = R * (r1 * (1 - t) + r2 * t)
                        pts.push(Qt.point(R + r * Math.cos(a), R + r * Math.sin(a)))
                    }
                    return pts
                }
            }
        }
    }
}
