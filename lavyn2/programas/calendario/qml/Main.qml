// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Recebe os pedidos de abertura (deste processo ou de um "lavyn2-calendario …" chamado depois):
// --pagina calendario|agenda|contatos|anotacoes|feriados|tempo|ajustes abre naquela página
QtObject {
    id: raiz
    property var janela: null
    property Component principal: Component { JanelaCalendario {} }
    function pedir(args) {
        if (!janela) janela = principal.createObject(null)
        const p = args.indexOf("--pagina")
        if (p >= 0 && p + 1 < args.length) janela.ir(args[p + 1])
        janela.show()
        janela.raise()
        janela.requestActivate()
    }
    property Connections pedidos: Connections { target: Programa; function onPedido(args) { raiz.pedir(args) } }
}
