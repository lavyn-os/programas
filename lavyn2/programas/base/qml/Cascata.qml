// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Entrada em CASCATA (Material 3 Expressive, 10/12/2026): posto dentro de um item de lista/grade, faz o item subir
// 24 px (16/12; antes 16) e clarear com a mola espacial padrão, um pouco depois do anterior (até 8 itens; os outros entram juntos).
// Uso: Cascata { alvo: parent; indice: index }. Sem animações: não faz nada.
// 15/12: "aoAparecer" refaz a cascata cada vez que o item volta a aparecer (a página foi aberta de novo); a
// transparência volta ao valor que o programa deu (0,5 de um item desligado continua 0,5) e a animação não
// apaga a ligação (binding) da transparência do item.
QtObject {
    id: k
    property Item alvo
    property int indice: 0
    property int passo: 40
    property int limite: 24
    property bool ligado: Kit.molas
    property bool aoAparecer: false
    property real _final: 1
    property bool _posto: false
    // 16/12: a página nova leva um tempo para ser montada e desenhada; a animação conta o tempo do relógio, então
    // começando na criação ela já tinha acabado quando a página aparecia. Agora o item some na hora (_esconder) e a
    // cascata só começa depois que a janela mostrou dois quadros (a página já está na tela); sem janela, 400 ms.
    property var _esconder: SequentialAnimation {
        PropertyAction { target: k.alvo; property: "opacity"; value: 0 }
        PropertyAction { target: k._desloca; property: "y"; value: 24 }
    }
    signal comecou()                                   // a página já está na tela e a entrada começou
    property int _quadros: 0
    property Connections _quadro: Connections {
        target: null
        function onFrameSwapped() { if (++k._quadros >= 2) k._comecar() }
    }
    property Timer _reserva: Timer { interval: 400; onTriggered: k._comecar() }
    function _comecar() { _quadro.target = null; _reserva.stop(); if (!_anim.running) { _anim.restart(); comecou() } }
    property var _anim: SequentialAnimation {
        PauseAnimation { duration: Math.min(k.indice, 8) * k.passo }
        ParallelAnimation {
            NumberAnimation { target: k._desloca; property: "y"; from: 24; to: 0; duration: Kit.tEspPadrao
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspPadrao) }
            NumberAnimation { target: k.alvo; property: "opacity"; from: 0; to: k._final; duration: Kit.tEfeitoLento
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEfeito }
        }
    }
    property Translate _desloca: Translate {}
    function _rodar() {
        if (!ligado || !alvo || indice > limite || Kit.redimensionando) return   // ao rolar, os de baixo entram sem efeito
        if (_anim.running || _reserva.running) return
        _final = alvo.opacity
        if (_final <= 0.01) return                         // escondido pelo próprio programa: não mexe
        if (!_posto) { alvo.transform = [k._desloca]; _posto = true }
        _esconder.start()
        _quadros = 0
        _quadro.target = alvo.Window.window
        _reserva.restart()
    }
    property Connections _olho: Connections {
        target: k.aoAparecer ? k.alvo : null
        function onVisibleChanged() { if (k.alvo.visible) k._rodar() }
    }
    // depois de tudo montado (a ordem do item e o pai, no caso de um Repeater, já estão certos)
    // 18/12: a página pode ser destruída antes do atraso (troca rápida de página): confere se a cascata ainda existe
    Component.onCompleted: Qt.callLater(function () {
        if (!k || typeof k._rodar !== "function") return
        if (k.alvo && (!k.aoAparecer || k.alvo.visible)) k._rodar()
    })
}
