// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 (escolha C do criador, "Listas C"): a lista em linha do tempo. Uma linha fina na cor principal liga as
// bolinhas de estado; cada ItemTempo dentro vira um cartão. Os itens entram em cascata.
// Uso: LinhaTempo { Repeater { model: lista; ItemTempo { required property var modelData; required property int index
//          ordem: index; titulo: modelData.hora; texto: modelData.nome; estado: "Ligado"; ligado: modelData.ativo; proximo: index === 0
//          Interruptor { … } } } }
Item {
    id: l
    default property alias itens: col.data
    property int espaco: 10
    width: parent ? parent.width : 400
    implicitHeight: col.implicitHeight
    Rectangle { x: 23; y: 28; width: 2; height: Math.max(0, col.implicitHeight - 56); color: Kit.alfa(Tema.pri, 0.25) }
    Column { id: col; width: parent.width; spacing: l.espaco }
}
