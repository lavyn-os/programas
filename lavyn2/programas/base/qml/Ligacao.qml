// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLDE 08/12 ("Cena da conexão", a opção C que o criador escolheu para o Acesso; serve aos programas que ligam o
// computador a alguma coisa: Acesso, Reflex): o topo da página inicial no desenho da Central/Faixa (degradê da cor do
// assunto), com o computador de um lado, o objeto realista do outro (com a Orbita) e os pontinhos que correm de um
// para o outro enquanto "ligado". Embaixo: o título, a frase, os botões (o que vier dentro) e os números vivos em pílulas.
// destaques: [[ícone, valor, rótulo], …]. Animação B: monta por partes (o computador, os pontos, o objeto, os textos)
// e o objeto faz a ação dele uma vez; os pontos correm algumas voltas e param.
// Uso: Ligacao { cor: "azul"; titulo: "Celular conectado"; texto: "…"; objeto: "arte/celular-folha.png"; quadros: 38
//               ligado: true; destaques: [["battery-symbolic", "82%", "bateria"]]; Botao { texto: "Espelhar" } }
Rectangle {
    id: a
    property string titulo
    property string texto
    property string cor: "azul"
    property string ladoA: "computer-symbolic"       // a ponta de cá (o computador)
    property string simbolo: "phone-symbolic"        // a ponta de lá, quando não há objeto realista
    property url objeto
    property int quadros: 1
    property int quadroL: 320
    property int quadroA: 240
    property bool ligado: true
    property var destaques: []
    property int tamTitulo: 30
    property int tamTexto: 14
    default property alias botoes: lugar.data
    readonly property bool largo: width >= 520
    readonly property bool temObjeto: !!objeto.toString()
    readonly property real objL: largo ? 200 : 152
    readonly property real objA: objL * 0.75
    readonly property real ponta: largo ? 104 : 76
    width: parent ? parent.width : 600
    implicitHeight: cena.height + col.implicitHeight + 28
    radius: Math.max(20, Kit.raioCartao)
    border.width: 1; border.color: Tema.escuro ? Qt.rgba(1, 1, 1, 0.09) : Kit.alfa(Tema.texto, 0.08)
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Tema.escuro ? "#171A21" : "#FFFFFF" }
        GradientStop { position: 1.0; color: Tema.escuro ? Kit.misturar("#1D212B", Kit.corForte(a.cor), 0.14) : Kit.misturar("#F3F5F9", Kit.corForte(a.cor), 0.08) } }

    // a montagem por partes: 0 → 1 (p1 o computador, p2 os pontos e o objeto, p3 os textos)
    property real entrada: 1
    readonly property real p1: Math.min(1, entrada * 3)
    readonly property real p2: Math.max(0, Math.min(1, entrada * 3 - 1))
    readonly property real p3: Math.max(0, Math.min(1, entrada * 3 - 2))
    NumberAnimation { id: montar; target: a; property: "entrada"; from: 0; to: 1; duration: 1100; easing.type: Easing.OutCubic }
    function tocar() {
        if (Tema.animar && !Ponte.software) { montar.restart(); corre.restart() }
        if (temObjeto) obj.tocar()
        orb.tocar()
    }
    Component.onCompleted: if (visible) Qt.callLater(tocar)
    onVisibleChanged: if (visible) Qt.callLater(tocar)
    onLigadoChanged: if (ligado && visible && Tema.animar && !Ponte.software) corre.restart()
    Timer { running: false; interval: 8000; onTriggered: obj.tocar() }   // M3E 10/12: anima uma vez ao entrar e para

    Item {
        id: cena
        width: a.width; height: a.objA + 44
        readonly property real meio: height / 2
        Forma { id: pontaA; tipo: "quadrado"; cor: Kit.corAssunto(a.cor).fundo; width: a.ponta; height: a.ponta
                x: Math.max(24, a.width / 2 - 230); y: cena.meio - height / 2; scale: 0.4 + 0.6 * a.p1; opacity: a.p1 }   // 15/12: sem o anel em volta (criador: "não gosto desse círculo")
        Simbolo { anchors.centerIn: pontaA; nome: a.ladoA; tam: Math.round(a.ponta * 0.42); cor: Kit.corAssunto(a.cor).tinta; scale: a.p1 }
        property real fase: 0
        NumberAnimation { id: corre; target: cena; property: "fase"; from: 0; to: 1; duration: 1600; loops: 6
                          onFinished: cena.fase = 0 }
        Repeater {
            model: 6
            Rectangle {
                required property int index
                readonly property real ini: pontaA.x + pontaA.width + 12
                readonly property real fim: lugarObj.x + (a.temObjeto ? 10 : -6)
                // parado: os seis pontos num arco; correndo: andam do computador para o objeto
                readonly property real t: a.ligado ? (((index + 0.5) / 6) + cena.fase) % 1 : (index + 0.5) / 6
                width: 10; height: 10; radius: 5
                color: a.ligado ? Kit.corForte(a.cor) : Tema.contorno
                x: ini + (fim - ini - 10) * t; y: cena.meio - 5 - Math.sin(t * Math.PI) * 18
                opacity: (a.ligado ? 0.25 + 0.75 * Math.sin(t * Math.PI) : 0.5) * a.p2
            }
        }
        Item {
            id: lugarObj
            width: a.objL; height: a.objA
            x: Math.min(a.width - width - 24, a.width / 2 + 230 - width); y: 22
            opacity: a.p2; scale: 0.8 + 0.2 * a.p2
            Orbita { id: orb; anchors.centerIn: parent; tam: Math.round(a.objA * 1.12); cor: a.cor }
            ObjetoReal { id: obj; visible: a.temObjeto; anchors.fill: parent
                         folha: a.objeto; quadros: a.quadros; colunas: Math.min(8, a.quadros); quadroL: a.quadroL; quadroA: a.quadroA; fps: 15 }
            Circulo { visible: !a.temObjeto; anchors.centerIn: parent; tam: a.ponta; simbolo: a.simbolo; cor: a.cor; aceso: a.ligado }
        }
    }
    Column {
        id: col
        x: 28; y: cena.height + 2; width: a.width - 56
        spacing: 8
        opacity: a.p3
        transform: Translate { y: (1 - a.p3) * 14 }
        Text { width: parent.width; text: a.titulo; visible: !!a.titulo; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter
               color: Tema.texto; font.pixelSize: a.tamTitulo; font.weight: Font.Bold; font.letterSpacing: -0.5; Accessible.role: Accessible.Heading }
        Text { width: parent.width; text: a.texto; visible: !!a.texto; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter
               color: Tema.sub; font.pixelSize: a.tamTexto }
        Item { width: 1; height: 4; visible: lugar.height > 0 }
        Flow {
            id: lugar
            readonly property real soma: { let s = 0; for (let i = 0; i < children.length; i++) if (children[i].visible) s += children[i].width + spacing; return Math.max(0, s - spacing) }
            // (sempre visível: um filho de pai escondido conta como escondido, e a soma nunca sairia do zero)
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, soma + 1); spacing: 8
        }
        Item { width: 1; height: 4; visible: chips.visible }
        Flow {
            id: chips
            readonly property real soma: { let s = 0; for (let i = 0; i < children.length; i++) if (children[i].visible && children[i].height > 0) s += children[i].width + spacing; return Math.max(0, s - spacing) }
            visible: a.destaques.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, soma + 1); spacing: 8
            Repeater {
                model: a.destaques
                Rectangle {
                    required property var modelData
                    required property int index
                    readonly property var ap: Kit.coresVariadas ? Kit.apoio(index, null) : null
                    width: linhaChip.implicitWidth + 28; height: 40; radius: 20
                    color: ap ? ap.fundo : Tema.secCont
                    Row { id: linhaChip; anchors.centerIn: parent; spacing: 8
                        Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: modelData[0]; tam: 18; cor: ap ? ap.letra : Tema.onSecCont }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: ap ? ap.letra : Tema.onSecCont; font.pixelSize: 14; font.weight: Font.Medium }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[2]; color: ap ? ap.letra : Tema.onSecCont; opacity: 0.78; font.pixelSize: 13 } }
                }
            }
        }
    }
}
