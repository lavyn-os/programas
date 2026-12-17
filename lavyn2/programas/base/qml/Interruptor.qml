// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Interruptor do Material 3 Expressive: trilho de 52×32; desligado = bolinha pequena sobre o trilho com contorno;
// ligado = bolinha grande com o "certo" sobre a cor principal; ao apertar a bolinha cresce; tudo com mola.
Item {
    id: s
    property bool ligado: false
    // controlado: true = o interruptor só AVISA o toque (mudou) e mostra o valor que o programa der em "ligado"
    // (ligado: algo ligado ao dado continua valendo). false (padrão antigo) = ele mesmo troca "ligado".
    property bool controlado: false
    function tocar(): void { const v = !ligado; if (!controlado) ligado = v; mudou(v) }
    signal mudou(bool v)
    implicitWidth: Kit.m.interruptorL; implicitHeight: Kit.m.interruptorA
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.checked: ligado
    Keys.onSpacePressed: tocar()
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: s.ligado ? Tema.pri : Kit.alfa(Tema.texto, Tema.escuro ? 0.22 : 0.16)
        border.width: 0  // opção B: sem contorno; desligado = cinza cheio
        Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
    }
    Rectangle {
        id: bola
        readonly property int lado: Math.round(s.height * (toque.pressed ? 0.88 : s.ligado ? 0.75 : 0.5))
        width: lado; height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: s.ligado ? s.width - (s.height - width) / 2 - width : (toque.pressed ? 2 : (s.height - width) / 2)
        color: s.ligado ? Tema.onPri : Tema.contorno
        Behavior on x { enabled: (!Kit.redimensionando || Kit.adaptando) && Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        Behavior on width { enabled: (!Kit.redimensionando || Kit.adaptando) && Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
        Simbolo { anchors.centerIn: parent; nome: "object-select-symbolic"; tam: Math.round(s.height / 2); cor: Tema.pri
                  scale: s.ligado ? 1.0 : 0.45
                  Behavior on scale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } }
                  opacity: s.ligado ? 1 : 0; Behavior on opacity { OpacityAnimator { duration: Curvas.tRapido } } }
    }
    MouseArea {
        id: toque
        anchors.fill: parent; anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: s.tocar()
    }
}
