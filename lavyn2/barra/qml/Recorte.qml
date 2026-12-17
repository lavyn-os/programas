// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// imagem com cantos redondos (máscara na placa)
MultiEffect {
    id: eu
    property real raio: 20
    property real rCE: raio; property real rCD: raio; property real rBE: raio; property real rBD: raio   // cantos (opcional)
    maskEnabled: true
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1
    // a máscara na resolução real da tela (no tamanho lógico ela era esticada a 125/150/200% e o canto saía com dente)
    maskSource: ShaderEffectSource {
        hideSource: true; smooth: true
        textureSize: Qt.size(Math.ceil(eu.width * Screen.devicePixelRatio), Math.ceil(eu.height * Screen.devicePixelRatio))
        sourceItem: Rectangle { width: eu.width; height: eu.height; radius: eu.raio; antialiasing: true
                                topLeftRadius: eu.rCE; topRightRadius: eu.rCD; bottomLeftRadius: eu.rBE; bottomRightRadius: eu.rBD }
    }
}
