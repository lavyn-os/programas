// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Rolagem {
    id: pag
    coluna.spacing: 24
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Timer"); sub: qsTr("Vários ao mesmo tempo. Avisa com som mesmo com o Relógio fechado.") }
    Flow {
        width: parent.width; spacing: 8
        Repeater {
            model: [["Ovo · 7 min", 420, "Ovo"], ["1 min", 60, ""], ["5 min", 300, ""], ["10 min", 600, ""], ["25 min", 1500, ""], ["1 hora", 3600, ""]]
            Rectangle {
                id: rapidoBtn
                required property var modelData
                required property int index
                // receita 15/12: os timers rápidos (criam algo) são pílulas CHEIAS de cor de apoio, sem contorno
                readonly property var ap: Kit.corApoioNome(["azul", "verde", "laranja", "rosa", "lilas", "ciano"][index % 6])
                width: rapidoRow.implicitWidth + 26; height: Kit.altura + 6; radius: height / 2
                color: areaRap.containsMouse ? Qt.darker(ap.fundo, 1.06) : ap.fundo
                Toque { raio: rapidoBtn.radius; apertado: areaRap.pressed; dentro: areaRap.containsMouse }
                Row {
                    id: rapidoRow
                    x: 9; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24; height: 24; radius: 12
                        color: Kit.alfa(rapidoBtn.ap.tinta, 0.12)
                        Simbolo { anchors.centerIn: parent; nome: "lavyn-ampulheta-symbolic"; tam: 13; cor: rapidoBtn.ap.tinta }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: rapidoBtn.modelData[0]
                           color: rapidoBtn.ap.tinta; font.pixelSize: 14; font.weight: Font.DemiBold }
                }
                MouseArea {
                    id: areaRap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => areaRap.parent.children[0].onde = Qt.point(m.x, m.y)
                    onClicked: Dados.novoTimer(rapidoBtn.modelData[2], rapidoBtn.modelData[1])
                }
            }
        }
    }
    Flow {
        width: parent.width; spacing: 8
        Numero { id: min; valor: 15; maximo: 600; unidade: "minutos" }
        Item { width: 4; height: 1 }
        Botao { texto: qsTr("Começar"); icone: "media-playback-start-symbolic"; tipo: "cheio"; onClicado: Dados.novoTimer("", min.valor * 60) }
    }
    Flow {
        width: parent.width; spacing: 12
        Repeater {
            model: Dados.d.timers
            Cartao {
                id: c
                required property var modelData
                readonly property bool rodando: modelData.estado === "rodando"
                readonly property real resta: { Dados.tique; return rodando ? modelData.fim - Dados.agora() : (modelData.restante || 0) }
                width: 220; folgaH: 16
                espaco: 8
                Anel {
                    width: 170; height: 170; anchors.horizontalCenter: parent.horizontalCenter
                    parte: 1 - Math.max(0, c.resta) / Math.max(1, c.modelData.total)
                    texto: c.modelData.estado === "pronto" ? qsTr("Pronto!") : Dados.fmtDur(c.resta)
                    andando: c.rodando
                }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.NoWrap
                        text: c.modelData.nome || Dados.fmtDur(c.modelData.total) }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
                    Botao { tipo: "icone"; icone: c.rodando ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                            dica: c.rodando ? qsTr("Pausar") : qsTr("Continuar"); onClicado: Dados.pausarTimer(c.modelData.id) }
                    Botao { tipo: "icone"; icone: "list-add-symbolic"; dica: qsTr("+1 min"); onClicado: Dados.maisMinuto(c.modelData.id) }
                    Botao { id: btMaisTimer; tipo: "icone"; icone: "view-more-symbolic"; dica: qsTr("Mais opções")
                            onClicado: pag.Window.window.abrirMenuTimer(btMaisTimer, 0, btMaisTimer.height + 4, c.modelData) }
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: (pt) => pag.Window.window.abrirMenuTimer(c, pt.position.x, pt.position.y, c.modelData)
                }
            }
        }
    }
    // vazio: a tela vazia do molde (C), símbolo com a órbita (animação B: monta por partes e faz a ação)
    Vazio {
        visible: !Dados.d.timers.length
        width: parent.width
        simbolo: "lavyn-ampulheta-symbolic"; cor: "ciano"
        titulo: qsTr("Nenhum timer rodando")
        texto: qsTr("Toque num tempo pronto acima ou escolha os minutos e toque em “Começar”.")
    }
}
