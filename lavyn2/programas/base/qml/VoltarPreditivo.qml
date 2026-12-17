// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Voltar preditivo do M3 Expressive (10/12): ao começar a voltar (puxar da borda esquerda, botão "voltar" do mouse
// ou Alt+←) a página ENCOLHE até 90 %, arredonda os cantos e esmaece um pouco; soltando antes da metade ela volta
// com a mola; passando, termina e avisa (voltar()). Animações desligadas: volta na hora, sem efeito.
//   VoltarPreditivo { alvo: pg; ativo: pg.voltar; onVoltar: pg.voltou() }   (fica dentro do alvo)
Item {
    id: vp
    property Item alvo: parent
    property bool ativo: true
    property real p: 0                          // 0 = parada, 1 = já voltou
    signal voltar()
    readonly property bool efeito: Kit.molas
    anchors.fill: parent
    z: 1000
    function _terminar() {
        if (!efeito) { vp.voltar(); return }
        fim.from = p; fim.restart()
    }
    // a página de verdade (não o conteúdo que rola) é que encolhe
    Component.onCompleted: { if (alvo && parent !== alvo) parent = alvo
                             if (alvo) alvo.layer.effect = efeitoCantos }
    Binding { target: vp.alvo; property: "scale"; value: 1 - 0.10 * vp.p; when: vp.efeito && vp.p > 0; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: vp.alvo; property: "opacity"; value: 1 - 0.25 * vp.p; when: vp.efeito && vp.p > 0; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: vp.alvo ? vp.alvo.layer : null; property: "enabled"; value: vp.efeito && vp.p > 0; restoreMode: Binding.RestoreBindingOrValue }
    Item {                                       // a máscara dos cantos: 0 → 28 px
        id: mascara
        width: vp.alvo ? vp.alvo.width : 0; height: vp.alvo ? vp.alvo.height : 0
        visible: false; layer.enabled: true
        Rectangle { anchors.fill: parent; radius: 28 * Math.min(1, vp.p * 3); color: "black" }
    }
    Component { id: efeitoCantos
        MultiEffect { maskEnabled: true; maskSource: mascara; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
    Item {                                       // faixa da borda esquerda onde o gesto começa
        width: 20; height: parent.height
        enabled: vp.ativo
        DragHandler {
            id: puxar
            target: null; xAxis.enabled: true; yAxis.enabled: false
            onTranslationChanged: if (active && vp.efeito) vp.p = Math.max(0, Math.min(1, translation.x / 280))
            onActiveChanged: if (!active) {
                if (!vp.efeito) { if (translation.x > 120) vp.voltar(); return }
                if (vp.p > 0.45) vp._terminar(); else { volta.from = vp.p; volta.restart() }
            }
        }
    }
    MouseArea { anchors.fill: parent; enabled: vp.ativo; acceptedButtons: Qt.BackButton; onClicked: vp._terminar() }
    Shortcut { sequence: "Alt+Left"; enabled: vp.ativo && vp.visible; onActivated: vp._terminar() }
    NumberAnimation { id: volta; target: vp; property: "p"; to: 0; duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspRapida) }
    SequentialAnimation {
        id: fim
        property alias from: anda.from
        NumberAnimation { id: anda; target: vp; property: "p"; to: 1; duration: Kit.tEfeitoPadrao; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEfeito }
        ScriptAction { script: { vp.voltar(); vp.p = 0 } }
    }
}
