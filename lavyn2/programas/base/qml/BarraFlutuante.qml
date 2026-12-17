// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Barra de ferramentas flutuante do Material 3 Expressive: uma pílula com os botões redondos lado a lado e, ao lado,
// o botão de destaque (quadrado suave, na cor terciária). Nasce de baixo na curva enfatizada (a mola fica no destaque).
// Uso: BarraFlutuante { destaque: "list-add-symbolic"; onDestaqueClicado: …
//                      Botao { tipo: "icone"; icone: "…" }  Botao { … } }
Row {
    id: b
    property string destaque                  // símbolo do botão de destaque (vazio: sem)
    property string dicaDestaque
    property bool aberta: true
    property Item fundoVidro: null           // o conteúdo atrás: com ele a pílula vira vidro (VidroLocal)
    default property alias botoes: dentro.data
    signal destaqueClicado()
    spacing: 8
    opacity: aberta ? 1 : 0
    transform: Translate { y: b.aberta ? 0 : 24
        Behavior on y { enabled: (!Kit.redimensionando || Kit.adaptando) && Kit.molas; SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } } }
    // NumberAnimation (não Animator): sem placa de vídeo o Animator não termina e a barra ficava invisível
    Behavior on opacity { enabled: Kit.molas; NumberAnimation { duration: Curvas.tRapido } }
    visible: opacity > 0.01
    Rectangle {
        width: dentro.implicitWidth + 16; height: Kit.m.flutAltura; radius: Kit.m.flutRaio
        color: b.fundoVidro ? "transparent" : Tema.contMaisAlto
        VidroLocal { anchors.fill: parent; radius: parent.radius; fonte: b.fundoVidro; cor: Tema.contMaisAlto; visible: !!b.fundoVidro }
        Rectangle { anchors.fill: parent; anchors.topMargin: 3; radius: parent.radius; color: "black"; opacity: 0.12; z: -1 }
        Row { id: dentro; anchors.centerIn: parent; spacing: 4 }
    }
    Botao {
        visible: !!b.destaque
        anchors.verticalCenter: parent.verticalCenter
        tipo: "destaque"; tamanho: "g"; icone: b.destaque; dica: b.dicaDestaque
        onClicado: b.destaqueClicado()
    }
}
