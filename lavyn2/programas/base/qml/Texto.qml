// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// texto com as cores do tema; "papel": titulo, secao (MAIÚSCULAS pequenas), legenda, corpo
Text {
    property string papel: "corpo"
    color: papel === "secao" || papel === "legenda" ? Tema.sub : Tema.texto
    font.pixelSize: papel === "titulo" ? 30 : papel === "secao" ? 12 : papel === "forte" ? 16 : 13
    font.weight: papel === "titulo" ? Font.Bold : papel === "secao" || papel === "forte" ? Font.DemiBold : Font.Normal
    font.letterSpacing: papel === "secao" ? 0.6 : papel === "titulo" ? -0.5 : 0     // títulos modernos (16/12)
    wrapMode: Text.Wrap
    elide: wrapMode === Text.NoWrap ? Text.ElideRight : Text.ElideNone
}
