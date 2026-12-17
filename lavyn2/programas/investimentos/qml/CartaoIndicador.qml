// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Um indicador do painel do mercado (escolha A do criador em 08/12): o nome, o número de hoje, a unidade e a data,
// a seta de subiu/caiu (a cor só informa) e a linha dos últimos meses, que se desenha ao aparecer. Tocar escolhe o
// indicador do gráfico grande; o escolhido ganha o contorno da cor principal.
Rectangle {
    id: c
    property string nome
    property string valor
    property string detalhe
    property string dataNumero            // o dia do número (dd/mm/aaaa)
    property real dif: 0
    property var pontos: []                 // [{ d, v }] do histórico (vazio: sem a linha)
    property bool escolhido: false
    property int ordem: 0
    signal clicado()
    height: 156
    radius: Kit.raioCartao + 4
    color: area.containsMouse ? Kit.misturar(Kit.cartao, Tema.pri, 0.05) : Kit.cartao
    Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
    border.width: escolhido ? 2 : 1; border.color: escolhido ? Tema.pri : Kit.alfa(Tema.texto, Tema.escuro ? 0.10 : 0.06)
    Accessible.role: Accessible.Button
    Accessible.name: nome + ": " + valor
    // entra em cascata
    property real e: 0
    opacity: e; scale: 0.94 + 0.06 * e
    Behavior on e { SequentialAnimation { PauseAnimation { duration: 70 * c.ordem }
                    NumberAnimation { duration: Curvas.tMedio; easing.type: Easing.OutCubic } } }
    Component.onCompleted: e = 1
    Toque { id: toque; raio: c.radius; apertado: area.pressed; dentro: area.containsMouse }
    Text { x: 16; y: 14; width: parent.width - 32 - (seta.visible ? seta.width + 6 : 0); text: c.nome; color: Tema.sub
           font.pixelSize: 13; font.weight: Font.Medium; elide: Text.ElideRight }
    Row {
        id: seta
        visible: Math.abs(c.dif) > 1e-9
        anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 13 }
        spacing: 2
        readonly property bool subiu: c.dif > 0
        readonly property color cor: Kit.corAssunto(subiu ? "verde" : "vermelho").tinta
        Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: seta.subiu ? "pan-up-symbolic" : "pan-down-symbolic"; tam: 16; cor: seta.cor }
        Text { anchors.verticalCenter: parent.verticalCenter; color: seta.cor; font.pixelSize: 12
               text: seta.subiu ? qsTr("subiu") : qsTr("caiu") }
    }
    Text { x: 16; y: 34; width: parent.width - 32; text: c.valor; color: Tema.texto; font.pixelSize: 24; elide: Text.ElideRight
           font.features: { "tnum": 1 } }
    Text { x: 16; y: 66; width: parent.width - 32; text: c.detalhe; color: Tema.sub; font.pixelSize: 11; elide: Text.ElideRight }
    Text { x: 16; y: 81; width: parent.width - 32; visible: !!c.dataNumero; text: qsTr("em %1").arg(c.dataNumero); color: Tema.sub; font.pixelSize: 11
           elide: Text.ElideRight }
    // a linha dos últimos meses, que se desenha da esquerda para a direita
    property real traco: 0
    NumberAnimation { id: desenhar; target: c; property: "traco"; from: 0; to: 1; duration: Tema.animar && !Ponte.software ? 900 : 1
                      easing.type: Easing.OutCubic }
    onPontosChanged: if (pontos.length > 1) desenhar.restart()
    onTracoChanged: linha.requestPaint()
    Canvas {
        id: linha
        x: 14; y: 104; width: parent.width - 28; height: 40
        visible: c.pontos.length > 1
        readonly property color tinta: Tema.pri
        onTintaChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d"); g.reset()
            const n = c.pontos.length
            if (n < 2) return
            let maior = -Infinity, menor = Infinity
            for (const p of c.pontos) { maior = Math.max(maior, p.v); menor = Math.min(menor, p.v) }
            const faixa = (maior - menor) || 1
            const xp = (i) => 2 + (width - 4) * i / (n - 1)
            const yp = (v) => height - 4 - (v - menor) / faixa * (height - 8)
            const ate = Math.max(1, Math.round((n - 1) * c.traco))
            g.beginPath(); g.moveTo(xp(0), yp(c.pontos[0].v))
            for (let i = 1; i <= ate; ++i) g.lineTo(xp(i), yp(c.pontos[i].v))
            g.strokeStyle = tinta; g.lineWidth = 2; g.lineJoin = "round"; g.lineCap = "round"; g.stroke()
            g.lineTo(xp(ate), height); g.lineTo(xp(0), height); g.closePath()
            g.fillStyle = Kit.alfa(tinta, 0.10); g.fill()
            g.beginPath(); g.arc(xp(ate), yp(c.pontos[ate].v), 3, 0, Math.PI * 2); g.fillStyle = tinta; g.fill()
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onPressed: (m) => toque.onde = Qt.point(m.x, m.y)
        onClicked: c.clicado()
    }
    // M3 Expressivo (16/12): numa grade ou coluna fixa, os cartões entram em cascata quando a página aparece (em
    // listas que rolam, não: lá cada cartão nasce ao rolar)
    Cascata { alvo: c; aoAparecer: true; ligado: Kit.molas && !!c.parent && c.parent.spacing !== undefined
              indice: c.parent ? Math.max(0, Array.from(c.parent.children).filter(x => x.visible && x.height > 0).indexOf(c)) : 0 }
}
