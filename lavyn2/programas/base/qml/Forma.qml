// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// As formas do Material 3 Expressive (as "primitivas"): círculo, biscoito de 4, 6, 7, 9 e 12 lados, trevo, flor,
// sol (borda ondulada) e quadrado suave. Ao trocar de "tipo", a forma se transforma na outra com mola (morph).
// "pilula" ocupa a caixa toda (estádio): círculo ↔ biscoito ↔ pílula se transformam uma na outra.
// tipoAlongado: a forma que vale quando a caixa fica comprida (largura/altura > 1,4), ex.: um biscoito que vira
// pílula ao esticar com a janela; a troca também é um morph.
// Uso: Forma { tipo: "biscoito9"; cor: Tema.cont; width: 96; height: 96 }
Item {
    id: f
    property string tipo: "circulo"
    property color cor: Tema.cont
    property real giro: 0                       // graus; gira a forma (as ilustrações usam devagar)
    // as receitas: lados (ondas na borda) e o fundo das ondas (0 = círculo)
    // Regra oficial 13/12: proibido formato "biscoito"/recortado em telas, insígnias e cartões; tipos legados mapeiam para círculo ou squircle limpo.
    readonly property var receitas: ({
        circulo: [0, 0], flor: [0, 0], sol: [0, 0],
        quadrado: [4, 0], biscoito4: [4, 0], biscoito6: [4, 0], biscoito7: [4, 0], biscoito9: [4, 0],
        biscoito12: [4, 0], trevo: [4, 0], pilula: [1, 0]
    })
    property string tipoAlongado: ""
    readonly property string tipoEfetivo: tipoAlongado && height > 0 && (width / height > 1.4 || height / width > 1.4) ? tipoAlongado : tipo
    // a forma de antes e a de agora, misturadas por "passo" (0 → 1) quando o tipo muda
    property string _antes: tipoEfetivo
    property string _agora: tipoEfetivo
    // 16/12: mola de verdade (Mola.qml); antes o "0 e logo 1" no mesmo instante fazia a troca acontecer sem animar
    readonly property real passo: molaPasso.valor
    Mola { id: molaPasso; alvo: 1; ritmo: "rapida"; quique: f.mola; precisao: 0.002 }
    onTipoEfetivoChanged: { if (tipoEfetivo === _agora) return; _antes = _agora; _agora = tipoEfetivo; molaPasso.saltar(0); molaPasso.alvo = 1 }
    property bool mola: false                   // só a forma principal da tela quica; as outras vão em OutCubic limpo
    // distância do centro até a borda de um estádio (pílula) na caixa toda, na direção th, em unidades de R
    function estadio(th: real, R: real): real {
        let c = Math.cos(th), s = Math.sin(th), A = width / 2, B = height / 2
        if (B > A) { const x = c; c = s; s = x; const y = A; A = B; B = y }
        const d = A - B
        if (Math.abs(s) > 1e-6) { const r1 = B / Math.abs(s); if (Math.abs(r1 * c) <= d) return r1 / R }
        const D = c >= 0 ? d : -d, cd = c * D
        return (cd + Math.sqrt(Math.max(0, cd * cd - D * D + B * B))) / R
    }
    function raio(nome: string, t: real, th: real, R: real): real {
        if (nome === "pilula") return estadio(th, R)
        const r = receitas[nome] || receitas.circulo
        if (!r[0]) return 1
        if (nome === "quadrado" || nome.startsWith("biscoito") || nome === "trevo") {
            const c = Math.abs(Math.cos(t)), s = Math.abs(Math.sin(t))
            return 1 / Math.pow(Math.pow(c, 4) + Math.pow(s, 4), 0.25) * 0.88
        }
        return 1 - r[1] * (0.5 - 0.5 * Math.cos(r[0] * t))
    }
    // fora da pílula a forma não depende do tamanho: os pontos são feitos numa caixa fixa de 100 e só a escala muda
    // ao redimensionar (antes eram 145 pontos refeitos a cada pixel do arraste)
    readonly property bool _naCaixa: _antes === "pilula" || _agora === "pilula"
    readonly property real _escala: _naCaixa ? 1 : Math.min(width, height) / 100
    readonly property real _dx: _naCaixa ? 0 : (width - 100 * _escala) / 2
    readonly property real _dy: _naCaixa ? 0 : (height - 100 * _escala) / 2
    readonly property var pontos: {
        const w = _naCaixa ? width : 100, h = _naCaixa ? height : 100
        if (w <= 0 || h <= 0) return []           // caixa vazia: sem pontos (evita NaN, que nunca "fica igual")
        const n = 144, p = [], cx = w / 2, cy = h / 2, R = Math.min(w, h) / 2
        const g = giro * Math.PI / 180, k = Math.max(0, Math.min(1.15, passo))
        for (let i = 0; i <= n; ++i) {
            const t = 2 * Math.PI * i / n, th = t - Math.PI / 2 + g
            const r = R * ((1 - k) * raio(_antes, t, th, R) + k * raio(_agora, t, th, R))
            p.push(Qt.point(cx + r * Math.cos(th), cy + r * Math.sin(th)))
        }
        return p
    }
    // com placa de vídeo: Shape; sem placa (desenho por software) o Shape do Qt erra ao rolar (desenha por cima do
    // título e some onde devia aparecer), então a forma é pintada num Canvas, que respeita o recorte
    Shape {
        anchors.fill: parent
        visible: !Ponte.software
        preferredRendererType: Shape.CurveRenderer
        transform: [Scale { xScale: f._escala; yScale: f._escala }, Translate { x: f._dx; y: f._dy }]
        ShapePath { strokeColor: "transparent"; fillColor: f.cor; PathPolyline { path: f.pontos } }
    }
    Loader {
        anchors.fill: parent
        active: Ponte.software
        sourceComponent: Canvas {
            onPaint: {
                const g = getContext("2d"), p = f.pontos
                g.reset()
                if (!p.length) return
                g.fillStyle = f.cor
                g.translate(f._dx, f._dy); g.scale(f._escala, f._escala)
                g.beginPath(); g.moveTo(p[0].x, p[0].y)
                for (let i = 1; i < p.length; ++i) g.lineTo(p[i].x, p[i].y)
                g.closePath(); g.fill()
            }
            readonly property var gatilho: [f.pontos, f.cor, f._escala, f._dx, f._dy]
            onGatilhoChanged: requestPaint()
            onCanvasSizeChanged: requestPaint()
        }
    }
}
