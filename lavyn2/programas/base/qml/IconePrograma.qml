// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// O ícone do programa (Ponte.iconeDoPrograma). Com "Ícones temáticos" ligado (Kit.iconesTematicos, desligado por
// padrão) ele fica TINGIDO na cor do tema, como os ícones temáticos do Android; desligado, o ícone original.
Image {
    id: ic
    property int tam: 28
    width: tam; height: tam
    sourceSize: Qt.size(Math.ceil(tam * 2), Math.ceil(tam * 2))
    smooth: true; asynchronous: true
    // 11/12 (criador: "barra de títulos: tirar moldura dos ícones dos aplicativos"): o miolo do ícone (o desenho sem a
    // base/moldura, o mesmo da Central); sem miolo, o ícone inteiro
    readonly property string _miolo: Ponte.miolo()
    source: _miolo !== "" ? _miolo : Ponte.iconeDoPrograma
    layer.enabled: Kit.iconesTematicos
    layer.effect: MultiEffect { colorization: 1.0; colorizationColor: Tema.pri; brightness: Tema.escuro ? 0.15 : -0.05 }
}
