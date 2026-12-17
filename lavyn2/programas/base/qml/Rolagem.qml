// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Página que rola para baixo (nunca para os lados), com a coluna no meio e no máximo Kit.larguraMaxima de largura
Flickable {
    id: f
    default property alias conteudo: coluna.data
    property alias coluna: coluna
    property int folgaTopo: 14
    property int margem: 16               // dos lados (as Configurações da proposta A usam mais, 17/12)
    property bool preencher: false        // a coluna ocupa a altura toda (para coisas presas no pé)
    clip: true
    contentWidth: width
    contentHeight: Math.max(coluna.implicitHeight + folgaTopo + 24, preencher ? height : 0)
    // fim da lista (Material You, 10/12/2026): em vez de bater e parar, o conteúdo ESTICA um pouco na ponta e volta
    // com a mola de efeito; o conteúdo não sai do lugar (StopAtBounds no movimento), só a escala muda
    boundsBehavior: Kit.molas && Kit.esticar ? Flickable.DragAndOvershootBounds : Flickable.StopAtBounds
    boundsMovement: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    pixelAligned: true                    // posição sempre em pixel inteiro: texto nítido e sem repintar ao rolar
    RodaSuave { id: roda; lista: f }
    // MOLDE 08/12 (escolha C do criador, "Entrada das páginas"): ao aparecer, o conteúdo cresce de 94 % para 100 % e
    // clareia (zoom de contêiner do Material 3); entrar = false desliga (páginas que já animam por conta própria)
    property bool entrar: true
    function _entrar() { if (entrar && Tema.animar && Kit.molas) animEntrada.restart() }
    onVisibleChanged: if (visible) _entrar()
    Component.onCompleted: _entrar()
    ParallelAnimation {
        id: animEntrada
        NumberAnimation { target: coluna; property: "scale"; from: 0.96; to: 1; duration: Kit.tEspPadrao; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspPadrao) }
        // M3 "desbotar através" (fade through): 96 % → 100 % com a mola espacial padrão e o desbotar de efeito
        NumberAnimation { target: coluna; property: "opacity"; from: 0; to: 1; duration: Kit.tEfeitoLento; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEfeito }
    }
    Column {
        id: coluna
        width: Math.min(f.width - 2 * f.margem, Kit.larguraMaxima - 32)
        x: Math.round((f.width - width) / 2)
        y: f.folgaTopo
        height: f.preencher ? Math.max(implicitHeight, f.height - f.folgaTopo - 24) : implicitHeight
        spacing: 12
        transformOrigin: Item.Top
        transform: Scale {
            readonly property real puxado: Math.abs(f.verticalOvershoot)
            origin.y: f.verticalOvershoot < 0 ? 0 : coluna.height
            yScale: 1 + Math.min(0.05, puxado / Math.max(1, f.height) * 0.6)
        }
    }
    // a barra de rolagem (17/12, criador: "rolagem nas janelas que não tem"): antes era filha do conteúdo e rolava
    // junto, saindo de vista. Agora fica presa na lateral da página: fina, aparece ao rolar ou com o ponteiro na borda, engrossa
    // com o ponteiro em cima e pode ser arrastada; some 1,2 s depois de parar
    readonly property real _sobra: Math.max(1, f.contentHeight - f.height)
    // 17/12 (criador: "fica piscando até eu encostar o mouse… odeio distrações"): mexer o mouse na página não acende mais
    // a barra; só rolar, ou chegar o ponteiro na borda direita, onde ela fica
    Timer { id: verBarra; interval: 1200 }
    Item {
        id: trilho
        parent: f; z: 10
        visible: f.contentHeight > f.height + 1
        x: f.width - width; width: 14; height: f.height
        readonly property bool perto: mRol.containsMouse || mRol.pressed
        Rectangle {
            id: alca
            anchors.right: parent.right; anchors.rightMargin: 3
            width: trilho.perto ? 7 : 4; radius: width / 2
            height: Math.max(32, f.height * f.height / Math.max(f.height, f.contentHeight))
            y: Math.round(Math.max(0, Math.min(1, f.contentY / f._sobra)) * (trilho.height - height))
            color: Kit.alfa(Tema.texto, trilho.perto ? 0.42 : 0.24)
            opacity: f.moving || roda.anim.running || roda.ativo || trilho.perto || verBarra.running ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Curvas.tMedio } }
            Behavior on width { NumberAnimation { duration: Curvas.tRapido } }
        }
        MouseArea {
            id: mRol
            anchors.fill: parent; hoverEnabled: true; preventStealing: true
            property real pega: 0
            function levar(yy) { f.contentY = Math.max(0, Math.min(1, (yy - pega) / Math.max(1, trilho.height - alca.height))) * f._sobra }
            onPressed: m => { pega = (m.y >= alca.y && m.y <= alca.y + alca.height) ? m.y - alca.y : alca.height / 2; levar(m.y) }
            onPositionChanged: m => { if (pressed) levar(m.y) }
            onExited: verBarra.restart()
        }
    }
}
