// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Busca que vira tela (M3 Expressive, 10/12): o campo de pesquisa (origem) CRESCE com a mola até ocupar a área e vira
// a tela de resultados; ao fechar, encolhe de volta para o campo. Animações desligadas: só esmaece.
//   BuscaTela { anchors.fill: parent; origem: campo; aberta: campo.texto.length > 0; Lista { … resultados … } }
Item {
    id: bt
    property Item origem
    property bool aberta: false
    default property alias conteudo: dentro.data
    signal fechar()
    property real p: aberta ? 1 : 0
    Behavior on p { NumberAnimation { duration: Kit.molas ? Kit.tEspPadrao : Kit.tEfeitoRapido; easing.type: Easing.BezierSpline
                                      easing.bezierCurve: Kit.molas ? Kit.curvaEsp(Kit.curvaEspPadrao) : Kit.curvaEfeito } }
    visible: p > 0.001
    z: 800
    readonly property rect de: origem && visible ? origem.mapToItem(bt, 0, 0, origem.width, origem.height) : Qt.rect(0, 0, width, height)
    readonly property real q: Kit.molas ? p : 1
    property color fundo: Tema.contMaisAlto    // a cor da tela aberta (as Configurações usam a folha branca, 17/12)
    property real raioFinal: 0                 // o canto quando aberta (o da folha onde ela abre)
    Rectangle {
        id: caixa
        x: bt.de.x * (1 - bt.q); y: bt.de.y * (1 - bt.q)
        width: bt.de.width + (bt.width - bt.de.width) * bt.q
        height: bt.de.height + (bt.height - bt.de.height) * bt.q
        radius: (bt.de.height / 2) * (1 - Math.min(1, bt.q)) + bt.raioFinal * Math.min(1, bt.q)
        color: bt.fundo
        opacity: Kit.molas ? Math.min(1, bt.p * 2) : bt.p
        clip: true
        Item { id: dentro; anchors.fill: parent; opacity: Math.max(0, (bt.p - 0.4) / 0.6) }
    }
    Shortcut { sequence: "Esc"; enabled: bt.aberta; onActivated: bt.fechar() }
}
