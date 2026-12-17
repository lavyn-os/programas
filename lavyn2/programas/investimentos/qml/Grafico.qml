// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Gráfico simples de linha nas cores do tema: a linha na cor principal, a área embaixo bem clara, o maior e o menor
// valor à esquerda e as datas da ponta embaixo. pontos: [{d: "texto", v: número}]
Item {
    id: g
    property var pontos: []
    property var formatar: (v) => String(v)
    implicitHeight: 200
    readonly property var vals: pontos.map(p => p.v)
    readonly property real maior: vals.length ? Math.max.apply(null, vals) : 1
    readonly property real menor: vals.length ? Math.min.apply(null, vals) : 0
    readonly property real folga: (maior - menor) * 0.08 || Math.abs(maior) * 0.02 || 1
    readonly property real topo: maior + folga
    readonly property real base: menor - folga
    readonly property real esquerda: 4
    readonly property real alturaArea: height - 26
    onPontosChanged: tela.requestPaint()
    onWidthChanged: tela.requestPaint()
    onHeightChanged: tela.requestPaint()
    Connections { target: Tema; function onMudou() { tela.requestPaint() } ignoreUnknownSignals: true }

    Canvas {
        id: tela
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: g.alturaArea
        onPaint: {
            const c = getContext("2d")
            c.reset()
            const n = g.pontos.length
            // linhas de guia bem fracas
            c.strokeStyle = Kit.alfa(Tema.texto, 0.08); c.lineWidth = 1
            for (let k = 0; k < 3; ++k) { const y = Math.round(height * k / 2) + 0.5; c.beginPath(); c.moveTo(0, y); c.lineTo(width, y); c.stroke() }
            if (n < 2) return
            const xp = (i) => g.esquerda + (width - g.esquerda * 2) * i / (n - 1)
            const yp = (v) => height - (v - g.base) / (g.topo - g.base) * height
            c.beginPath()
            c.moveTo(xp(0), yp(g.pontos[0].v))
            for (let i = 1; i < n; ++i) c.lineTo(xp(i), yp(g.pontos[i].v))
            c.lineTo(xp(n - 1), height); c.lineTo(xp(0), height); c.closePath()
            c.fillStyle = Kit.alfa(Tema.pri, 0.12); c.fill()
            c.beginPath()
            c.moveTo(xp(0), yp(g.pontos[0].v))
            for (let i = 1; i < n; ++i) c.lineTo(xp(i), yp(g.pontos[i].v))
            c.strokeStyle = Tema.pri; c.lineWidth = 2; c.lineJoin = "round"; c.stroke()
            // o último ponto
            c.beginPath(); c.arc(xp(n - 1), yp(g.pontos[n - 1].v), 4, 0, Math.PI * 2); c.fillStyle = Tema.pri; c.fill()
        }
    }
    Text { x: 8; y: 4; text: g.vals.length ? g.formatar(g.maior) : ""; color: Tema.sub; font.pixelSize: 12 }
    Text { x: 8; y: g.alturaArea - height - 4; text: g.vals.length ? g.formatar(g.menor) : ""; color: Tema.sub; font.pixelSize: 12 }
    Text { anchors { left: parent.left; bottom: parent.bottom } text: g.pontos.length ? g.pontos[0].d : ""; color: Tema.sub; font.pixelSize: 12 }
    Text { anchors { right: parent.right; bottom: parent.bottom } text: g.pontos.length ? g.pontos[g.pontos.length - 1].d : ""; color: Tema.sub; font.pixelSize: 12 }
}
