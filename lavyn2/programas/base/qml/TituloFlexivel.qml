// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// Título flexível do M3 Expressive (10/12): o título GRANDE da página encolhe enquanto rola e, quando sai de vista,
// aparece uma barra fina presa no topo com o mesmo título. Animações desligadas: a barra só aparece, sem encolher.
//   TituloFlexivel { lista: pg; grande: tit; texto: pg.titulo }   (pode ficar no conteúdo: ele se prende na lista)
Rectangle {
    id: tf
    property Flickable lista
    property Item grande                        // o título grande, dentro do conteúdo
    property string texto
    property int folga: 0                       // espaço à esquerda (setinha de voltar)
    readonly property real rolado: lista ? Math.max(0, lista.contentY - lista.originY) : 0
    readonly property real f: grande ? Math.max(0, Math.min(1, (rolado - grande.height * 0.4) / Math.max(1, grande.height * 0.6))) : 0
    Component.onCompleted: if (lista) parent = lista
    x: 0; y: 0; z: 900
    width: lista ? lista.width : 0; height: 48
    // 17/12 (Android 17): a barra é de vidro: o que rola por baixo aparece desfocado. Só com placa de vídeo e
    // animações; no modo sem placa fica a cor sólida de antes
    readonly property bool vidro: Kit.molas && !Ponte.software && !!lista && !!lista.contentItem
    color: vidro ? "transparent" : Tema.solido
    clip: true
    ShaderEffectSource {
        id: fonte
        visible: false
        sourceItem: tf.vidro && tf.visible ? tf.lista.contentItem : null
        // o topo visível da lista, nas medidas do conteúdo (o conteúdo anda para cima quando rola)
        sourceRect: Qt.rect(tf.lista ? -tf.lista.contentItem.x : 0, tf.lista ? -tf.lista.contentItem.y : 0, tf.width, tf.height)
        live: true; recursive: false
    }
    MultiEffect {
        visible: tf.vidro
        anchors.fill: parent
        source: fonte
        blurEnabled: true; blur: 1.0; blurMax: 32
        saturation: 0.1
    }
    Rectangle { anchors.fill: parent; visible: tf.vidro; color: Kit.alfa(Tema.solido, 0.72) }
    opacity: Kit.molas ? f : (f > 0.5 ? 1 : 0)
    visible: opacity > 0
    Binding { target: tf.grande; property: "scale"; value: 1 - 0.18 * Math.min(1, tf.rolado / 80); when: !!tf.grande && Kit.molas; restoreMode: Binding.RestoreBindingOrValue }
    Binding { target: tf.grande; property: "transformOrigin"; value: Item.Left; when: !!tf.grande }
    Text {
        x: 16 + tf.folga; anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Kit.molas ? (1 - tf.f) * 8 : 0
        width: parent.width - x - 16; elide: Text.ElideRight
        text: tf.texto; color: Tema.texto; font.pixelSize: 18; font.weight: Font.Medium
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Tema.linha; opacity: tf.f }
}
