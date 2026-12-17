// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Contêiner Desktop do Material 3 (Foundations > Desktop): folhas limpas e arredondadas (radius 24 px) sobre a moldura
// tonal, com apoio opcional a uma folha lateral direita (Side sheet sem véu escuro) visível lado a lado em janelas largas.
Item {
    id: fd
    default property alias conteudo: palco.data
    property alias lateralDireita: cxDireita.data
    property bool direitaAberta: false
    property int larguraDireita: 300
    property int limiteFixo: 960
    property int raio: 24
    property int margem: 8
    property int margemTopo: 4
    property bool comFundo: true
    readonly property bool temDireita: cxDireita.children.length > 0 && direitaAberta
    readonly property bool direitaFixa: temDireita && width >= limiteFixo
    readonly property int larguraDirAtual: Math.min(larguraDireita, Math.max(220, width - 32))

    Rectangle {
        id: principal
        anchors {
            left: parent.left; leftMargin: fd.margem
            top: parent.top; topMargin: fd.margemTopo
            bottom: parent.bottom; bottomMargin: fd.margem
            right: fd.direitaFixa ? painelDir.left : parent.right
            rightMargin: fd.margem
        }
        radius: fd.raio
        color: fd.comFundo ? Kit.fundo : "transparent"
        border.width: fd.comFundo ? 1 : 0
        border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.07)
        clip: true
        Item {
            id: palco
            anchors.fill: parent
        }
    }

    // Folha lateral direita sem véu escuro (Side sheet with no scrim): encaixa ao lado em janelas largas ou desliza em janela menor
    Rectangle {
        id: painelDir
        z: 30
        width: fd.larguraDirAtual
        anchors {
            top: parent.top; topMargin: fd.margemTopo
            bottom: parent.bottom; bottomMargin: fd.margem
        }
        x: fd.temDireita ? parent.width - width - fd.margem : parent.width + 12
        Behavior on x { enabled: Kit.molas && (!Kit.redimensionando || Kit.adaptando); SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } }
        visible: fd.temDireita || x < parent.width + 8
        radius: fd.raio
        color: Kit.fundo
        border.width: 1
        border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.12 : 0.08)
        clip: true
        layer.enabled: visible && !fd.direitaFixa && !Ponte.software
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.9; shadowOpacity: Tema.escuro ? 0.45 : 0.18; shadowVerticalOffset: 4; shadowColor: "#000000"; autoPaddingEnabled: true }
        Item {
            id: cxDireita
            anchors.fill: parent
        }
    }
}
