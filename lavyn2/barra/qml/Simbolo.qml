// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Image {
    property string nome
    property color cor: Tema.texto
    property int tam: 20
    width: tam; height: tam
    sourceSize: Qt.size(Math.ceil(tam * Screen.devicePixelRatio), Math.ceil(tam * Screen.devicePixelRatio))
    source: nome ? Ponte.simbolo(nome, cor) : ""
    asynchronous: true
    fillMode: Image.PreserveAspectFit
}
