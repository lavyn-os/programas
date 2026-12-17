// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A etiqueta de um feriado ou compromisso dentro do dia na grade do mês (uma linha; o nome inteiro na dica)
Rectangle {
    id: c
    property string texto
    property string tipo                     // "" = compromisso; nacional, estadual ou facultativo
    property var cal
    width: parent ? parent.width : 80
    height: 18
    radius: 8
    color: tipo === "nacional" || tipo === "estadual" ? cal.corFeriado : tipo === "facultativo" ? Tema.tonal : Tema.cont
    Text {
        x: 7; width: parent.width - 12
        anchors.verticalCenter: parent.verticalCenter
        text: c.texto
        elide: Text.ElideRight
        font.pixelSize: 11
        font.weight: c.tipo === "nacional" ? Font.DemiBold : Font.Normal
        color: c.tipo === "nacional" || c.tipo === "estadual" ? c.cal.textoFeriado : c.tipo === "facultativo" ? Tema.texto : Tema.onCont
    }
}
