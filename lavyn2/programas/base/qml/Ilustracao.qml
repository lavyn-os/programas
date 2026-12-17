// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Ilustração do Material 3 Expressive (diretrizes do 2.0): UMA forma da interface (biscoito, trevo, flor, sol) na cor
// principal do tema com o símbolo por cima, que muda sozinha com o papel de parede e no escuro (sem enfeites de fundo
// desde 02/12/2026). Sem desfoque. Entra com mola uma vez e para (sem girar, sem
// reagir ao mouse: diretriz "sem carnaval", 02/12).
// Uso: Ilustracao { simbolo: "alarm-symbolic"; variante: 2; width: 220; height: 180 }
Item {
    id: il
    // DESLIGADA (criador, 02/12/2026: "remover esses ícones de uma vez pra quando os aplicativos estiverem prontos
    // receber uma ilustração realista"): não aparece e não ocupa lugar em colunas; cada programa ganha o objeto
    // realista dele (ObjetoReal) quando ficar pronto
    visible: false
    property string simbolo: "starred-symbolic"
    property int variante: 0                 // 0 a 5: muda a composição (formas e posições)
    property bool viva: true                 // sem efeito desde 02/12 (a ilustração não gira mais); fica para os programas
    implicitWidth: 220; implicitHeight: 180
    readonly property real lado: Math.min(width, height)
    readonly property var formas: [["biscoito9", "flor", "trevo"], ["biscoito12", "biscoito4", "biscoito7"], ["trevo", "biscoito9", "sol"],
                                   ["flor", "biscoito6", "biscoito12"], ["sol", "trevo", "biscoito4"], ["biscoito6", "sol", "flor"]][variante % 6]
    property real entrada: 0
    Component.onCompleted: entrada = 1
    Behavior on entrada { enabled: Kit.molas; SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.002 } }
    property real giro: 0
    // sóbria (diretriz 02/12 "sem carnaval"): entra uma vez com mola e PARA; não gira nem muda com o mouse
    // desligada: o conteúdo nem é criado (a Forma calculava os pontos à toa e dava "Binding loop" em "pontos" no
    // Notyn e no Tempo, 08/12)
    Loader {
        anchors.fill: parent
        active: il.visible
        sourceComponent: Item {
    // sem os enfeites de fundo (forma grande, detalhe no canto, pílula e ponto): o criador achou feio (02/12/2026).
    // Fica só a forma principal com o símbolo, um pouco maior, no jeito "tonal suave" (escolha do criador, 02/12): a
    // forma no tom claro (contêiner secundário) e o símbolo na cor principal
    // a forma principal com o símbolo
    Forma {
        id: principal
        width: il.lado * 0.66; height: width
        anchors.centerIn: parent
        tipo: il.formas[1]
        cor: Tema.secCont; giro: il.giro * 0.5
        scale: 0.4 + 0.6 * il.entrada
    }
    Simbolo {
        anchors.centerIn: parent
        nome: il.simbolo; tam: Math.round(il.lado * 0.28); cor: Tema.pri
        scale: il.entrada
    }
    }
    }
}
