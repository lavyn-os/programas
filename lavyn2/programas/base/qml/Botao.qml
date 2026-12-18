// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Window
// Botão do Material 3 Expressive.
//   tipo: "cheio" (o principal, um por tela), "tonal" (contêiner secundário), "suave" (contêiner principal),
//         "destaque" (contêiner terciário: a ação que chama atenção), "plano" (só o texto, na cor principal),
//         "icone" (redondo, só o símbolo)
//   tamanho: "pp" 32, "p" 36, "m" 40 (padrão), "g" 56, "xg" 80
//   selecionado: botão de ligar/desligar (escolhido = cor cheia e canto quadrado suave)
// Só no principal (mola: true; o "destaque" já vem assim) a forma muda com mola: ao apertar vira quadrado de
// cantos suaves e encolhe um pouco; os outros só trocam de cor; a camada de 8 % aparece com o mouse em cima; a dica aparece depois de parar o mouse.
Item {
    id: b
    property string texto
    property string icone
    property string tipo: "tonal"
    property string tamanho: "m"
    property bool selecionado: false
    property bool alternar: false               // true: clicar troca "selecionado"
    property string dica
    // mola só no controle PRINCIPAL da tela (diretriz 02/12 "sem carnaval"): o de destaque tem por padrão;
    // os outros só trocam de cor. Um programa pode ligar (mola: true) na peça central dele.
    property bool principal: false              // a peça central da tela (ex.: "Novo"): ganha a mola
    property bool mola: principal || tipo === "destaque" || tipo === "cheio" || alternar
    readonly property bool isResizing: !!b.Window.window && b.Window.window.isResizing === true
    readonly property int alturaPadrao: ({ pp: 32, p: Kit.altura - 4, m: Kit.altura, g: Kit.m.botaoG, xg: Kit.m.botaoG + 24 })[tamanho] || Kit.altura
    readonly property bool escolhido: selecionado
    property color corTexto: escolhido && tipo !== "cheio" ? Tema.onPri
                           : tipo === "cheio" ? Tema.onPri : tipo === "suave" ? Tema.onCont
                           : tipo === "tonal" ? Tema.onSecCont : tipo === "destaque" ? Tema.onTerCont
                           : tipo === "plano" ? Tema.pri : Tema.texto
    property color corFundo: escolhido && tipo !== "cheio" ? Tema.pri
                           : tipo === "cheio" ? Tema.pri : tipo === "suave" ? Tema.cont
                           : tipo === "tonal" ? Tema.secCont : tipo === "destaque" ? Tema.terCont : "transparent"
    property int tamIcone: Math.round(alturaPadrao * 0.45)
    property bool iconeDepois: false             // a setinha das listas fica depois do texto
    property int larguraMaxima: 0               // desktop: evita botões superesticados em painéis largos
    signal clicado()
    implicitHeight: alturaPadrao
    implicitWidth: {
        const nat = tipo === "icone" || !texto ? alturaPadrao
                  : linha.implicitWidth + (icone ? alturaPadrao * 0.45 + 18 : alturaPadrao * 0.6 * 2)
        return larguraMaxima > 0 ? Math.min(nat, larguraMaxima) : nat
    }
    opacity: enabled ? 1 : 0.38
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: texto || dica
    Accessible.checkable: alternar
    Accessible.checked: selecionado
    Keys.onSpacePressed: area.clicar()
    Keys.onReturnPressed: area.clicar()
    // encolhe sutilmente ao apertar; mola restrita ao controle principal ("mola: true"), demais em OutCubic limpo
    // 16/12: aperto e cantos andam pela Mola (física oficial do M3, guarda a velocidade: apertar e soltar rápido não
    // dá tranco); só o botão principal (mola) tem quique, os outros usam a versão padrão
    scale: molaEscala.valor
    Mola { id: molaEscala; alvo: area.pressed ? (b.mola ? 0.94 : 0.97) : 1; ritmo: "rapida"; quique: b.mola; precisao: 0.001 }
    Mola { id: molaCanto; alvo: b._raioAlvo; ritmo: "rapida"; quique: b.mola }
    readonly property real _raioAlvo: ((area.pressed && (b.mola || b.tipo === "cheio" || b.alternar)) || b.escolhido) && (b.texto || b.tipo !== "icone") ? Kit.raioApertado(fundo.height) : fundo.height / 2
    Rectangle {
        id: fundo
        anchors.fill: parent
        // ao mudar de tamanho (arrastar a borda) o canto segue direto, sem mola
        radius: b.isResizing ? b._raioAlvo : Math.max(0, molaCanto.valor)
        onHeightChanged: molaCanto.saltar(b._raioAlvo)   // mudança de tamanho não anima o canto
        color: b.corFundo
        Behavior on color { enabled: !b.isResizing; ColorAnimation { duration: Curvas.tRapido } }
        border.width: b.activeFocus ? 2 : 0
        border.color: Kit.alfa(Tema.pri, 0.6)
    }
    Toque { id: toque; raio: fundo.radius; apertado: area.pressed; dentro: area.containsMouse }
    Row {
        id: linha
        anchors.centerIn: parent
        spacing: Math.round(b.alturaPadrao * 0.2)
        layoutDirection: b.iconeDepois ? Qt.RightToLeft : Qt.LeftToRight
        Simbolo {
            nome: b.icone; visible: !!b.icone; cor: b.corTexto; tam: b.tamIcone; anchors.verticalCenter: parent.verticalCenter
            scale: area.pressed ? 0.90 : (b.escolhido && area.containsMouse) ? 1.06 : 1.0
            Behavior on scale { enabled: Kit.molas && !b.isResizing; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } }
        }
        Text {
            text: b.texto; visible: !!b.texto; color: b.corTexto
            width: b.larguraMaxima > 0 ? Math.min(implicitWidth, Math.max(40, b.larguraMaxima - (b.icone ? b.tamIcone + 30 : 28))) : implicitWidth
            elide: b.larguraMaxima > 0 ? Text.ElideRight : Text.ElideNone
            font.pixelSize: b.alturaPadrao >= 56 ? 16 : b.alturaPadrao >= 40 ? 14 : 13
            font.weight: b.tipo === "cheio" || b.escolhido ? Font.DemiBold : Font.Medium
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
        }
    }
    // só há dica quando ela diz algo a mais que o próprio botão (sem isto um botão sem dica mostrava uma bolha vazia,
    // um pedacinho preto em cima dele: criador, 03/12/2026, "aquele botão estranho do mouse")
    readonly property bool temDica: !!b.dica && b.dica !== b.texto
    // a bolha só é criada nos botões que têm dica (antes: Timer + Rectangle + Text em todo botão, F7 08/12)
    Loader {
        id: carregaDica
        active: b.temDica
        // 18/12 (criador: "a legenda que fica atrás escondida na janela"): a bolha sai de dentro do botão e vai para a
        // camada de cima da janela — antes, o z só valia entre os vizinhos do botão, e a barra de título, cartões
        // desenhados depois e áreas com recorte cobriam ou cortavam a legenda
        parent: b.Window.contentItem ? b.Window.contentItem : b
        z: 100000
        visible: b.visible && b.opacity > 0.01   // fora do botão, ela some sozinha quando o botão some (troca de página)
        property real _bx: 0
        property real _by: 0
        // 17/12 (criador: a legenda do Fechar ficava atrás, cortada na borda da janela): centrada no botão, mas sem
        // passar dos lados da janela — perto da borda ela desliza para dentro
        property real _dx: 0
        x: _bx + (b.width - width) / 2 + _dx
        // 11/12 (criador: faixa preta ao passar no ícone de pesquisa): a bolha em cima era cortada pela área que
        // recorta o conteúdo e só sobrava a borda de baixo, preta; perto do topo da janela ela abre embaixo do botão
        property bool _embaixo: false
        Component.onCompleted: if (Kit.dicasTeste) Qt.callLater(posicionar)
        function posicionar() {
            if (!b || !b.Window.window) return
            const pos = carregaDica.parent === b ? Qt.point(0, 0) : b.mapToItem(carregaDica.parent, 0, 0)
            carregaDica._bx = pos.x; carregaDica._by = pos.y
            let p = b.parent, perto = b.mapToItem(null, 0, 0).y < 90
            while (p && !perto) { if (p.clip && b.mapToItem(p, 0, 0).y < 40) perto = true; p = p.parent }
            carregaDica._embaixo = perto
            const jw = b.Window.window.width, lw = carregaDica.width
            if (jw > 0 && lw > 0) {
                const esq = b.mapToItem(null, 0, 0).x + (b.width - lw) / 2
                carregaDica._dx = Math.max(12, Math.min(jw - lw - 12, esq)) - esq
            }
        }
        Connections { target: area; function onContainsMouseChanged() { if (area.containsMouse) carregaDica.posicionar() } }
        y: _by + (_embaixo ? b.height + 6 : -height - 6)
        sourceComponent: Rectangle {
            id: bolhaDica
            Timer { id: esperaDica; interval: 700; running: area.containsMouse && !area.pressed }
            visible: opacity > 0.01
            opacity: Kit.dicasTeste ? 1 : (esperaDica.running || !area.containsMouse || area.pressed ? 0 : 1)
            Behavior on opacity { OpacityAnimator { duration: Curvas.tRapido } }
            width: Math.min(rotDica.implicitWidth + 20, 320); height: rotDica.implicitHeight + 10; radius: Math.min(Kit.m.dica, height / 2)
            color: Tema.escuro ? Tema.claro : Tema.texto
            Text { id: rotDica; x: 10; y: 5; width: parent.width - 20; text: b.dica; wrapMode: Text.Wrap
                   color: Tema.escuro ? Tema.texto : Tema.barra; font.pixelSize: 12 }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function clicar() { if (b.alternar) b.selecionado = !b.selecionado; b.clicado() }
        onPressed: (m) => toque.onde = Qt.point(m.x, m.y)
        onClicked: clicar()
    }
}
