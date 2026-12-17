// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 (escolha C do criador, "Sobretítulo e resumo"): o título de cada página. O nome do programa pequeno e
// em maiúsculas na cor principal, o título grande e leve, a frase e pílulas de resumo (a primeira cheia).
// Uso: CabecalhoPagina { programa: qsTr("Relógio"); titulo: qsTr("Alarmes"); sub: "…"; resumo: ["2 ligados", "5 no total"] }
Column {
    id: c
    property string titulo
    property string sub
    property string programa: Qt.application.displayName
    property var resumo: []
    width: parent ? parent.width : 400
    spacing: 6
    // interface 5 "Expressivo" (09/12/2026): título grosso e o desenho do ícone do programa, grande e inclinado, à direita
    readonly property bool _exp: Kit.expressivo
    readonly property string _miolo: _exp ? Ponte.miolo() : ""
    readonly property bool _comIcone: _exp && !!_miolo && width >= 560
    readonly property real _largTexto: _comIcone ? width - 150 : width
    Item {
        width: parent.width; height: 0
        Image { id: icone; visible: c._comIcone; source: c._miolo; width: 120; height: 120; sourceSize: Qt.size(Math.ceil(120 * Screen.devicePixelRatio), Math.ceil(120 * Screen.devicePixelRatio)); rotation: -8; smooth: true
                x: parent.width - width - 12; y: 4
                // momento principal (M3 Expressivo, 16/12): quando a página aparece, o ícone entra girando e passa um
                // pouco da inclinação antes de assentar (mola espacial), junto com a cascata dos textos
                Cascata { alvo: icone; aoAparecer: true; indice: 1; onComecou: giro.restart() }
                NumberAnimation { id: giro; target: icone; property: "rotation"; from: -26; to: -8; duration: Kit.tEspPadrao * 1.4
                                  easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspPadrao) } }
    }
    Text { id: sobre; visible: !!c.programa; text: c.programa.toUpperCase(); color: Tema.pri; font.pixelSize: 12; font.weight: Font.Bold; font.letterSpacing: 1.4
           Cascata { alvo: sobre; aoAparecer: true; indice: 0 } }
    // 17/12: 40 como nas Configurações, no Notyn e no Zelo; se não couber, encolhe até 28 antes de cortar
    Text { id: tit; width: c._largTexto; text: c.titulo; color: Tema.texto; font.pixelSize: 40
           fontSizeMode: Text.HorizontalFit; minimumPixelSize: 28
           font.weight: Font.Bold; font.letterSpacing: -0.8; elide: Text.ElideRight
           // 16/12 (criador, "fechou com os títulos nesse estilo, moderno"): o título da Vitryn (Faixa) em todos os
           // programas — sobretítulo pequeno colorido, título em negrito com letras juntinhas e a frase cinza
           Accessible.role: Accessible.Heading
           Cascata { alvo: tit; aoAparecer: true; indice: 1 } }
    Text { id: frase; width: c._largTexto; text: c.sub; visible: !!c.sub; color: Tema.sub; font.pixelSize: 14; wrapMode: Text.Wrap
           Cascata { alvo: frase; aoAparecer: true; indice: 2 } }
    Item { width: 1; height: 6; visible: c.resumo.length > 0 }
    Flow {
        width: c._largTexto; spacing: 8; visible: c.resumo.length > 0
        Repeater {
            model: c.resumo
            Rectangle {
                required property var modelData
                required property int index
                height: 32; radius: 16; width: tx.implicitWidth + 28
                color: index === 0 ? Tema.pri : Tema.secCont
                property real e: 0
                opacity: e; scale: 0.85 + 0.15 * e
                Behavior on e { NumberAnimation { duration: Curvas.tMedio + 80 * index; easing.type: Easing.OutCubic } }
                Component.onCompleted: e = 1
                Text { id: tx; anchors.centerIn: parent; text: modelData; font.pixelSize: 13; font.weight: Font.Medium
                       color: index === 0 ? Tema.onPri : Tema.onSecCont }
            }
        }
    }
}
