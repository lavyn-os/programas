// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// "Como o saldo cresce" em barras (escolha A do criador em 08/12): até 12 barras ao longo do prazo, cada uma com o
// que a pessoa guardou (cor principal) e, por cima, os juros (verde: a cor informa o ganho). As barras crescem com
// mola, uma depois da outra, e acompanham os campos. serie: [{ d: "mês N", v }] (o Dados.juros)
Item {
    id: b
    property var serie: []
    property real inicial: 0
    property real aporte: 0
    implicitHeight: 240
    readonly property var barras: {
        const n = serie.length, r = []
        if (n < 2) return r
        const q = Math.min(12, n - 1)
        for (let k = 1; k <= q; ++k) {
            const p = serie[Math.round(k * (n - 1) / q)]
            const mes = parseInt(String(p.d).replace(/\D/g, "")) || 0
            const guardado = Math.min(p.v, Math.max(0, inicial) + Math.max(0, aporte) * mes)
            r.push({ mes: mes, guardado: guardado, juros: Math.max(0, p.v - guardado) })
        }
        return r
    }
    readonly property real maior: barras.reduce((m, x) => Math.max(m, x.guardado + x.juros), 1) * 1.08   // folga para a mola
    readonly property color corGuardado: Tema.pri
    readonly property color corJuros: Kit.corForte("verde")
    property bool comLegenda: true          // false: quem usa mostra a legenda (com os valores) por conta própria
    Row {
        id: legenda
        visible: b.comLegenda
        height: visible ? implicitHeight : 0
        spacing: 16
        Repeater {
            model: [[b.corGuardado, qsTr("Você guardou")], [b.corJuros, qsTr("Juros")]]
            Row {
                required property var modelData
                spacing: 6
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: modelData[0] }
                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: Tema.sub; font.pixelSize: 12 }
            }
        }
    }
    Row {
        id: fila
        anchors { left: parent.left; right: parent.right; top: legenda.bottom; topMargin: b.comLegenda ? 12 : 0; bottom: parent.bottom }
        spacing: width >= 520 ? 10 : 5
        readonly property real lado: b.barras.length ? (width - spacing * (b.barras.length - 1)) / b.barras.length : 0
        readonly property real area: height - 22
        // as barras ficam e só a altura muda quando a pessoa digita (com a lista como modelo, todas eram refeitas e
        // cresciam do zero a cada tecla)
        Repeater {
            model: b.barras.length
            Item {
                id: barra
                required property int index
                readonly property var modelData: b.barras[index] || ({ mes: 0, guardado: 0, juros: 0 })
                width: fila.lado; height: fila.height
                property real e: 0
                Behavior on e { SequentialAnimation { PauseAnimation { duration: 45 * barra.index }
                                NumberAnimation { duration: Tema.animar ? 500 : 1; easing.type: Easing.OutCubic } } }
                Component.onCompleted: e = 1
                readonly property real hG: fila.area * modelData.guardado / b.maior * e
                readonly property real hJ: fila.area * modelData.juros / b.maior * e
                Rectangle { id: rG; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(parent.width, 44); radius: Math.min(6, height / 2)
                            y: fila.area - height; height: Math.max(0, barra.hG); color: b.corGuardado
                            Behavior on height { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando) && barra.e === 1 && Tema.animar); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } } }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: rG.width; radius: Math.min(6, height / 2)
                            visible: height > 1
                            y: rG.y - height - 2; height: Math.max(0, barra.hJ); color: b.corJuros
                            Behavior on height { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando) && barra.e === 1 && Tema.animar); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: fila.area + 6; text: barra.modelData.mes
                       color: Tema.sub; font.pixelSize: 11; font.features: { "tnum": 1 } }
            }
        }
    }
    Text { visible: b.comLegenda; anchors { right: parent.right; top: parent.top } text: qsTr("mês a mês"); color: Tema.sub; font.pixelSize: 12 }
}
