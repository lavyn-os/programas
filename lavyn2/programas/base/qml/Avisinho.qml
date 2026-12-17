// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Aviso rápido no pé da janela ("Alarme às 07:00 ligado."); some sozinho
Rectangle {
    id: a
    property string texto
    function mostrar(t, segundos) { texto = t; tempo.interval = (segundos || 4) * 1000; aberto = true; tempo.restart() }
    property bool aberto: false
    property Item fundoVidro: null           // o conteúdo atrás: com ele o aviso vira vidro (VidroLocal)
    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height - (aberto ? height + 24 : -8)
    width: Math.min(parent.width - 48, rotulo.implicitWidth + 48)
    height: rotulo.implicitHeight + 28
    radius: Math.min(Kit.m.aviso, height / 2)
    color: fundoVidro ? "transparent" : (Tema.escuro ? Tema.claro : Tema.texto)
    VidroLocal { anchors.fill: parent; radius: a.radius; fonte: a.fundoVidro; visible: !!a.fundoVidro; veu: 0.78
                 cor: Tema.escuro ? Tema.claro : Tema.texto }
    opacity: aberto ? 1 : 0
    visible: opacity > 0
    scale: aberto || !Kit.molas ? 1.0 : 0.94
    // 16/12: mola de verdade; abrir com a espacial padrão (quique leve), fechar com a mola de efeito (sem rebote)
    Behavior on scale { enabled: Kit.molas
        SpringAnimation { spring: a.aberto ? Kit.molaQt("padrao")[0] : Kit.molaQt("rapida", true)[0]; damping: a.aberto ? Kit.molaQt("padrao")[1] : Kit.molaQt("rapida", true)[1]; epsilon: 0.002 } }
    Behavior on y { enabled: Kit.molas && (!Kit.redimensionando || Kit.adaptando)
        SpringAnimation { spring: a.aberto ? Kit.molaQt("padrao")[0] : Kit.molaQt("padrao", true)[0]; damping: a.aberto ? Kit.molaQt("padrao")[1] : Kit.molaQt("padrao", true)[1]; epsilon: 0.25 } }
    Behavior on opacity { OpacityAnimator { duration: Curvas.tOpacidade } }
    Text {
        id: rotulo
        anchors.centerIn: parent
        width: Math.min(implicitWidth, a.parent.width - 96)
        text: a.texto; wrapMode: Text.Wrap
        color: Tema.escuro ? Tema.texto : Tema.barra; font.pixelSize: 13
    }
    Timer { id: tempo; onTriggered: a.aberto = false }
}
