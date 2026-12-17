// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A pesquisa no MEIO da barra de título (criador, 08/12) para os programas SEM BarraLateral: põe-se sozinha na
// vagaPesquisa da Janela (estreita, até 360 px, altura 34) e o "Normal | Avançado" vai para a direita.
// PesquisaTitulo { dica: qsTr("Pesquisar no histórico"); texto: jan.filtro; onEditado: (t) => jan.filtro = t; onConfirmado: … }
// Ctrl+F leva ao campo; Esc limpa (do Pesquisa).
Pesquisa {
    id: pt
    readonly property bool noTitulo: !!Window.window && !!Window.window.vagaPesquisa
    property bool atalho: true             // false quando o programa já usa o Ctrl+F para outra coisa
    alto: 34
    width: parent ? parent.width : 0
    // apertada demais (janela compacta com abas no título): some em vez de virar só a lupa
    opacity: width >= 140 ? 1 : 0; enabled: opacity > 0
    Component.onCompleted: if (noTitulo) { parent = Window.window.vagaPesquisa; x = 0; anchors.verticalCenter = parent.verticalCenter }
    Shortcut { sequence: "Ctrl+F"; enabled: pt.visible && pt.atalho; onActivated: { pt.entrada.forceActiveFocus(); pt.entrada.selectAll() } }
}
