// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Vidro DENTRO do programa: só para alguns botões, pílulas flutuantes, banners e barras sobre conteúdo.
// Copia o pedaço de `fonte` que está atrás, desfoca com vibrância leve, aplica um véu em `cor` e desenha
// um filete especular cristalino de 1 px na borda. Com `estatico: true`, congela a captura em 1 quadro.
Item {
    id: v
    property Item fonte: null
    property color cor: Tema.contMaisAlto
    property real veu: 0.55                  // quanto da cor fica por cima do borrado
    property real radius: 0
    property bool estatico: false
    property bool borda: true
    readonly property bool ligado: !!fonte && fonte.visible && Kit.animacoes !== "desligadas"
                                   && (!Ponte.software || Ponte.ambiente("LAVYN_ENSAIO_MICA") === "1")
    function atualizar() {
        if (v.estatico && v.ligado && v.visible && v.width > 1 && v.height > 1)
            Qt.callLater(() => { if (v.ligado && v.visible) copia.scheduleUpdate() })
    }
    onVisibleChanged: atualizar()
    onWidthChanged: atualizar()
    onHeightChanged: atualizar()
    onLigadoChanged: atualizar()
    Component.onCompleted: atualizar()
    Rectangle { anchors.fill: parent; radius: v.radius; color: v.cor; visible: !v.ligado }
    ShaderEffectSource {
        id: copia
        anchors.fill: parent
        visible: false
        live: v.ligado && v.visible && !v.estatico
        sourceItem: v.ligado ? v.fonte : null
        sourceRect: { if (!v.ligado) return Qt.rect(0, 0, 0, 0)
                      const p = v.mapToItem(v.fonte, 0, 0, v.width, v.height); void (v.x + v.y + v.width + v.height)
                      return Qt.rect(p.x, p.y, p.width, p.height) }
    }
    Rectangle { id: mascara; anchors.fill: parent; radius: v.radius; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        visible: v.ligado
        source: copia
        blurEnabled: true; blur: 1.0; blurMax: 32
        saturation: 0.35                     // vibrância leve
        maskEnabled: true; maskSource: mascara
    }
    Rectangle { anchors.fill: parent; radius: v.radius; color: v.cor; opacity: v.veu; visible: v.ligado }
    Rectangle {
        anchors.fill: parent; radius: v.radius; color: "transparent"
        visible: v.ligado && v.borda
        border.width: 1
        border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.62)
    }
}
