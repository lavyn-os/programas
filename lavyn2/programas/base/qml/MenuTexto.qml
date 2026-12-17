// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// O menu do botão direito numa caixa de texto (criador, 03/12/2026: "quero o contexto com mouse"): Recortar, Copiar,
// Colar e Selecionar tudo, cada um com o atalho ao lado. Guarda a seleção ao abrir (o clique tira o foco da caixa) e a
// devolve antes de agir. Vai por ÚLTIMO no item que cobre a página, para ficar por cima:
//   MenuTexto { id: menuTexto }
//   TextEdit { id: te; TapHandler { acceptedButtons: Qt.RightButton; onTapped: menuTexto.abrir(te, point.position.x, point.position.y) } }
// "colar" pode ser trocado (ex.: o Bloco cola imagem): colar: (caixa) => …
Item {
    id: m
    anchors.fill: parent
    z: 1000
    property Item alvo: null
    property int ini: 0
    property int fim: 0
    property bool aberto: false
    property var colar: null
    signal feito(string qual)
    visible: cx.opacity > 0.01

    readonly property bool comSelecao: fim > ini
    readonly property bool escreve: !!alvo && !alvo.readOnly
    readonly property var itens: [
        ["edit-cut-symbolic", qsTr("Recortar"), qsTr("Ctrl+X"), "recortar", comSelecao && escreve],
        ["edit-copy-symbolic", qsTr("Copiar"), qsTr("Ctrl+C"), "copiar", comSelecao],
        ["edit-paste-symbolic", qsTr("Colar"), qsTr("Ctrl+V"), "colar", escreve && (!!colar || (!!alvo && alvo.canPaste))],
        ["edit-select-all-symbolic", qsTr("Selecionar tudo"), qsTr("Ctrl+A"), "tudo", true]].filter(i => i[4])

    function abrir(caixa, px, py) {          // px, py: o ponto do clique, nas coordenadas da caixa
        alvo = caixa
        ini = caixa.selectionStart
        fim = caixa.selectionEnd
        const p = caixa.mapToItem(m, px, py)
        cx.x = Math.max(8, Math.min(m.width - cx.width - 8, p.x))
        cx.y = p.y + cx.height + 8 > m.height ? Math.max(8, p.y - cx.height) : p.y
        aberto = true
    }
    function fechar() { aberto = false }
    function acao(qual) {
        const a = alvo
        fechar()
        if (!a) return
        a.forceActiveFocus()
        if (qual === "tudo") a.selectAll()
        else {
            if (fim > ini) a.select(ini, fim); else a.cursorPosition = ini
            if (qual === "copiar") a.copy()
            else if (qual === "recortar") a.cut()
            else if (qual === "colar") { if (m.colar) m.colar(a); else a.paste() }
        }
        feito(qual)
    }

    // clicar fora (com qualquer botão) fecha sem fazer nada
    MouseArea { anchors.fill: parent; enabled: m.aberto; acceptedButtons: Qt.AllButtons; onPressed: m.fechar() }
    Rectangle {
        id: cx
        width: 248; height: col.implicitHeight + 8; radius: Kit.m.menu
                // 11/12 (criador: "falta sombra nessas molduras"): sombra suave e difusa, sem retângulo deslocado
                layer.enabled: visible && opacity > 0.01
                layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowOpacity: Tema.escuro ? 0.55 : 0.22; shadowVerticalOffset: 6; shadowColor: "#000000"; autoPaddingEnabled: true }
        color: Tema.contMaisAlto
        opacity: m.aberto ? 1 : 0
        scale: m.aberto ? 1 : 0.96
        transformOrigin: Item.TopLeft
        Behavior on opacity { OpacityAnimator { duration: m.aberto ? Curvas.receitas.menu.op : Curvas.receitas.menu.fecha } }
        Behavior on scale { enabled: Kit.molas; NumberAnimation { duration: Curvas.receitas.menu.abre; easing.type: Easing.BezierSpline; easing.bezierCurve: Curvas.mover } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Column {
            id: col
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: m.itens
                Rectangle {
                    required property var modelData
                    width: col.width; height: Kit.m.menuItem; radius: Kit.m.menuItemRaio
                    color: sobre.containsMouse ? Kit.alfa(Tema.texto, 0.08) : "transparent"
                    Simbolo { x: 12; anchors.verticalCenter: parent.verticalCenter; nome: modelData[0]; tam: 18; cor: Tema.texto }
                    Text { x: 42; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: Tema.texto; font.pixelSize: 13 }
                    Text { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                           text: modelData[2]; color: Tema.sub; font.pixelSize: 11 }
                    MouseArea { id: sobre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: m.acao(modelData[3]) }
                }
            }
        }
    }
}
