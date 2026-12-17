// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O tracinho de escrever (pedido do criador, 02/12): vertical, 2 px, na cor de destaque, piscando enquanto a caixa
// tem o foco — mostra que dá para escrever ali. Uso em toda caixa de texto: cursorDelegate: Cursor {}
Rectangle {
    id: c
    width: 2; radius: 1
    color: Tema.pri
    // o TextInput/TextEdit liga "visible" só com o foco; aqui ele pisca (aceso 530 ms, apagado 530 ms)
    property bool aceso: true
    Timer { interval: 530; repeat: true; running: c.visible; onTriggered: c.aceso = !c.aceso; onRunningChanged: c.aceso = true }
    opacity: aceso ? 1 : 0
}
