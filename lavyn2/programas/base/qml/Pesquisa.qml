// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 (Configurações C): a pesquisa larga em pílula com a lupa. "texto" é controlado por quem usa:
// Pesquisa { texto: jan.filtro; onEditado: (t) => jan.filtro = t; onConfirmado: jan.abrirPrimeiro() }
// "alto": 40 (lateral), 52/56 (no Central). Esc limpa.
Rectangle {
    id: b
    property string texto
    property int alto: Kit.altura
    property string dica: qsTr("Pesquisar")
    property color fundo: Tema.tonal
    property alias entrada: ent
    signal editado(string t)
    signal confirmado()
    implicitHeight: alto; implicitWidth: 320
    radius: height / 2
    color: ent.activeFocus ? Kit.alfa(Tema.pri, Tema.escuro ? 0.16 : 0.13) : fundo
    Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
    Simbolo { id: lupa; x: Math.round(b.alto * 0.4); anchors.verticalCenter: parent.verticalCenter
              nome: "system-search-symbolic"; tam: Math.round(b.alto * 0.42); cor: ent.activeFocus ? Tema.pri : Tema.sub }
    TextInput {
        id: ent
        anchors { left: lupa.right; leftMargin: 10; right: parent.right; rightMargin: 18; top: parent.top; bottom: parent.bottom }
        verticalAlignment: TextInput.AlignVCenter
        color: Tema.texto; font.pixelSize: b.alto >= 52 ? 16 : 13
        selectionColor: Kit.alfa(Tema.pri, 0.35); clip: true
        text: b.texto
        onTextEdited: b.editado(text)
        onAccepted: b.confirmado()
        Keys.onEscapePressed: b.editado("")
        Accessible.name: b.dica
        Text { visible: !ent.text; anchors.verticalCenter: parent.verticalCenter; text: b.dica; color: Tema.sub; font.pixelSize: ent.font.pixelSize }
    }
}
