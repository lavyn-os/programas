// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
QtObject {
    id: raiz
    property var janela: null
    property Component principal: Component { JanelaInvestimentos {} }
    function pedir(args) {
        if (!janela) janela = principal.createObject(null)
        janela.show(); janela.raise(); janela.requestActivate()
    }
    property Connections pedidos: Connections { target: Programa; function onPedido(args) { raiz.pedir(args) } }
}
