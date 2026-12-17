// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Uma das 84 ilustrações 3D (16/12/2026) na vitrine de estúdio escuro com reflexo (criador: "fica um luxo nos popups";
// "o de atualização, sobre, tudo de apresentação... novos hardwares fica chique"): faz a ação uma vez e assenta.
// fundo: "preto" (o estúdio escuro), "textura" ou "transparente" (17/12, criador: as ilustrações direto no cartão
// colorido, sem a caixa preta: só o objeto com a sombra, 36 quadros). Some sozinha se a ilustração não existir.
Item {
    id: v
    property string nome
    property string fundo: "preto"
    property bool animar: true          // false: só o desenho parado (17/12: nada de animação nas Configurações)
    readonly property string folha: nome ? Ponte.arte84(nome, fundo) : ""
    visible: !!folha
    implicitWidth: 150; implicitHeight: 150
    function tocar() { obj.tocar() }
    readonly property bool semFundo: fundo === "transparente"
    Item {
        anchors.fill: parent
        layer.enabled: !Ponte.software && !v.semFundo
        layer.effect: Recorte { raio: Math.round(Math.min(v.width, v.height) * 0.16) }
        Rectangle { anchors.fill: parent; visible: !v.semFundo; color: v.fundo === "preto" ? "#0B0B0D" : "#EEF0F4" }
        ObjetoReal { id: obj; anchors.fill: parent; folha: v.folha; quadros: v.semFundo ? 36 : 30; colunas: 6
                     quadroL: 240; quadroA: 240; fps: v.semFundo ? 18 : 15 }
    }
    onFolhaChanged: if (folha && animar) Qt.callLater(tocar)
    Component.onCompleted: if (folha && animar) Qt.callLater(tocar)
}
