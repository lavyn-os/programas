// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// Retângulo com um raio para cada canto (grupos de botões, listas agrupadas). Com placa de vídeo é uma forma (Shape).
// Sem placa (desenho por software) o Shape do Qt erra ao rolar: desenha por cima do título e some onde devia
// aparecer; e o Rectangle com cantos diferentes deixa quinas pretas. Aí o retângulo é pintado num Canvas, que sai certo.
Item {
    id: c
    property color cor: "white"
    property color corBorda: "transparent"
    property real larguraBorda: 0
    property real raioSE: 0       // superior esquerdo
    property real raioSD: 0       // superior direito
    property real raioIE: 0       // inferior esquerdo
    property real raioID: 0       // inferior direito
    readonly property real _max: Math.max(0, Math.min(height / 2, width / 2))
    readonly property real _se: Math.max(0, Math.min(raioSE, _max))
    readonly property real _sd: Math.max(0, Math.min(raioSD, _max))
    readonly property real _ie: Math.max(0, Math.min(raioIE, _max))
    readonly property real _id: Math.max(0, Math.min(raioID, _max))
    Shape {
        anchors.fill: parent
        visible: !Ponte.software
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: c.larguraBorda > 0 ? c.corBorda : "transparent"
            strokeWidth: c.larguraBorda
            fillColor: c.cor
            PathRectangle {
                readonly property real m: c.larguraBorda > 0 ? c.larguraBorda / 2 : 0
                x: m; y: m; width: Math.max(0, c.width - 2 * m); height: Math.max(0, c.height - 2 * m)
                topLeftRadius: Math.max(0, c._se - m); topRightRadius: Math.max(0, c._sd - m)
                bottomLeftRadius: Math.max(0, c._ie - m); bottomRightRadius: Math.max(0, c._id - m)
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: Ponte.software
        sourceComponent: Canvas {
            onPaint: {
                const g = getContext("2d"), w = width, h = height
                const m = c.larguraBorda > 0 ? c.larguraBorda / 2 : 0
                g.reset()
                if (w <= 2 * m || h <= 2 * m) return
                const se = Math.max(0, c._se - m), sd = Math.max(0, c._sd - m)
                const ie = Math.max(0, c._ie - m), id = Math.max(0, c._id - m)
                g.fillStyle = c.cor
                g.beginPath()
                g.moveTo(m + se, m)
                g.lineTo(w - m - sd, m); g.arcTo(w - m, m, w - m, m + sd, sd)
                g.lineTo(w - m, h - m - id); g.arcTo(w - m, h - m, w - m - id, h - m, id)
                g.lineTo(m + ie, h - m); g.arcTo(m, h - m, m, h - m - ie, ie)
                g.lineTo(m, m + se); g.arcTo(m, m, m + se, m, se)
                g.closePath(); g.fill()
                if (c.larguraBorda > 0) {
                    g.strokeStyle = c.corBorda; g.lineWidth = c.larguraBorda; g.stroke()
                }
            }
            // tudo o que muda o desenho num gatilho só
            readonly property var gatilho: [c.cor, c.corBorda, c.larguraBorda, c._se, c._sd, c._ie, c._id, width, height]
            onGatilhoChanged: requestPaint()
            // sem placa, o Canvas troca a superfície ao mudar de tamanho e fica vazio até ser pintado de novo
            onCanvasSizeChanged: requestPaint()
        }
    }
}
