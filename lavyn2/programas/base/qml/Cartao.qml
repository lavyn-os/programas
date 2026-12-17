// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Window
// Cartão do kit: 28 px de canto, a cor da folha (surface) sobre o fundo lateral
Rectangle {
    id: c
    default property alias conteudo: dentro.data
    property int folgaH: 18
    property int folgaV: 14
    property alias espaco: dentro.spacing
    // o canto acompanha o tamanho da janela (e nunca passa da metade do cartão), com a curva padrão do M3
    radius: Math.min(Kit.raioCartaoPara(Window.window && Window.window.densidade ? Window.window.densidade : "ampla"), height / 2)
    // durante o arraste o raio vai direto ao valor final (animar dezenas de cartões a cada quadro pesava)
    Behavior on radius { enabled: Kit.molas && (!Kit.redimensionando || Kit.adaptando); SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } }
    color: Kit.cartao
    // 15/12 (criador: "mesmas molduras, mesma cara"): cartões sem contorno, como nas seis janelas de referência
    Component.onCompleted: if (Window.window && Window.window._contar) Window.window._contar("Cartao")
    implicitHeight: dentro.implicitHeight + folgaV * 2
    Column {
        id: dentro
        x: c.folgaH; y: c.folgaV
        width: c.width - c.folgaH * 2
        spacing: 6
    }
}
