// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// Barra de progresso em onda do Material 3 Expressive: a parte feita é uma onda que corre; um vão; o resto é um
// trilho reto com um pontinho no fim. "indefinido" = a onda anda sozinha, sem porcentagem.
Item {
    id: p
    property real parte: 0
    property bool indefinido: false
    property bool andando: true
    // Regra oficial 13/12: progresso em barra reta limpa em pílula; "onda: true" apenas em áudio/mídia tocando.
    property bool onda: false
    property bool reta: !onda
    implicitWidth: 240; implicitHeight: 16
    readonly property real feito: indefinido ? 0.35 : Math.max(0, Math.min(1, reta ? elastico : visto))
    property real visto: parte
    property real elastico: parte
    Behavior on elastico { enabled: Kit.molas && p.reta; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on visto { enabled: Kit.molas; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    // a janela à vista (minimizada ou escondida não anima) e com placa (no desenho por software a onda fica parada:
    // o Canvas repintava a cada quadro)
    readonly property bool aVista: p.visible && Tema.animar && !Ponte.software
                                   && p.Window.visibility !== Window.Minimized && p.Window.visibility !== Window.Hidden
    readonly property real comp: 28                     // o comprimento de uma onda (px)
    // parada (só mede: espaço livre, uso) = linha reta (criador, 09/12/2026: "ao invés de mola deixe reto")
    // quando onda=true (áudio tocando), a amplitude achata suavemente ao pausar
    property real amp: reta ? 0 : (indefinido || andando) ? height * 0.22 : 0
    Behavior on amp { enabled: Kit.molas && p.onda; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    property real fase: 0
    NumberAnimation on fase { running: p.andando && p.aVista; from: 0; to: 2 * Math.PI; duration: 1200; loops: Animation.Infinite }
    property real deslize: 0
    NumberAnimation on deslize { running: p.indefinido && p.aVista; from: -0.35; to: 1; duration: 1600; loops: Animation.Infinite }
    readonly property real ini: indefinido ? Math.max(0, deslize) : 0
    readonly property real fim: indefinido ? Math.min(1, deslize + feito) : feito
    function yEm(x: real): real { return height / 2 + amp * Math.sin((x / comp) * 2 * Math.PI - fase) }
    // a onda (só no Canvas do modo software, que não anima)
    readonly property var _ondaPontos: {
        if (!Ponte.software) return []
        const r = [], x0 = ini * width, x1 = fim * width
        for (let x = x0; x <= x1; x += 2) r.push(Qt.point(x, yEm(x)))
        if (r.length < 2) r.push(Qt.point(x0, height / 2), Qt.point(x0 + 0.5, height / 2))
        return r
    }
    // com placa: a onda inteira (largura + uma onda) é calculada UMA vez por tamanho; a cada quadro ela só desliza
    // (x) dentro de uma janelinha que mostra de ini a fim, e duas bolinhas fazem as pontas redondas
    readonly property var ondaFixa: {
        const r = [], cy = height / 2, a = amp
        for (let x = -comp; x <= width + comp; x += 2) r.push(Qt.point(x, cy + a * Math.sin((x / comp) * 2 * Math.PI)))
        return r
    }
    // com placa: Shape; sem placa (desenho por software) o Shape do Qt deixa rastro e sai do recorte, então a
    // barra é pintada num Canvas (o mesmo cuidado da Forma e do Canto)
    // reta (opção B aprovada 11/12, lapidada para 5 px em 14/12): pílula cheia de 5 px + vão + trilho claro + pontinho no fim; sem Shape
    Item {
        anchors.fill: parent
        visible: p.reta
        readonly property real iniPx: Math.max(0, p.ini * p.width)
        readonly property real fimPx: Math.max(iniPx, p.fim * p.width)
        readonly property real larguraCheia: Math.max(0, fimPx - iniPx)
        Rectangle { visible: parent.iniPx > 5; x: 0; width: Math.max(0, parent.iniPx - 5); height: 5; radius: 2.5
                    anchors.verticalCenter: parent.verticalCenter; color: Tema.secCont }
        Rectangle { visible: parent.larguraCheia > 0.5; x: parent.iniPx; width: Math.max(5, parent.larguraCheia); height: 5; radius: 2.5
                    anchors.verticalCenter: parent.verticalCenter; color: Tema.pri }
        Rectangle { readonly property real x0: parent.fimPx + (parent.larguraCheia > 0.5 ? 5 : 0)
                    x: x0; width: Math.max(0, p.width - x0); height: 5; radius: 2.5
                    anchors.verticalCenter: parent.verticalCenter; color: Tema.secCont }
    }
    Item {
        anchors.fill: parent
        visible: !Ponte.software && !p.reta
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {                                          // o trilho reto, depois do vão
                strokeColor: Tema.secCont; strokeWidth: 4; capStyle: ShapePath.RoundCap; fillColor: "transparent"
                startX: Math.min(p.width, p.fim * p.width + 8); startY: p.height / 2
                PathLine { x: p.width - 2; y: p.height / 2 }
            }
        }
        Item {
            visible: p.fim > p.ini
            x: p.ini * p.width; width: (p.fim - p.ini) * p.width; height: p.height
            clip: true
            Shape {
                // deslocar = mudar a fase: sin(x/comp·2π − fase) é a mesma onda andada fase/2π·comp
                x: -parent.x + (p.fase / (2 * Math.PI)) * p.comp
                width: p.width; height: p.height
                preferredRendererType: Shape.CurveRenderer   // sem ele a onda sai sem suavização (dente nas curvas)
                ShapePath { strokeColor: Tema.pri; strokeWidth: 4; joinStyle: ShapePath.RoundJoin
                            fillColor: "transparent"; PathPolyline { path: p.ondaFixa } }
            }
        }
        Repeater {                                       // as pontas redondas
            model: p.fim > p.ini ? [p.ini * p.width, p.fim * p.width] : []
            Rectangle { required property real modelData
                        width: 4; height: 4; radius: 2; color: Tema.pri; x: modelData - 2; y: p.yEm(modelData) - 2 }
        }
    }
    Loader {
        anchors.fill: parent
        active: Ponte.software && !p.reta
        sourceComponent: Canvas {
            onPaint: {
                const g = getContext("2d"), cy = height / 2
                g.reset(); g.lineWidth = 4; g.lineCap = "round"; g.lineJoin = "round"
                const x0 = Math.min(width, p.fim * width + 8)
                if (x0 < width - 2) { g.strokeStyle = Tema.secCont; g.beginPath(); g.moveTo(x0, cy); g.lineTo(width - 2, cy); g.stroke() }
                const o = p._ondaPontos
                if (p.fim > p.ini && o.length > 1) {
                    g.strokeStyle = Tema.pri; g.beginPath(); g.moveTo(o[0].x, o[0].y)
                    for (let k = 1; k < o.length; ++k) g.lineTo(o[k].x, o[k].y)
                    g.stroke()
                }
            }
            readonly property var gatilho: [p._ondaPontos, p.fim, p.ini, width, height, Tema.pri, Tema.secCont]
            onGatilhoChanged: requestPaint()
        }
    }
    Rectangle { visible: !p.indefinido && !(p.reta && p.fim > 0.985); x: p.width - 4; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 4; radius: 2; color: Tema.pri }
}
