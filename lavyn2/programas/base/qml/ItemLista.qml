// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Um item de lista agrupada do Material 3 Expressive (contêineres agrupados, como nas Configurações do Googlebook):
// dentro de uma ListaGrupo, o primeiro e o último têm cantos grandes e os do meio cantos pequenos, com 2 px entre
// eles e SEM linhas divisórias. Ícone num círculo colorido (cor de assunto), título, detalhe e o fim (interruptor,
// botão, seta). Com o mouse em cima a camada de 8 %; ao apertar os cantos crescem (mola).
// Uso: ListaGrupo { ItemLista { icone: "network-wireless-symbolic"; assunto: "azul"; titulo: qsTr("Wi-Fi"); detalhe: qsTr("Casa") } }
Item {
    id: it
    property string icone
    property string assunto: ""                 // azul, verde, rosa, laranja, amarelo, lilas, ciano, vermelho, cinza
    property string titulo
    property string detalhe
    property bool erro: false
    property bool tituloGrande: false          // números grandes (a hora de um alarme, um valor)
    property bool clicavel: true
    property bool escolhido: false
    property alias noHover: lugarHover.data
    default property alias fim: lugarFim.data
    signal clicado()
    signal contexto(real px, real py)
    width: parent ? parent.width : 400
    implicitHeight: Math.max(icone ? Kit.m.linhaIcone : Kit.m.linha, textos.implicitHeight + (tituloGrande ? 20 : 16))
    // posição no grupo (o pai é a coluna da ListaGrupo)
    // dentro da ListaGrupo: só uma comparação com as pontas que ela já contou; fora dela, o jeito antigo (percorre)
    readonly property var _pontas: parent && parent._pontas !== undefined ? parent._pontas : _contar()
    function _contar() { if (!parent) return [null, null]; const v = parent.children; let a = null, b = null
        for (let i = 0; i < v.length; ++i) if (v[i].visible && v[i].height > 0) { if (!a) a = v[i]; b = v[i] }
        return [a, b] }
    readonly property bool primeiro: _pontas[0] === it
    readonly property bool ultimo: _pontas[1] === it
    // cantos grandes nas pontas do grupo e pequenos no meio; ao apertar o item arredonda (mola)
    readonly property real _pequeno: area.pressed ? Kit.raioGrande * 0.75 : Kit.raioPequeno
    property real rCima: primeiro ? Kit.raioGrande : _pequeno
    property real rBaixo: ultimo ? Kit.raioGrande : _pequeno
    Behavior on rCima { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
    Behavior on rBaixo { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
    property bool _camada: false               // vira true no 1º toque do mouse e fica (sem criar/destruir a cada passada)
    property color tinta: escolhido ? Tema.secCont : Kit.cartao
    Behavior on tinta { ColorAnimation { duration: Curvas.tRapido } }
    Canto { anchors.fill: parent; cor: it.tinta; raioSE: it.rCima; raioSD: it.rCima; raioIE: it.rBaixo; raioID: it.rBaixo
            larguraBorda: 1; corBorda: it.escolhido ? Kit.alfa(Tema.pri, 0.25) : Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06) }
    // camada de mouse/aperto: criada só quando aparece (antes um Canto transparente em todo item, F7 08/12)
    Loader { anchors.fill: parent; active: it._camada; visible: it.clicavel
             sourceComponent: Canto { raioSE: it.rCima; raioSD: it.rCima; raioIE: it.rBaixo; raioID: it.rBaixo
            cor: Kit.alfa(Tema.texto, it.clicavel && area.pressed ? 0.10 : it.clicavel && area.containsMouse ? 0.06 : 0) } }
    Rectangle {
        id: bola
        visible: !!it.icone
        x: 16; anchors.verticalCenter: parent.verticalCenter
        width: Kit.m.circuloIcone; height: width
        radius: it.clicavel && area.pressed && Kit.molas ? Math.round(width * 0.34) : width / 2
        Behavior on radius { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        scale: it.clicavel && Kit.molas ? (area.pressed ? 0.92 : area.containsMouse ? 1.06 : 1.0) : 1.0
        Behavior on scale { enabled: Kit.molas; ScaleAnimator { duration: Kit.tEspRapida; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspRapida) } }
        readonly property var c: Kit.corAssunto(it.assunto || "cinza")
        color: it.assunto ? c.fundo : Tema.secCont
        Simbolo { anchors.centerIn: parent; nome: it.icone; tam: 20; cor: it.assunto ? bola.c.tinta : Tema.onSecCont }
    }
    Column {
        id: textos
        anchors { left: it.icone ? bola.right : parent.left; leftMargin: it.icone ? 16 : 20
                  right: lugarHover.visible ? lugarHover.left : lugarFim.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 2
        Text { width: parent.width; text: it.titulo; color: it.escolhido ? Tema.onSecCont : Tema.texto
               font.pixelSize: it.tituloGrande ? 34 : 15; font.weight: it.tituloGrande ? Font.Normal : Font.Medium
               wrapMode: Text.Wrap; font.features: it.tituloGrande ? { "tnum": 1 } : {} }
        Text { width: parent.width; visible: !!it.detalhe; text: it.detalhe; wrapMode: Text.Wrap
               color: it.erro ? Kit.erro : (it.escolhido ? Tema.onSecCont : Tema.sub); font.pixelSize: 13 }
    }
    Row {
        id: lugarHover
        visible: children.length > 0 && (area.containsMouse || it.activeFocus)
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        anchors { right: lugarFim.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
    }
    Item { id: lugarFim; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
           width: childrenRect.width; height: childrenRect.height }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: (pt) => it.contexto(pt.position.x, pt.position.y) }
    MouseArea { id: area; anchors.fill: parent; z: -1; enabled: it.clicavel; hoverEnabled: true; onContainsMouseChanged: if (containsMouse) it._camada = true; onPressed: it._camada = true
                cursorShape: it.clicavel ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: it.clicado() }
    // M3 Expressivo (15/12): dentro de uma ListaGrupo, os itens entram em cascata (sobem 16 px e clareiam, um depois
    // do outro) cada vez que a página aparece; fora dela (listas longas que rolam) não
    property bool cascata: true
    readonly property bool _noGrupo: parent ? parent._pontas !== undefined : false
    function _ordem() { if (!parent) return 0; const v = parent.children; let n = 0
        for (let i = 0; i < v.length; ++i) { if (v[i] === it) return n; if (v[i].visible && v[i].height > 0) ++n }
        return n }
    Cascata { alvo: it; aoAparecer: true; ligado: Kit.molas && it.cascata && it._noGrupo; indice: it._noGrupo ? it._ordem() : 0 }
    Accessible.role: it.clicavel ? Accessible.Button : Accessible.ListItem
    Accessible.name: titulo; Accessible.description: detalhe
}
