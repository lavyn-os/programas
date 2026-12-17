// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A roda do mouse numa lista que rola (criador, 03/12/2026: "rolar a esquerda das opções muito lento, pesado e mal
// otimizado"). O Flickable do Qt transforma cada dente da roda num arremesso com freio, que anda pouco e se arrasta;
// aqui cada dente anda uma distância fixa (como no navegador) com uma animação curta, e o touchpad move junto com os
// dedos, sem animação. Vai DENTRO do Flickable:  Flickable { id: f … RodaSuave { lista: f } }
WheelHandler {
    id: r
    required property Flickable lista
    property real passo: 96                         // pixels por dente da roda (3 linhas de texto)
    target: null
    property bool ativo: false                       // touchpad rolando agora (mostra o indicador fino)
    property Timer solta: Timer { interval: 400; onTriggered: r.ativo = false }
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    enabled: lista.contentHeight > lista.height + 1  // nada para rolar: a roda segue para quem está por fora
    onWheel: (e) => {
        const l = r.lista
        const max = Math.max(0, l.contentHeight - l.height) + l.originY
        if (e.pixelDelta.y !== 0) {                   // touchpad: acompanha os dedos
            anim.stop()
            r.ativo = true; r.solta.restart()
            l.contentY = Math.round(Math.max(l.originY, Math.min(max, l.contentY - e.pixelDelta.y)))  // pixel inteiro: o texto não é redesenhado em meio pixel
            return
        }
        const d = e.angleDelta.y !== 0 ? e.angleDelta.y : e.angleDelta.x
        if (d === 0) return
        const de = anim.running ? anim.to : l.contentY
        const alvo = Math.round(Math.max(l.originY, Math.min(max, de - d / 120 * r.passo)))
        if (!Kit.molas) { l.contentY = alvo; return }
        anim.to = alvo
        anim.restart()
    }
    property Connections _cancela: Connections {                                 // arrastar ou arremessar com o dedo cancela a animação da roda
        target: r.lista
        function onMovementStarted() { r.anim.stop() }
    }
    property NumberAnimation anim: NumberAnimation {
        target: r.lista; property: "contentY"; duration: 180; easing.type: Easing.OutCubic
    }
}
