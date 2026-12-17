// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
// A janela dos programas do 2.0 (a mesma casca dos de GTK, apps/casca.py): título de 40 px no tom da cor principal,
// ícone e nome, a setinha com o tamanho da janela, cantos de 14 e o fundo lateral do kit.
// Até 600 px de largura a janela fica "compacta" (o programa recolhe a lateral).
Window {
    id: jan
    property string nome: Qt.application.displayName
    property int larguraNormal: 1240
    property int alturaNormal: 800
    property var opcoesCelular: []
    default property alias conteudo: area.data
    property alias noTitulo: noTitulo.data              // ao lado do nome (as abas do Bloco)
    property alias noTituloDireita: noTituloDireita.data   // antes dos botões da janela
    readonly property bool cheia: visibility === Window.Maximized || visibility === Window.FullScreen
    // MOLDE 08/12 (escolha B do criador): "Normal | Avançado" SEMPRE no meio da barra de título de todos os programas.
    // O programa lê "avancado" e mostra as páginas/ajustes a mais; temAvancado: false só nos assistentes e diálogos.
    // 09/12 (criador): "Normal | Avançado" só nos programas que tinham no 1.0, mais o Arkyn; Configurações não (já é completo); os demais
    // ficam completos (tudo à mostra, sem os botões).
    readonly property var _mexemFundo: ["envyn", "escudo", "fluxo", "forja", "irynestudio", "kodmax", "melyn",
                                         "notyn", "reflex", "revelyn", "zelo", "arkyn"]   // os do 1.0 (seletor_modo) + Arkyn; Momentyn saiu (09/12: o Avançado não mostrava nada)
    property bool temAvancado: _mexemFundo.indexOf(Qt.application.name) >= 0
    readonly property Item vagaPesquisa: vagaPesquisa
    property bool avancado: !temAvancado
    // 08/12 à tarde: o nível de cor do programa (Kit.sobriedade): 0 = cada assunto com a sua cor, 1 = uma cor, 2 = sóbrio
    property int sobriedade: 0
    onSobriedadeChanged: if (Kit.sobrioForcado === "") Kit.sobriedade = sobriedade
    property bool comTitulo: true                       // false: sem a barra de título (assistentes em tela cheia)
    // Quando a decoração nativa KDecoration3 do Lavyn está ativa, o KWin desenha moldura, título, sombra e resize na GPU
    // sem superfície transparente CSD — elimina completamente a trepidação no redimensionamento em Wayland (NVIDIA/Intel/AMD).
    property bool molduraNativa: comTitulo && Ponte.temDecoracaoNativa
    readonly property bool _temBarraExtra: temAvancado || noTitulo.children.length > 0 || noTituloDireita.children.length > 0
    // 10/12/2026 (como o Chrome): o KWin dá a borda, a sombra e o vidro; o título com abas e Normal | Avançado é sempre nosso
    readonly property bool _mostrarTituloInterno: comTitulo
    // compacta e densidade com HISTERESE: perto de um limite, poucos pixels de vai e vem no arraste não ficam
    // trocando o layout (a troca só vale depois de passar 12 px do limite no sentido contrário)
    readonly property alias compacta: _classe.compacta
    readonly property alias densidade: _classe.densidade
    QtObject {
        id: _classe
        property bool compacta: jan.width <= 600
        property string densidade: jan.width < 560 ? "compacta" : jan.width < 920 ? "media" : "ampla"
        function atualizar() {
            const w = jan.width, f = 12
            const c = compacta ? w <= 600 + f : w <= 600 - f
            if (c !== compacta) compacta = c
            const d = densidade === "compacta" ? (w < 560 + f ? "compacta" : w < 920 ? "media" : "ampla")
                    : densidade === "media" ? (w < 560 - f ? "compacta" : w < 920 + f ? "media" : "ampla")
                    : (w < 560 ? "compacta" : w < 920 - f ? "media" : "ampla")
            if (d !== densidade) densidade = d
        }
        Component.onCompleted: { compacta = jan.width <= 600; densidade = jan.width < 560 ? "compacta" : jan.width < 920 ? "media" : "ampla" }
    }
    // o raio dos cantos acompanha o tamanho (compacta 18, normal 14, maximizada 0) com a curva padrão do M3
    // 09/12/2026 (criador): cantos levemente arredondados, como uma janela comum (a rebarba era o contorno, que saiu)
    // o mesmo canto da janela do Claude e das outras com a decoração do Lavyn (decoracao: 14 px reais, 18 se estreita),
    // dividido pelo tamanho da interface (QT_SCALE_FACTOR) para ficar igual na tela
    readonly property real _escalaInterface: Number(Ponte.ambiente("QT_SCALE_FACTOR")) || 1
    property real _raioAlvo: cheia ? 0 : Math.round((width * _escalaInterface <= 560 ? 18 : 14) / _escalaInterface)
    property real _raioVivo: _raioAlvo
    Behavior on _raioVivo { enabled: Kit.molas && !jan.redimensionando; SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } }
    readonly property real raio: Math.max(0, _raioVivo)
    readonly property bool isResizing: fimDoResize.running
    // "redimensionando": verdadeiro do primeiro passo do arraste até 150 ms sem mudança de tamanho; também em Kit.redimensionando
    readonly property bool redimensionando: fimDoResize.running
    onRedimensionandoChanged: Kit.redimensionando = redimensionando
    readonly property int _nivelLargura: width <= 600 ? 0 : width <= 840 ? 1 : width <= 1200 ? 2 : 3
    on_NivelLarguraChanged: { Kit.adaptando = true; fimAdaptar.restart() }
    Timer { id: fimAdaptar; interval: 460; onTriggered: Kit.adaptando = false }
    property bool _vidroNoResize: false
    readonly property alias avisinho: avisinho
    function avisar(t, s) { avisinho.mostrar(t, s) }
    function alternarMaximizar() { if (cheia) showNormal(); else showMaximized() }
    title: nome
    width: larguraNormal; height: alturaNormal
    minimumWidth: 386; minimumHeight: 352
    flags: molduraNativa ? Qt.Window : Qt.Window | Qt.FramelessWindowHint
    // No modo molduraNativa a superfície cliente é 100% OPACA (igual Chrome/ChatGPT): no Wayland + NVIDIA 550,
    // superfície cliente transparente + enableBlurBehind dispara dessincronização/trepidação no resize.
    // O vidro/blur da barra de título, cantos arredondados e sombra GPU ficam a cargo do plugin KDecoration3 no KWin.
    color: "transparent"
    readonly property bool _tituloDeVidro: false
    // 11/12 (criador: "na barra também na mesma tonalidade"; "barra, seletores e controles têm blur estático"):
    // Mica estática na barra de título dos programas (sem blur dinâmico do KWin) e sólida no corpo/lateral.
    readonly property bool _comMica: Ponte.papelMica !== "" && _mostrarTituloInterno

    // a borda fina como a da janela do Claude (criador, 09/12/2026): 1 px meio transparente, por dentro do mesmo canto
    Rectangle {
        z: 1000
        visible: !jan.cheia
        anchors.fill: parent; radius: jan.raio; color: "transparent"; antialiasing: true
        border.width: 1; border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.09)
    }

    // lista por cima de tudo (Escolha, menu da setinha)
    property var _escolher: null
    property Item _ancoraLista: null
    property real _listaFechouEm: 0
    function abrirLista(ancora, opcoes, atual, escolher) {
        // clicar de novo no botão que abriu fecha (o "clicar fora" pode ter fechado neste mesmo clique)
        if (ancora === _ancoraLista && (lista.aberta || Date.now() - _listaFechouEm < 300)) { lista.aberta = false; _ancoraLista = null; return }
        _ancoraLista = ancora
        const p = ancora.mapToItem(fundo, 0, ancora.height + 4)
        lista.opcoes = opcoes; lista.atual = atual; _escolher = escolher
        lista.largura = Math.max(ancora.width, 180)
        lista.x0 = Math.min(p.x, fundo.width - lista.largura - 8)
        const alt = Math.min(opcoes.length * 40 + 12, 360)
        lista.y0 = p.y + alt > fundo.height - 8 ? Math.max(48, p.y - ancora.height - 8 - alt) : p.y
        lista.aberta = true
    }

    Rectangle {
        id: fundo
        anchors.fill: parent
        radius: jan.raio
        color: jan._tituloDeVidro ? "transparent" : Kit.moldura
        // Mica (criador, 10/12/2026: "em todos os apps quero esse efeito, bem discreto mesmo"): o papel de parede MUITO
        // borrado (o mesmo cache da barra) por baixo do título e da lateral, com véu forte da cor da moldura. No Wayland o
        // programa não sabe onde a janela está na tela: o papel (do tamanho da tela) fica CENTRADO na janela. Como a Mica
        // é muito borrada, a diferença do recorte exato não aparece. Sem placa/leve (Ponte.papelMica vazio): sólido.
        Item {
            id: mica
            visible: false
            // 11/12 (criador, foto do Arkyn: "não quero blur em uma determinada parte do painel, só em peças como botões ou
            // controles"): a Mica fica só atrás da barra de título; a lateral e o corpo voltam sólidos (regra de 09/12)
            width: parent.width; height: titulo.height
            layer.enabled: visible && jan.raio > 0
            layer.effect: Recorte { raio: jan.raio; rBE: 0; rBD: 0 }
            Image {
                x: (parent.width - width) / 2; y: (parent.height - height) / 2
                width: Math.max(Screen.width, parent.width); height: Math.max(Screen.height, parent.height)   // nunca menor que a janela
                source: Ponte.papelMica; smooth: true; asynchronous: true; cache: true; fillMode: Image.Stretch
            }
            Rectangle { anchors.fill: parent; color: Kit.alfa(Kit.moldura, Tema.escuro ? 0.74 : 0.72) }   // 11/12 (criador: "molduras mais transparentes, ornando com a barra e menus")
        }
        // interface 5 (09/12): com o título de vidro, o corpo é pintado só abaixo dele (o título deixa ver o desfoque)
        // 09/12 (criador: "não tá colada, tem uma fresta"): a parte de cima do corpo é reta e sem suavização, para encostar
        // no título sem linha meio transparente; os cantos redondos ficam só no pé
        Rectangle {
            visible: jan._tituloDeVidro
            y: titulo.height; width: parent.width; height: Math.max(0, parent.height - y - jan.raio * 2)
            color: Kit.moldura; antialiasing: false
        }
        Rectangle {
            visible: jan._tituloDeVidro
            y: Math.max(titulo.height, parent.height - jan.raio * 2 - 1); width: parent.width; height: parent.height - y
            color: Kit.moldura; bottomLeftRadius: jan.raio; bottomRightRadius: jan.raio
        }
        Rectangle {
            id: titulo
            // a altura cai num pixel inteiro da tela (com a escala 1,2, 44 dava 52,8 px e abria uma fresta entre o título e o corpo)
            width: parent.width; height: jan._mostrarTituloInterno ? Math.round((jan.molduraNativa || Kit.expressivo ? 44 : 52) * jan._escalaInterface) / jan._escalaInterface : 0
            visible: jan._mostrarTituloInterno
            topLeftRadius: jan.raio; topRightRadius: jan.raio; bottomLeftRadius: 0; bottomRightRadius: 0
            // B: a barra de título segue a cor do próprio aplicativo (unida à lateral/moldura)
            color: jan._tituloDeVidro ? (Tema.escuro ? Qt.rgba(0.08, 0.08, 0.09, 0.82) : Qt.rgba(1, 1, 1, 0.82))
                 : Kit.expressivo ? (jan.active ? Kit.titulo : Kit.tituloParado)
                 : Kit.misturar(jan.active ? Kit.titulo : Kit.tituloParado, Tema.secCont, Tema.escuro ? 0.14 : 0.25)
            Behavior on color { enabled: !jan.isResizing; ColorAnimation { duration: Curvas.tRapido } }
            // granulado do vidro (criador, 10/12/2026: "80% opaco e aplicar granulado"): pontinhos claros e escuros
            // sorteados UMA vez por largura, bem leves; o desfoque do KWin fica por trás
            // fino (criador, 10/12: "o ruído ainda tá grande"): textura pronta, 1 ponto = 1 pixel REAL da tela
            Item {
                anchors.fill: parent; clip: true; visible: false   // ruído tirado (10/12, vibrância)
                opacity: Tema.escuro ? 0.12 : 0.10     // "mais ruído", "mais fino" (10/12)
                Image {
                    readonly property real f: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
                    width: parent.width * f; height: parent.height * f
                    scale: 1 / f; transformOrigin: Item.TopLeft
                    source: "base/arte/granulado.png"; fillMode: Image.Tile; smooth: false
                }
            }
            Rectangle {                  // Mica: brilho fino só no topo, sumindo nas pontas
                visible: jan._comMica && !jan.cheia
                x: jan.raio * 0.7; y: 0; width: Math.max(0, parent.width - jan.raio * 1.4); height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0) }
                    GradientStop { position: 0.2; color: Qt.rgba(1, 1, 1, Tema.escuro ? 0.10 : 0.30) }
                    GradientStop { position: 0.8; color: Qt.rgba(1, 1, 1, Tema.escuro ? 0.10 : 0.30) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
                }
            }
            TapHandler { enabled: true; acceptedButtons: Qt.LeftButton; onDoubleTapped: jan.alternarMaximizar() }
            DragHandler { enabled: true; target: null; grabPermissions: PointerHandler.TakeOverForbidden
                          onActiveChanged: if (active) jan.startSystemMove() }
            Row {
                id: marca
                visible: true
                x: 12; height: parent.height; spacing: 8
                IconePrograma {                  // tingido na cor do tema com "Ícones temáticos" ligado
                    anchors.verticalCenter: parent.verticalCenter
                    tam: 28; sourceSize: Qt.size(Math.ceil(28 * Screen.devicePixelRatio), Math.ceil(28 * Screen.devicePixelRatio))
                }
                Text { anchors.verticalCenter: parent.verticalCenter; text: jan.nome; color: Tema.texto; font.pixelSize: 15; font.weight: Font.Medium }
                Botao {
                    id: seta
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 24; implicitHeight: 24; tipo: "icone"; icone: "pan-down-symbolic"; tamIcone: 14; dica: qsTr("Tamanho da janela")
                    onClicado: jan.abrirLista(seta, ["Normal", "Compacta", "Média", "Maximizada"], -1, (i) => {
                        if (i === 3) { jan.showMaximized(); return }
                        jan.showNormal()
                        const t = [[jan.larguraNormal, jan.alturaNormal], [460, 720], [840, 640]][i]
                        jan.width = t[0]; jan.height = t[1]
                    })
                }
            }
            Row {
                id: noTitulo
                anchors {
                    left: false ? parent.left : marca.right
                    leftMargin: false ? 12 : 18
                    right: noTitulo.children.length > 0 ? vagaAvancado.left : noTituloDireita.left
                    rightMargin: 8
                }
                height: parent.height; spacing: 2
            }
            Row {
                id: noTituloDireita
                anchors {
                    right: false ? parent.right : controles.left
                    rightMargin: false ? 8 : 4
                }
                height: parent.height; spacing: 2
            }
            // a pesquisa do programa fica no meio da barra de título (criador, 08/12); a BarraLateral põe o campo dela aqui
            Item {
                id: vagaPesquisa
                readonly property bool usada: children.length > 0 && children[0].visible
                // com abas no título (Bloco, Calculadora) a pesquisa começa depois delas
                // (um enchimento da largura toda, como a busca própria do E-mail, não conta)
                readonly property real esq: noTitulo.children.length > 0 && noTitulo.childrenRect.width < noTitulo.width - 40 ? noTitulo.x + noTitulo.childrenRect.width + 12
                                          : (false ? 0 : marca.x + marca.width) + 12
                readonly property real dir: (vagaAvancado.visible ? vagaAvancado.x : false ? noTituloDireita.x : controles.x) - 12
                width: Math.max(0, Math.min(360, dir - esq))   // menor (criador, 08/12); height: 40
                anchors.verticalCenter: parent.verticalCenter
                x: Math.min(dir - width, Math.max(esq, Math.round((parent.width - width) / 2)))
            }
            // Normal | Avançado: no meio do título (à esquerda quando a pesquisa ocupa o meio); com abas no título (Bloco) vai para a direita, antes dos botões
            GrupoBotoes {
                id: vagaAvancado
                visible: jan.temAvancado
                anchors.verticalCenter: parent.verticalCenter
                // no meio, mas nunca por cima do nome (janela compacta)
                x: noTitulo.children.length > 0 ? noTituloDireita.x - width - 8
                   : vagaPesquisa.usada ? noTituloDireita.x - width - 8   // à direita quando a pesquisa ocupa o meio (criador, 08/12)
                   : Math.max(false ? 12 : marca.x + marca.width + 12, Math.round((parent.width - width) / 2))
                tamanho: "pp"; controlado: true
                opcoes: jan.compacta ? [["", "user-home-symbolic"], ["", "lavyn-ajustes-symbolic"]]
                                     : [[qsTr("Normal"), "user-home-symbolic"], [qsTr("Avançado"), "lavyn-ajustes-symbolic"]]
                atual: jan.avancado ? 1 : 0
                onEscolhido: (i) => jan.avancado = i === 1
            }
            Row {
                id: controles
                visible: true
                anchors.right: parent.right; anchors.rightMargin: 6
                height: parent.height; spacing: 2
                Botao { anchors.verticalCenter: parent.verticalCenter; implicitWidth: 32; implicitHeight: 32; tipo: "icone"
                        icone: "window-minimize-symbolic"; tamIcone: 16; dica: qsTr("Minimizar"); onClicado: jan.showMinimized() }
                Botao { anchors.verticalCenter: parent.verticalCenter; implicitWidth: 32; implicitHeight: 32; tipo: "icone"
                        icone: jan.cheia ? "window-restore-symbolic" : "window-maximize-symbolic"; tamIcone: 16
                        dica: jan.cheia ? qsTr("Restaurar") : qsTr("Maximizar"); onClicado: jan.alternarMaximizar() }
                Botao { anchors.verticalCenter: parent.verticalCenter; implicitWidth: 32; implicitHeight: 32; tipo: "icone"
                        icone: "window-close-symbolic"; tamIcone: 16; dica: qsTr("Fechar"); onClicado: jan.close()
                        // vermelho ao passar o mouse (escolha do criador, 08/12)
                        HoverHandler { id: sobreFechar }
                        corFundo: sobreFechar.hovered ? "#D93025" : "transparent"
                        corTexto: sobreFechar.hovered ? "white" : Tema.texto }
            }
        }
        Item {
            id: area
            anchors { top: titulo.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
            clip: true
        }
        // o contorno fica numa borda só, a fina igual à do Claude (lá em cima, z 1000): duas bordas com cantos
        // diferentes faziam degrau no canto
        Avisinho { id: avisinho; z: 90; fundoVidro: area }
        // a lista que abre por cima (com sombra suave e borda de contraste consistente)
        Item {
            id: lista
            property var opcoes: []
            property int atual: -1
            property real largura: 180
            property bool aberta: false
            onAbertaChanged: if (!aberta) jan._listaFechouEm = Date.now()
            anchors.fill: parent
            visible: caixa.opacity > 0.01
            z: 110
            MouseArea { anchors.fill: parent; onClicked: lista.aberta = false }
            Rectangle {
                id: caixa
                x: lista.x0; y: lista.y0
                width: lista.largura
                height: Math.min(lista.opcoes.length * 40 + 12, 360)
                // 10/12 (criador): sem a moldura de trás (o retângulo de sombra deslocado aparecia como um quadro cinza);
                // igual aos outros menus do kit: só o cartão arredondado
                radius: Kit.m.menu
                // 11/12 (criador: "falta sombra nessas molduras"): sombra suave e difusa, sem retângulo deslocado
                layer.enabled: visible && opacity > 0.01 && !Ponte.software
                layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 1.0; shadowOpacity: Tema.escuro ? 0.55 : 0.22; shadowVerticalOffset: 6; shadowColor: "#000000"; autoPaddingEnabled: true }
                color: Tema.menu
                border.width: 1
                border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.14 : 0.08)
                opacity: lista.aberta ? 1 : 0
                scale: lista.aberta ? 1 : 0.96
                transformOrigin: Item.Top
                Behavior on opacity { enabled: !jan.isResizing; NumberAnimation { duration: lista.aberta ? Curvas.receitas.menu.op : Curvas.receitas.menu.fecha } }
                Behavior on scale { enabled: !jan.isResizing; NumberAnimation { duration: lista.aberta ? Curvas.receitas.menu.abre : Curvas.receitas.menu.fecha } }
                ListView {
                    anchors.fill: parent; anchors.margins: 6
                    clip: true
                    model: lista.opcoes
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        required property int index
                        required property string modelData
                        width: ListView.view.width; height: 40
                        Rectangle {
                            anchors.fill: parent; radius: 14
                            color: index === lista.atual ? Tema.cont : sobre.containsMouse ? Tema.tonal : "transparent"
                        }
                        Text {
                            x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28
                            text: modelData; elide: Text.ElideRight; font.pixelSize: 13
                            color: index === lista.atual ? Tema.onCont : Tema.texto
                        }
                        MouseArea {
                            id: sobre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { lista.aberta = false; if (jan._escolher) jan._escolher(index) }
                        }
                    }
                }
            }
            property real x0: 0
            property real y0: 0
        }
        // bordas para redimensionar (só fora de tela cheia e no modo CSD; com moldura nativa o KWin cuida na GPU)
        Repeater {
            model: jan.cheia ? [] : [
                { b: Qt.LeftEdge, x: 0, y: 12, w: 6, h: -24, c: Qt.SizeHorCursor },
                { b: Qt.RightEdge, x: -6, y: 12, w: 6, h: -24, c: Qt.SizeHorCursor },
                { b: Qt.BottomEdge, x: 12, y: -6, w: -24, h: 6, c: Qt.SizeVerCursor },
                { b: Qt.TopEdge, x: 12, y: 0, w: -24, h: 5, c: Qt.SizeVerCursor },
                { b: Qt.LeftEdge | Qt.BottomEdge, x: 0, y: -12, w: 12, h: 12, c: Qt.SizeBDiagCursor },
                { b: Qt.RightEdge | Qt.BottomEdge, x: -12, y: -12, w: 12, h: 12, c: Qt.SizeFDiagCursor },
                { b: Qt.LeftEdge | Qt.TopEdge, x: 0, y: 0, w: 10, h: 10, c: Qt.SizeFDiagCursor },
                { b: Qt.RightEdge | Qt.TopEdge, x: -10, y: 0, w: 10, h: 10, c: Qt.SizeBDiagCursor }]
            delegate: MouseArea {
                required property var modelData
                z: 200
                x: modelData.x < 0 ? fundo.width + modelData.x : modelData.x
                y: modelData.y < 0 ? fundo.height + modelData.y : modelData.y
                width: modelData.w < 0 ? fundo.width + modelData.w : modelData.w
                height: modelData.h < 0 ? fundo.height + modelData.h : modelData.h
                cursorShape: modelData.c
                onPressed: {
                    if (jan.startSystemResize(modelData.b))
                        jan.registrarResize()
                }
            }
        }
    }
    function registrarResize() {
        fimDoResize.restart()
        if (Kit.vidro && visible && !_vidroNoResize) {
            // Durante o arraste, passa raio 0 (região vazia): o KWin acompanha o blur na GPU em 0 ms sem atraso de borda.
            _vidroNoResize = true
            Ponte.vidro(jan, true, 0)
        }
    }
    onWidthChanged: { _classe.atualizar(); lista.aberta = false; if (visible) registrarResize(); if (!vidroTarde.running) vidroTarde.start() }
    onHeightChanged: { if (visible) registrarResize(); if (!vidroTarde.running) vidroTarde.start() }
    onVisibleChanged: { { vidroJa.restart(); sombraJa.restart() } }
    onVisibilityChanged: { _vidroNoResize = false; { vidroJa.restart(); sombraJa.restart() } }
    onActiveChanged: sombraJa.restart()
    onScreenChanged: { { vidroJa.restart(); sombraJa.restart() } }
    Component.onCompleted: { if (Kit.sobrioForcado === "") Kit.sobriedade = sobriedade
                             { vidroJa.restart(); sombraJa.restart() } }
    Connections { target: Tema; function onMudou() { jan._vidroNoResize = false; vidroJa.restart() } }
    // o vidro do título refeito um instante depois de a janela mudar de tamanho (o tamanho já chegou ao compositor).
    // 09/12/2026: sem reiniciar a cada mudança: antes, puxando a borda, o vidro só era refeito ao soltar e ficava curto
    // ou passando do título; agora acompanha a cada 60 ms. A sombra (peças que não dependem do tamanho) só no fim.
    Timer { id: vidroTarde; interval: 60; onTriggered: { Ponte.vidro(jan, (Kit.vidro || Kit.vidroTitulo) && jan.visible, jan.cheia ? 0 : jan._raioAlvo, jan.molduraNativa || (Kit.vidroTitulo && !Kit.vidro) ? titulo.height : 0); if (!jan.isResizing) sombraJa.restart() } }
    Timer {
        id: vidroJa
        interval: 0
        onTriggered: {
            if (true)
                Ponte.vidro(jan, (Kit.vidro || Kit.vidroTitulo) && jan.visible, jan.cheia ? 0 : jan._raioAlvo, jan.molduraNativa || (Kit.vidroTitulo && !Kit.vidro) ? titulo.height : 0)
        }
    }
    Timer {
        id: fimDoResize
        interval: 150
        onTriggered: {
            jan._vidroNoResize = false
            {
                Ponte.vidro(jan, (Kit.vidro || Kit.vidroTitulo) && jan.visible, jan.cheia ? 0 : jan._raioAlvo, jan.molduraNativa || (Kit.vidroTitulo && !Kit.vidro) ? titulo.height : 0)
                Ponte.sombra(jan, jan.visible && !jan.cheia && Kit.efeitos, jan.active, jan._raioAlvo)
            }
        }
    }
    // a sombra (pedido do criador, 02/12/2026: "tem que acrescentar um pouquinho pra enxergar as bordas das janelas
    // sobrepondo no branco"): a mesma dos programas GTK, desenhada pelo KWin em volta da janela; mais fraca fora de
    // foco; maximizada, nenhuma
    Timer { id: sombraJa; interval: 0; onTriggered: if (!jan.molduraNativa) Ponte.sombra(jan, jan.visible && !jan.cheia && Kit.efeitos, jan.active, jan._raioAlvo) }

    // ───── ensaio da adaptação (LAVYN_ADAPTACAO=pasta, sem janela): arrasta a largura de 400 a 1400 px e volta,
    // um passo por quadro, e anota o tempo de cada quadro e quantas peças (itens do trilho, cartões) nasceram de novo;
    // depois fotografa 3 larguras e 8 quadros de cada troca de modo (larga → média → estreita) e sai ─────
    property var _contagem: ({})
    function _contar(nome) { if (ensaio.pasta) _contagem[nome] = (_contagem[nome] || 0) + 1 }
    QtObject {
        id: ensaio
        readonly property string pasta: Ponte.ambiente("LAVYN_ADAPTACAO")
        property var larguras: []
        property int i: 0
        property double antes: 0
        property var tempos: []
        property bool medindo: false
        property var roteiro: []
        function comecar() {
            // LAVYN_ADAPTACAO_TAMANHO=800x800: só uma foto nesse tamanho (ex.: conferir se o trilho cabe na altura)
            const tam = Ponte.ambiente("LAVYN_ADAPTACAO_TAMANHO")
            if (tam) {
                const [w, h] = tam.split("x").map(Number)
                jan.showNormal(); jan.width = w; jan.height = h
                roteiro = [[() => {}, 1200], [() => Ponte.foto(jan, pasta + "/tamanho-" + tam + ".png"), 50], [() => Qt.quit(), 0]]
                passo.restart(); return
            }
            const l = []
            for (let w = 400; w <= 1400; w += 8) l.push(w)
            for (let w = 1400; w >= 400; w -= 8) l.push(w)
            larguras = l; i = 0; tempos = []
            jan.showNormal(); jan.height = 760; jan.width = 400
            jan._contagem = {}
            medindo = true; antes = Date.now(); jan.width = larguras[0]
        }
        function quadro() {
            const t = Date.now()
            tempos.push(t - antes); antes = t
            if (++i >= larguras.length) { medindo = false; relatar(); fotos(); return }
            jan.width = larguras[i]
        }
        function relatar() {
            const s = tempos.slice(1).sort((a, b) => a - b), n = s.length
            const media = s.reduce((a, b) => a + b, 0) / n
            console.log("ADAPTACAO quadros=" + n + " media=" + media.toFixed(2) + "ms p95=" + s[Math.floor(n * 0.95)]
                        + "ms max=" + s[n - 1] + "ms criados=" + JSON.stringify(jan._contagem))
        }
        function fotos() {
            const r = []
            for (const w of [480, 760, 1200]) {
                r.push([() => jan.width = w, 900])
                r.push([() => Ponte.foto(jan, pasta + "/largura-" + w + ".png"), 50])
            }
            for (const [nome, de, para] of [["a-larga-media", 1000, 800], ["b-media-estreita", 800, 560], ["c-estreita-larga", 560, 1000]]) {
                r.push([() => jan.width = de, 900])
                r.push([() => jan.width = para, 0])
                for (let k = 0; k < 8; ++k) r.push([() => Ponte.foto(jan, pasta + "/seq-" + nome + "-" + k + ".png"), 50])
            }
            r.push([() => Qt.quit(), 0])
            roteiro = r; passo.restart()
        }
    }
    Timer { running: !!ensaio.pasta; interval: 2500; onTriggered: ensaio.comecar() }
    Timer {
        id: passo; interval: 0
        onTriggered: { const p = ensaio.roteiro.shift(); if (!p) return; p[0](); interval = p[1]; restart() }
    }
    onFrameSwapped: if (ensaio.medindo) ensaio.quadro()
}
