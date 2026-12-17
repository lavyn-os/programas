// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Lista para escolher (no lugar do DropDown do GTK): botão tonal com a setinha; a lista abre por cima da janela
Botao {
    id: e
    property var opcoes: []
    property int atual: 0
    signal escolhido(int i)
    tipo: "tonal"
    texto: opcoes.length ? opcoes[atual] : ""
    icone: "pan-down-symbolic"
    iconeDepois: true
    implicitWidth: Math.min(380, Math.max(160, larg.advanceWidth + 72))
    TextMetrics { id: larg; font.pixelSize: 14; font.weight: Font.Medium; text: e.texto }
    onClicado: {
        const j = e.Window.window
        if (j && j.abrirLista) j.abrirLista(e, opcoes, atual, (i) => { e.atual = i; e.escolhido(i) })
    }
}
