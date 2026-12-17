// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Menu de contexto universal para botão direito e botão ⋮ (Material 3 Desktop).
// Uso: MenuContexto { id: ctx; opcoes: [{ icone: "...", texto: "Abrir", atalho: "Enter", chave: "abrir" }]; onEscolhido: (c) => ... }
// Chamar ctx.abrirEm(itemOrigem, px, py) ou ctx.abrirAbaixo(botaoAncora).
Item {
    id: mc
    anchors.fill: parent
    z: 1000
    property var opcoes: []
    property bool aberto: false
    signal escolhido(string chave)
    visible: cx.opacity > 0.01
    readonly property var _visiveis: (opcoes || []).filter(o => o && o.habilitado !== false)

    function abrirEm(origem, px, py) {
        if (!_visiveis.length || !origem) return
        const p = origem.mapToItem(mc, px, py)
        cx.x = Math.max(8, Math.min(mc.width - cx.width - 8, p.x))
        cx.y = p.y + cx.height + 8 > mc.height ? Math.max(8, p.y - cx.height) : Math.max(8, p.y)
        aberto = true
        cx.forceActiveFocus()
    }
    function abrirAbaixo(ancora) {
        if (!ancora) return
        abrirEm(ancora, 0, ancora.height + 4)
    }
    function fechar() { aberto = false }

    MouseArea { anchors.fill: parent; enabled: mc.aberto; acceptedButtons: Qt.AllButtons; onPressed: mc.fechar() }
    Rectangle {
        id: cx
        width: 248
        height: col.implicitHeight + 12
        radius: Kit.m.menu
        color: Tema.contMaisAlto
        border.width: 1
        border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.14 : 0.08)
        opacity: mc.aberto ? 1 : 0
        scale: mc.aberto ? 1 : 0.96
        transform: Translate { y: mc.aberto ? 0 : -6
            Behavior on y { enabled: Kit.molas; NumberAnimation { duration: Kit.tDesktopCurto; easing.type: Easing.OutCubic } } }
        transformOrigin: Item.TopLeft
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: Kit.molas; NumberAnimation { duration: Kit.tDesktopCurto; easing.type: Easing.OutCubic } }
        layer.enabled: visible && opacity > 0.01 && !Ponte.software
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowOpacity: Tema.escuro ? 0.55 : 0.22; shadowVerticalOffset: 6; shadowColor: "#000000"; autoPaddingEnabled: true }
        Keys.onEscapePressed: mc.fechar()
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Column {
            id: col
            x: 6; y: 6; width: parent.width - 12; spacing: 2
            Repeater {
                model: mc._visiveis
                Rectangle {
                    required property var modelData
                    readonly property color corItem: modelData.perigo ? Kit.erro : Tema.texto
                    width: col.width; height: Math.max(36, Kit.m.menuItem); radius: Kit.m.menuItemRaio
                    color: sobre.containsMouse ? Kit.alfa(corItem, 0.09) : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Simbolo { x: 10; anchors.verticalCenter: parent.verticalCenter; visible: !!modelData.icone
                              nome: modelData.icone || ""; tam: 17; cor: corItem }
                    Text {
                        anchors { left: parent.left; leftMargin: modelData.icone ? 36 : 12
                                  right: atalhoTxt.visible ? atalhoTxt.left : parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: modelData.texto || ""; elide: Text.ElideRight; color: corItem; font.pixelSize: 13
                    }
                    Text {
                        id: atalhoTxt
                        visible: !!modelData.atalho
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: modelData.atalho || ""; color: Tema.sub; font.pixelSize: 11
                    }
                    MouseArea {
                        id: sobre
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { const ch = modelData.chave || ""; mc.fechar(); mc.escolhido(ch) }
                    }
                }
            }
        }
    }
}
