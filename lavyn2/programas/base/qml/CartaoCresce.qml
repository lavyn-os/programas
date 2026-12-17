// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Cartão que cresce até a tela (container transform do M3 Expressive, 10/12): a peça de origem (miniatura, evento)
// vira um cartão que cresce com a mola espacial lenta até ocupar a área; ao fechar, encolhe de volta ao lugar da
// origem. Animações desligadas: troca na hora. Reduzidas: mesma curva, sem quique (Kit.curvaEsp).
//   CartaoCresce { anchors.fill: parent; aberto: tela === "ver"; origem: retanguloDaMiniatura; Ver { anchors.fill: parent } }
// origem: retângulo em coordenadas deste item; largura 0 = cresce do meio.
Item {
    id: cc
    property bool aberto: false
    property rect origem: Qt.rect(0, 0, 0, 0)
    property real raioOrigem: 12
    property color cor: Tema.solido
    property bool animar: true                     // false: troca na hora (ex.: chegou pela barra lateral)
    default property alias conteudo: dentro.data
    property real p: aberto ? 1 : 0
    Behavior on p { enabled: cc.animar; NumberAnimation { duration: Kit.molas ? Kit.tEspLenta : 0; easing.type: Easing.BezierSpline
                                      easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspLenta) } }
    visible: aberto || p > 0.001
    readonly property bool parado: p >= 0.999 || !Kit.molas || !animar
    readonly property rect de: origem.width > 0 ? origem : Qt.rect(width * 0.4, height * 0.4, width * 0.2, height * 0.2)
    Rectangle {
        id: caixa
        x: cc.parado ? 0 : cc.de.x * (1 - cc.p)
        y: cc.parado ? 0 : cc.de.y * (1 - cc.p)
        width: cc.parado ? cc.width : cc.de.width + (cc.width - cc.de.width) * cc.p
        height: cc.parado ? cc.height : cc.de.height + (cc.height - cc.de.height) * cc.p
        radius: cc.parado ? 0 : cc.raioOrigem * Math.max(0, 1 - cc.p)
        color: cc.cor
        clip: !cc.parado
        // o conteúdo fica no tamanho final, centrado no cartão: o cartão revela a tela enquanto cresce
        Item {
            id: dentro
            x: (caixa.width - cc.width) / 2; y: (caixa.height - cc.height) / 2
            width: cc.width; height: cc.height
            opacity: Kit.molas ? Math.min(1, Math.max(0, (cc.p - 0.15) / 0.5)) : 1
        }
    }
}
