// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Número com − e + (no lugar do SpinButton do GTK), que também se digita, e o que ele conta ao lado
Row {
    id: n
    property int valor: 1
    property int minimo: 1
    property int maximo: 100
    property string unidade
    signal mudou(int v)
    spacing: 4
    function por(v) { v = Math.max(minimo, Math.min(maximo, v)); if (v !== valor) { valor = v; mudou(v) } }
    // o número também se digita (como o SpinButton do 1.0): clicar, escrever e Enter (ou sair do campo)
    Rectangle {
        width: Math.max(48, campo.contentWidth + 20); height: Kit.altura; radius: height / 2
        color: campo.activeFocus ? Tema.cont : "transparent"
        border.width: campo.activeFocus ? 2 : 0; border.color: Tema.pri
        TextInput {
            id: campo
            anchors.fill: parent
            text: n.valor
            color: Tema.texto; font.pixelSize: 15; font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            selectByMouse: true; inputMethodHints: Qt.ImhDigitsOnly
            cursorDelegate: Cursor {}
            validator: IntValidator { bottom: Math.min(0, n.minimo); top: n.maximo }
            function aplicar() {
                const v = parseInt(text)
                if (!isNaN(v)) n.por(v)
                text = Qt.binding(() => String(n.valor))
            }
            onEditingFinished: aplicar()
            Keys.onEscapePressed: { text = Qt.binding(() => String(n.valor)); focus = false }
            Keys.onUpPressed: n.por(n.valor + 1)
            Keys.onDownPressed: n.por(n.valor - 1)
            Accessible.role: Accessible.SpinBox; Accessible.name: n.unidade
        }
    }
    Botao { icone: "list-remove-symbolic"; tipo: "tonal"; dica: qsTr("Menos"); enabled: n.valor > n.minimo; onClicado: n.por(n.valor - 1) }
    Botao { icone: "list-add-symbolic"; tipo: "tonal"; dica: qsTr("Mais"); enabled: n.valor < n.maximo; onClicado: n.por(n.valor + 1) }
    Text {
        visible: !!n.unidade; text: n.unidade; leftPadding: 6
        height: Kit.altura; verticalAlignment: Text.AlignVCenter; color: Tema.texto; font.pixelSize: 13
    }
}
