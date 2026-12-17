// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// Anel de progresso do Material 3 Expressive (timer e foco): a parte feita é uma ONDA que corre enquanto o tempo anda;
// o trilho é liso e fica separado dela por um vão. Parado (pausado, pronto ou sem animações), a onda fica quieta.
Item {
    id: a
    property real parte: 0
    property string texto
    property real espessura: 10
    property bool andando: false                 // o tempo está correndo
    property bool onda: false                    // regra 13/12: onda apenas em casos específicos de mídia/som
    property color cor: Tema.pri
    property color corTrilho: Kit.alfa(cor, Tema.escuro ? 0.22 : 0.14)
    readonly property real r: Math.min(width, height) / 2 - 12
    readonly property real amplitude: onda ? a.r * 0.028 : 0
    readonly property int ondas: Math.max(8, Math.round(a.r * 2 * Math.PI / 34))
    readonly property real vao: (a.espessura * 1.6) / a.r * 180 / Math.PI     // o vão entre a onda e o trilho, em graus
    property real visto: parte
    Behavior on visto { enabled: a.parte > 0.001; NumberAnimation { duration: 1000 } }
    property real fase: 0
    NumberAnimation on fase {
        // para com a janela minimizada ou escondida e no desenho por software (o Canvas repintava a cada quadro)
        running: a.andando && a.visible && Tema.animar && !Ponte.software
                 && a.Window.visibility !== Window.Minimized && a.Window.visibility !== Window.Hidden
        from: 0; to: 2 * Math.PI; duration: 1600; loops: Animation.Infinite
    }
    readonly property real feito: 360 * Math.min(1, Math.max(0, visto))
    // os pontos da onda, de cima (-90°) no sentido do relógio
    readonly property var pontos: {
        const p = [], cx = width / 2, cy = height / 2, passos = Math.max(2, Math.ceil(feito / 3))   // um ponto a cada 3° (máx. 120): liso com o CurveRenderer
        // a onda nasce e morre com altura zero nas pontas (sem degrau)
        for (let i = 0; i <= passos; ++i) {
            const g = -90 + feito * i / passos, rad = g * Math.PI / 180
            const t = i / passos, borda = Math.min(1, Math.min(t, 1 - t) * passos / 6)
            const rr = a.r + a.amplitude * borda * Math.sin(rad * a.ondas + a.fase)
            p.push(Qt.point(cx + rr * Math.cos(rad), cy + rr * Math.sin(rad)))
        }
        return p
    }
    // com placa: Shape; sem placa (desenho por software) o Shape do Qt deixa rastro e sai do recorte: Canvas
    Item {
        anchors.fill: parent
        visible: !Ponte.software
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {                               // o trilho, depois do vão
                strokeColor: a.corTrilho; strokeWidth: a.espessura; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: a.width / 2; centerY: a.height / 2; radiusX: a.r; radiusY: a.r
                    startAngle: -90 + (a.feito > 0 ? a.feito + a.vao : 0)
                    sweepAngle: a.feito > 0 ? Math.max(0, 360 - a.feito - 2 * a.vao) : 360
                }
            }
        }
        Shape {
            anchors.fill: parent
            visible: a.feito > 0.5
            preferredRendererType: Shape.CurveRenderer   // sem ele a onda sai sem suavização (dente nas curvas)
            ShapePath {                               // a onda
                strokeColor: a.cor; strokeWidth: a.espessura; fillColor: "transparent"
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathPolyline { path: a.pontos }
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: Ponte.software
        sourceComponent: Canvas {
            onPaint: {
                const g = getContext("2d"), cx = width / 2, cy = height / 2, rad = Math.PI / 180
                g.reset(); g.lineWidth = a.espessura; g.lineCap = "round"; g.lineJoin = "round"
                const ini = -90 + (a.feito > 0 ? a.feito + a.vao : 0)
                const giro = a.feito > 0 ? Math.max(0, 360 - a.feito - 2 * a.vao) : 360
                if (giro > 0) { g.strokeStyle = a.corTrilho; g.beginPath(); g.arc(cx, cy, a.r, ini * rad, (ini + giro) * rad, false); g.stroke() }
                const o = a.pontos
                if (a.feito > 0.5 && o.length > 1) {
                    g.strokeStyle = a.cor; g.beginPath(); g.moveTo(o[0].x, o[0].y)
                    for (let k = 1; k < o.length; ++k) g.lineTo(o[k].x, o[k].y)
                    g.stroke()
                }
            }
            readonly property var gatilho: [a.pontos, a.feito, a.r, a.espessura, width, height, a.cor, a.corTrilho]
            onGatilhoChanged: requestPaint()
        }
    }
    Text {
        anchors.centerIn: parent
        text: a.texto; color: Tema.texto
        font.pixelSize: a.r * 0.42; font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
    }
}
