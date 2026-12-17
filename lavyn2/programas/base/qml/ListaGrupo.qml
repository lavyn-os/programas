// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Um grupo de lista (contêiner agrupado): os ItemLista um embaixo do outro, com 2 px entre eles, sem divisórias.
// "titulo" opcional em cima, na cor principal (como "Informações básicas" nas Configurações).
Column {
    id: g
    property string titulo
    default property alias itens: col.data
    width: parent ? parent.width : 400
    spacing: 8
    Text { visible: !!g.titulo; width: parent.width; wrapMode: Text.Wrap; text: g.titulo; color: Tema.pri; font.pixelSize: 15; font.weight: Font.DemiBold }
    // as pontas (primeiro e último visíveis) contadas UMA vez por mudança aqui; cada ItemLista só compara (antes
    // cada item percorria todos os vizinhos: custo n² na lista, F7 08/12)
    Column { id: col; width: g.width; spacing: 2
        readonly property var _pontas: { let a = null, b = null
            for (let i = 0; i < children.length; ++i) { const c = children[i]; if (c.visible && c.height > 0) { if (!a) a = c; b = c } }
            return [a, b] } }
}
