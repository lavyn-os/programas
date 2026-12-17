// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O cartão de apresentação da página inicial (peça da base desde a revisão de consistência, 02/12), igual ao topo das
// páginas das Configurações: a Ilustracao da base (160×120) à direita — em cima, na janela estreita —, o título e uma frase.
// Botões opcionais embaixo da frase (no máximo um "cheio" na tela).
// Uso: Apresentacao { simbolo: "x-symbolic"; variante: 1; titulo: "…"; texto: "…" }
// Com um objeto realista do padrão Blender (Sobre, hardware, aparelhos, discos, impressoras, segurança — pedido do
// criador, 02/12/2026): objeto: "arte/hd-folha.png"; quadros: 34 (folha de 320×240 por quadro, 8 por linha, 15 por
// segundo, montada por ferramentas/realistas/folhas-de-webp.py). Ele entra e faz a sua ação uma vez quando aparece.
Rectangle {
    id: a
    property string titulo
    property string texto
    property string simbolo: "starred-symbolic"
    property int variante: 0
    property url objeto                       // folha do objeto realista (no lugar da ilustração plana)
    property int quadros: 1
    property int tamTitulo: 24               // o Acesso usa letras maiores; o pé da lateral do Bloco, menores
    property int tamTexto: 14
    default property alias botoes: lugar.data
    readonly property bool largo: width >= 520
    readonly property bool temFigura: !!objeto.toString()
    width: parent ? parent.width : 400
    implicitHeight: !temFigura ? col.implicitHeight + 48 : largo ? Math.max(col.implicitHeight + 48, 120 + 40) : 120 + 20 + 16 + col.implicitHeight + 24
    radius: Kit.raioCartao
    color: Kit.fundo
    Ilustracao {
        id: il
        width: 160; height: 120
        x: a.largo ? a.width - width - 28 : (a.width - width) / 2
        y: a.largo ? (a.height - height) / 2 : 20
        simbolo: a.simbolo; variante: a.variante
        visible: false
    }
    ObjetoReal {
        id: obj
        visible: !!a.objeto.toString()
        x: il.x; y: il.y; width: il.width; height: il.height
        folha: a.objeto; quadros: a.quadros; colunas: Math.min(8, a.quadros); quadroL: 320; quadroA: 240; fps: 15
    }
    // toca quando o cartão aparece na tela (uma vez por vez que aparece)
    onVisibleChanged: if (visible && objeto.toString()) Qt.callLater(obj.tocar)
    Component.onCompleted: if (visible && objeto.toString()) Qt.callLater(obj.tocar)
    Column {
        id: col
        x: 28
        y: !a.temFigura ? 24 : a.largo ? (a.height - height) / 2 : il.y + il.height + 16
        width: (a.largo && a.temFigura ? il.x - 24 : a.width - 28) - 28
        spacing: 6
        Text { width: parent.width; text: a.titulo; visible: !!a.titulo; color: Tema.texto; font.pixelSize: a.tamTitulo
               wrapMode: Text.Wrap; horizontalAlignment: a.largo ? Text.AlignLeft : Text.AlignHCenter }
        Text { width: parent.width; text: a.texto; visible: !!a.texto; color: Tema.sub; font.pixelSize: a.tamTexto
               wrapMode: Text.Wrap; horizontalAlignment: a.largo ? Text.AlignLeft : Text.AlignHCenter }
        Item { width: 1; height: 6; visible: lugar.children.length > 0 }
        Flow { id: lugar; width: parent.width; spacing: 8; visible: children.length > 0 }
    }
}
