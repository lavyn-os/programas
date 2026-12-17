// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Um objeto realista do padrão do 2.0 (Blender, aprovado em 02/12/2026): a animação da AÇÃO toca UMA vez e para no
// último quadro. Os quadros vêm numa folha só (NOME-folha.png, linha por linha, montada por
// ferramentas/realistas/folha.py ou folhas-de-webp.py), porque o Qt não lê WebP sem um plugin a mais. Sem animação (Tema.animar falso,
// ou antes de tocar) aparece o quadro final parado.
Item {
    id: o
    property url folha                 // a folha de quadros
    property int quadros: 1            // quantos quadros há na folha
    property int colunas: 1            // quadros por linha
    property int quadroL: 480          // tamanho de um quadro na folha (px)
    property int quadroA: 360
    property int fps: 30
    implicitWidth: quadroL / 2; implicitHeight: quadroA / 2

    // o quadro que aparece (o último = o objeto assentado)
    property int quadro: quadros - 1
    // interface 5 "Expressivo" (criador, 09/12/2026: "nas ilustrações trocamos por algo que lembre o ícone do programa"):
    // no lugar do objeto realista, o desenho do ícone do programa, inclinado, que entra com um pulinho e para
    // 09/12/2026 (criador: "porque tá tudo repetido?"): o desenho do ícone só onde pedirem (topo e tela vazia); os
    // cartões e as faixas ficam com o objeto próprio de cada assunto
    property bool doIcone: false
    readonly property bool _exp: Kit.expressivo && doIcone
    readonly property string _miolo: _exp ? Ponte.miolo() : ""
    Image {
        id: icoExp
        visible: o._exp && !!o._miolo
        source: o._miolo
        anchors.centerIn: parent
        width: Math.min(o.width, o.height) * 0.78; height: width
        sourceSize: Qt.size(320, 320); smooth: true
        rotation: -8
        property real e: 1
        scale: 0.86 + 0.14 * e; opacity: 0.4 + 0.6 * e
        NumberAnimation on e { id: entrar; running: false; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
    }
    function tocar() {
        if (_exp) { if (Tema.animar) entrar.restart(); return }
        if (!Tema.animar || quadros < 2) { parar(); return }
        quadro = 0
        relogio.restart()
    }
    function parar() { relogio.stop(); quadro = quadros - 1 }
    onQuadrosChanged: quadro = quadros - 1
    Timer {
        id: relogio
        interval: Math.round(1000 / o.fps); repeat: true
        onTriggered: { if (o.quadro >= o.quadros - 1) stop(); else o.quadro++ }
    }

    // a folha inteira atrás de uma janelinha do tamanho de um quadro; a folha anda (sem o limite de 2048 px de
    // textura do AnimatedSprite, que cortava as folhas maiores)
    Item {
        visible: !o._exp || !o._miolo
        anchors.fill: parent
        clip: true
        Image {
            id: folhaImg
            // o tamanho do quadro vem da própria folha (largura / colunas): o banner pedia 400 px, mas a maioria das
            // folhas tem quadros de 320 px e a janelinha mostrava pedaço de dois quadros
            readonly property real ql: sourceSize.width > 0 ? sourceSize.width / Math.max(1, o.colunas) : o.quadroL
            readonly property real qa: ql * o.quadroA / o.quadroL           // mesma proporção (4:3)
            readonly property real k: o.width / ql
            source: o.folha
            asynchronous: true
            cache: true
            visible: status === Image.Ready
            smooth: true
            // posições em pixel inteiro da tela (fração de pixel = quadro borrado)
            readonly property real dpr: Math.max(1, Screen.devicePixelRatio)
            width: Math.round(sourceSize.width * k * dpr) / dpr; height: Math.round(sourceSize.height * k * dpr) / dpr
            x: -Math.round((o.quadro % o.colunas) * ql * k * dpr) / dpr
            y: -Math.round(Math.floor(o.quadro / o.colunas) * qa * k * dpr) / dpr
        }
    }
}
