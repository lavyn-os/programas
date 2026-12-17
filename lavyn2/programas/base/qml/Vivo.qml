// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O "herói vivo" dos programas de sistema (reforma 08/12, escolha A do criador no Escudo e no Zelo): um cartão tonal
// grande com o título, a frase, as fichas dos números e o botão principal à esquerda; à direita o objeto realista
// (Blender) sobre a forma M3E que se transforma (biscoito → flor) com as ondas da ação. A ação do estado (o escudo
// varre e ganha o selo, a vassoura balança e a poeira voa) toca uma vez ao entrar e para; "trabalhando" repete até
// terminar. Sem placa ou sem animações: já aparece pronto.
// tipo: escudo, limpar, atualizar, disco, aparelho; estado: ok, atencao, trabalhando
// numeros: [[valor, rótulo, ícone], …]; botao2: um segundo botão plano (ex.: "Como a nota é feita")
Item {
    id: v
    property string tipo: "escudo"          // escudo, limpar, atualizar, disco, aparelho
    property string estado: "ok"            // ok, atencao, trabalhando
    property string titulo
    property string texto
    property string botao
    property string botaoIcone: "go-next-symbolic"
    property string botao2
    property string botao2Icone: "help-about-symbolic"
    property var numeros: []                // [[valor, rótulo, ícone, fração 0..1 (opcional)], …]
    property url folha: ""                  // objeto realista (opção A)
    property int quadros: 1
    property int colunas: 8
    property int quadroL: 320
    property int quadroA: 240
    property bool cabeca: false             // só a ilustração, para cartões estreitos (atualizado, aparelhos)
    signal acao()
    signal acao2()
    signal replay()

    readonly property bool atencao: estado === "atencao"
    readonly property color corPrincipal: Tema.escuro
        ? (atencao ? Kit.misturar("#1E1818", Kit.avisoFundo, 0.22) : Kit.misturar("#171A21", Tema.pri, 0.10))
        : (atencao ? Kit.misturar("#FFFFFF", Kit.avisoFundo, 0.10) : Kit.misturar("#FFFFFF", Tema.pri, 0.05))
    readonly property color corFrente: Tema.texto
    readonly property var simbolos: ({ escudo: "security-high-symbolic", limpar: "edit-clear-all-symbolic",
        atualizar: "view-refresh-symbolic", disco: "drive-harddisk-symbolic", aparelho: "phone-symbolic" })
    readonly property string simbolo: atencao ? "dialog-warning-symbolic" : (simbolos[tipo] || "starred-symbolic")

    width: parent ? parent.width : 600
    implicitHeight: cabeca ? 196 : Math.max(236, colA.implicitHeight + 56)

    // ───────── a ilustração viva (formas M3E + ação) ─────────
    component ArteViva: Item {
        id: a
        property real lado: 180
        property bool branca: false
        property bool comObjeto: false       // objeto realista no centro
        width: lado; height: lado
        readonly property color cFundo: branca ? Qt.rgba(1, 1, 1, 0.16) : v.atencao ? Kit.avisoFundo : Tema.secCont
        readonly property color cCentro: branca ? "white" : v.atencao ? Kit.avisoTexto : Tema.pri
        readonly property color cSimbolo: branca ? Tema.pri : Tema.onPri
        property real t: 0                   // 0 → 1: a ação
        property real anel: 0                // ondas que saem
        property real giro: 0
        SequentialAnimation {
            id: acaoAnim
            running: false
            loops: v.estado === "trabalhando" ? Animation.Infinite : 1
            ParallelAnimation {
                NumberAnimation { target: a; property: "t"; from: 0; to: 1; duration: 1800; easing.type: Easing.OutCubic }
                NumberAnimation { target: a; property: "anel"; from: 0; to: 2; duration: 1800 }
                NumberAnimation { target: a; property: "giro"; from: -40; to: 0; duration: 1800; easing.type: Easing.OutCubic }
            }
        }
        Component.onCompleted: if (Tema.animar) acaoAnim.start(); else { t = 1; anel = 2; giro = 0 }
        function tocar() { acaoAnim.restart() }
        Connections { target: v; function onReplay() { a.tocar(); if (obj.visible) obj.tocar() } }

        // fundo limpo e elegante (círculo suave de estúdio, sem moldura recortada/biscoito)
        Rectangle {
            anchors.centerIn: parent
            width: a.lado * 0.94; height: width; radius: width / 2
            color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.65)
            border.width: 1; border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.08) : Kit.alfa(Tema.texto, 0.05)
        }
        // ondas da ação (saem do centro e somem)
        Repeater {
            model: 3
            Rectangle {
                required property int index
                readonly property real f: ((a.anel + index / 3) % 1)
                anchors.centerIn: parent
                width: a.lado * (0.42 + 0.55 * f); height: width; radius: width / 2
                color: "transparent"; border.width: 2; border.color: a.cCentro
                opacity: a.anel >= 2 && v.estado !== "trabalhando" ? 0 : (1 - f) * 0.45
            }
        }
        // centro: objeto realista ou forma + símbolo
        ObjetoReal {
            id: obj
            visible: a.comObjeto && v.folha != ""
            anchors.centerIn: parent
            width: a.lado * 0.92; height: width * 0.75
            folha: v.folha; quadros: v.quadros; colunas: v.colunas; quadroL: v.quadroL; quadroA: v.quadroA; fps: 15
            Component.onCompleted: Qt.callLater(tocar)
        }
        Rectangle {
            id: centro
            visible: !obj.visible
            anchors.centerIn: parent
            width: a.lado * 0.48; height: width; radius: width / 2
            color: a.cCentro
            scale: 0.6 + 0.4 * Math.min(1, a.t * 1.6)
            Simbolo {
                anchors.centerIn: parent
                nome: v.simbolo; cor: a.cSimbolo; tam: Math.round(a.lado * 0.22)
                rotation: v.tipo === "atualizar" ? a.t * 720 : v.tipo === "limpar" ? Math.sin(a.t * Math.PI * 4) * 18 * (1 - a.t) : 0
            }
            // escudo: a linha que varre de cima a baixo
            Rectangle {
                visible: v.tipo === "escudo" && a.t < 0.98
                width: parent.width * 0.9; height: 3; radius: 2
                x: parent.width * 0.05
                y: parent.height * (0.1 + 0.8 * ((a.t * 2) % 1))
                color: a.cSimbolo; opacity: 0.8
            }
        }
        // disco: o arco do espaço usado enchendo
        Anel {
            visible: v.tipo === "disco"
            anchors.centerIn: parent
            width: a.lado * 0.72; height: width
            espessura: 6; parte: (v.numeros.length && v.numeros[0][3] !== undefined ? v.numeros[0][3] : 0.6) * Math.min(1, a.t * 1.3)
        }
        // limpar: poeira que sai voando e brilhos que acendem
        Repeater {
            model: v.tipo === "limpar" || v.tipo === "aparelho" ? 7 : 0
            Forma {
                required property int index
                readonly property real ang: index / 7 * Math.PI * 2 + 0.4
                readonly property real dist: a.lado * (0.22 + 0.30 * a.t)
                x: a.lado / 2 + Math.cos(ang) * dist - width / 2
                y: a.lado / 2 + Math.sin(ang) * dist - height / 2
                width: a.lado * (index % 2 ? 0.07 : 0.1); height: width
                tipo: "circulo"
                cor: a.cCentro
                opacity: v.tipo === "limpar" ? (index % 2 ? 1 - a.t : a.t) : 0.35 + 0.65 * Math.abs(Math.sin(a.t * Math.PI * 2 + index))
                giro: a.t * 180
            }
        }
        // o selo de pronto (aparece no fim)
        Rectangle {
            visible: v.estado !== "trabalhando"
            width: a.lado * 0.2; height: width; radius: width / 2
            x: a.lado * 0.68; y: a.lado * 0.66
            color: v.atencao ? Kit.avisoFundo : Kit.sucessoFundo
            border.width: 3; border.color: a.branca ? Tema.pri : Tema.cartao
            scale: a.t > 0.75 ? Math.min(1, (a.t - 0.75) * 5) : 0
            Simbolo { anchors.centerIn: parent; tam: Math.round(parent.width * 0.55)
                      nome: v.atencao ? "dialog-warning-symbolic" : "object-select-symbolic"
                      cor: v.atencao ? "white" : Kit.sucessoTexto }
        }
    }

    // ───────── A: herói tonal ─────────
    Item {
        visible: !v.cabeca
        anchors.fill: parent
        clip: true
        // irmão anterior de colA para VidroLocal desfocar sem recursão
        Item {
            id: cenaHeroi
            anchors.fill: parent
            Rectangle {
                anchors.fill: parent; radius: Kit.raioCartao; color: v.corPrincipal
                border.width: 1; border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.09) : Kit.alfa(Tema.texto, 0.08)
            }
            Rectangle {
                readonly property real lado: Math.min(parent.height + 40, 300)
                x: parent.width - 126 - lado / 2; y: (parent.height - lado) / 2; width: lado; height: lado; radius: lado / 2
                color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.03) : Qt.rgba(1, 1, 1, 0.50)
            }
            ArteViva { id: arteA; lado: 196; comObjeto: true; anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter }
                   visible: parent.width > 560 }
        }
        Column {
            id: colA
            x: 28; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 56 - (arteA.visible ? arteA.width + 20 : 0)
            spacing: 8
            Text { width: parent.width; text: v.titulo; color: v.corFrente; font.pixelSize: 28; font.weight: Font.DemiBold; wrapMode: Text.Wrap }
            Text { width: parent.width; text: v.texto; color: v.corFrente; opacity: 0.85; font.pixelSize: 14; wrapMode: Text.Wrap }
            Flow {
                width: parent.width; spacing: 8; topPadding: 4
                Repeater {
                    model: v.numeros
                    Item {
                        required property var modelData
                        height: 32; width: lin.implicitWidth + 24
                        VidroLocal { anchors.fill: parent; radius: 16; fonte: cenaHeroi; estatico: true; cor: Qt.rgba(1, 1, 1, Tema.escuro ? 0.10 : 0.45); veu: 0.45 }
                        Row { id: lin; anchors.centerIn: parent; spacing: 6
                              Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: modelData[2] || "starred-symbolic"; tam: 16; cor: v.corFrente }
                              Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[0] + " " + modelData[1]; color: v.corFrente; font.pixelSize: 13 } }
                    }
                }
            }
            Flow {
                width: parent.width; spacing: 8; topPadding: 4
                Botao { visible: !!v.botao; principal: true; tipo: "cheio"; texto: v.botao; icone: v.botaoIcone; onClicado: v.acao() }
                Botao { visible: !!v.botao2; tipo: "plano"; texto: v.botao2; icone: v.botao2Icone; corTexto: v.corFrente; onClicado: v.acao2() }
            }
        }
    }

    // ───────── cabeça dos cartões estreitos ─────────
    Rectangle {
        visible: v.cabeca
        anchors.fill: parent
        radius: Kit.raioCartao - 8
        color: "transparent"
        ArteViva { anchors.centerIn: parent; lado: 188; comObjeto: true }
    }

}
