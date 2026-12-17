// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Recebe os pedidos de abertura (deste processo ou de um "lavyn2-relogio …" chamado depois):
// --tocar ID = a tela do alarme tocando (o vigia do 1.0 chama assim); --pagina X = abre naquela página
QtObject {
    id: raiz
    property var janela: null
    property Component principal: Component { JanelaRelogio {} }
    property Component tocando: Component { Tocando {} }
    function pedir(args) {
        const t = args.indexOf("--tocar")
        if (t >= 0 && t + 1 < args.length) {
            tocando.createObject(null, { ident: args[t + 1] })
            return
        }
        if (!janela) janela = principal.createObject(null)
        const p = args.indexOf("--pagina")
        if (p >= 0 && p + 1 < args.length) janela.ir(args[p + 1])
        janela.show()
        janela.raise()
        janela.requestActivate()
    }
    property Connections pedidos: Connections { target: Programa; function onPedido(args) { raiz.pedir(args) } }
}
