// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Desenho próprio do Viagens (15/12, "crie diferentes designs"): um mapa estilizado — linhas finas de mapa ao fundo,
// a rota pontilhada em curva entre a casa e o destino e um aviãozinho que voa a rota UMA vez e para no destino
// (o único movimento da faixa). Tudo na cor do programa (verde-mar), sem logos e sem mapa de terceiros.
Item {
    id: r
    property string origem: qsTr("Casa")
    property string destino
    property real p: 1                                   // 0 = saindo de casa, 1 = chegou
    implicitHeight: 200
    function tocar() {
        if (Tema.animar && !Ponte.software && width > 0) voo.restart()
        else p = 1
    }
    NumberAnimation { id: voo; target: r; property: "p"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutCubic }

    // a curva (pontos em fração do tamanho): sai embaixo à esquerda, sobe e desce no destino à direita
    readonly property real ax: width * 0.10
    readonly property real ay: height * 0.78
    readonly property real c1x: width * 0.30
    readonly property real c1y: height * 0.02
    readonly property real c2x: width * 0.66
    readonly property real c2y: height * 0.00
    readonly property real bx: width * 0.86
    readonly property real by: height * 0.46
    function ponto(t) {
        const u = 1 - t
        return Qt.point(u * u * u * ax + 3 * u * u * t * c1x + 3 * u * t * t * c2x + t * t * t * bx,
                        u * u * u * ay + 3 * u * u * t * c1y + 3 * u * t * t * c2y + t * t * t * by)
    }
    function direcao(t) {
        const u = 1 - t
        const dx = 3 * u * u * (c1x - ax) + 6 * u * t * (c2x - c1x) + 3 * t * t * (bx - c2x)
        const dy = 3 * u * u * (c1y - ay) + 6 * u * t * (c2y - c1y) + 3 * t * t * (by - c2y)
        return Math.atan2(dy, dx) * 180 / Math.PI
    }

    Canvas {
        id: mapa
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections { target: Tema; function onEscuroChanged() { mapa.requestPaint() } }
        onPaint: {
            const g = getContext("2d"); g.reset()
            const w = width, h = height
            if (w <= 0 || h <= 0) return
            // as linhas do mapa: curvas de nível suaves, bem claras
            g.strokeStyle = Tema.pri; g.lineWidth = 1
            for (let k = 0; k < 5; ++k) {
                g.globalAlpha = 0.07 + 0.02 * (k % 2)
                g.beginPath()
                const y0 = h * (0.18 + k * 0.17)
                g.moveTo(0, y0)
                g.bezierCurveTo(w * 0.25, y0 - h * 0.12, w * 0.55, y0 + h * 0.14, w, y0 - h * 0.04)
                g.stroke()
            }
            // a rota pontilhada
            g.globalAlpha = 0.7; g.lineWidth = 2.5; g.setLineDash([2, 5]); g.lineCap = "round"
            g.beginPath(); g.moveTo(r.ax, r.ay); g.bezierCurveTo(r.c1x, r.c1y, r.c2x, r.c2y, r.bx, r.by); g.stroke()
        }
    }
    // a casa: bolinha vazada
    Rectangle {
        x: r.ax - 7; y: r.ay - 7; width: 14; height: 14; radius: 7
        color: Kit.cartao; border.width: 3; border.color: Tema.pri
    }
    Text { x: Math.max(0, r.ax - width / 2); y: r.ay + 12; text: r.origem; color: Tema.sub; font.pixelSize: 12 }
    // o destino: o alfinete cheio, com o nome
    Rectangle {
        x: r.bx - 11; y: r.by - 11; width: 22; height: 22; radius: 11
        color: Tema.pri
        Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Tema.onPri }
    }
    Text {
        visible: !!r.destino
        width: Math.min(implicitWidth, r.width * 0.4); elide: Text.ElideRight
        x: Math.min(r.width - width, Math.max(0, r.bx - width / 2)); y: r.by + 16
        text: r.destino; color: Tema.texto; font.pixelSize: 13; font.weight: Font.DemiBold
    }
    // o aviãozinho na rota (o ícone aponta para cima: +90° para seguir a curva)
    Simbolo {
        readonly property point pt: r.ponto(Math.min(r.p, 0.94))
        x: pt.x - tam / 2; y: pt.y - tam / 2
        nome: "airplane-mode-symbolic"; tam: 26; cor: Tema.pri
        rotation: r.direcao(Math.min(r.p, 0.94)) + 90
        visible: r.width > 0
    }
}
