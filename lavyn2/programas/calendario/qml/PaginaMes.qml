// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A página do mês: o banner do Calendário, o título, o estado dos feriados, ‹ Hoje › num grupo só, a grade de 6 semanas
// (feriados, tempo e compromissos em cada dia) e o painel do dia ao lado. Na janela estreita o painel desce para baixo
// da grade. A página rola para baixo quando o banner e a grade não cabem juntos (a grade nunca fica espremida).
Item {
    id: pg
    property var cal
    readonly property bool comLado: width >= 860
    readonly property int larguraLado: 360
    // maximizada: a grade e o painel do dia juntos no meio, com no máximo Kit.larguraMaxima de grade (nada esticado)
    readonly property real folga: comLado ? Math.max(0, Math.round((width - Kit.larguraMaxima - larguraLado - 20) / 2)) : 0
    // a grade não fica menor que isto (dias de 60 px): o que passar disso a página rola (com o banner baixo, a janela
    // normal de 1240×800 mostra a grade inteira, mesmo com a faixa de alerta)
    readonly property real alturaMinMes: cab.height + 34 + 6 * 60 + 5 * 4

    // ───────── o banner do Calendário (BannerPrograma da base, no molde do da Vitryn) ─────────
    // Sem botão: o principal ("Novo compromisso") já está no destaque da navegação.
    // O objeto realista do Calendário: o calendário de mesa (padrão Blender), que entra e vira a folha uma vez.
    BannerPrograma {
        id: banner
        parent: pg.comLado ? colLargo : colEstreita
        x: pg.comLado ? pg.folga : 0; y: pg.comLado ? 8 : 0
        width: pg.comLado ? pg.width - 2 * pg.folga - 8 : colEstreita.width
        baixo: true
        objeto: "arte/calendario-folha.png"; quadros: 31
        titulo: qsTr("Calendário")
        texto: qsTr("Seus compromissos, os feriados de %1 e o tempo de cada dia, num lugar só.").arg(Dados.nomeDoEstado(Dados.uf))
    }

    // ───────── o mês ─────────
    Item {
        id: meio
        parent: pg.comLado ? colLargo : colEstreita
        x: pg.comLado ? pg.folga : 0; y: banner.y + banner.height + 16
        width: pg.comLado ? pg.width - 2 * pg.folga - pg.larguraLado - 20 : colEstreita.width
        height: pg.comLado ? Math.max(pg.alturaMinMes, pg.height - y - 14) : cab.height + 34 + 6 * 72
        // o título, o estado e o ‹ Hoje ›: numa linha quando cabe; senão descem, sempre alinhados (nada passa dos lados)
        Item {
            id: cab
            width: parent.width
            readonly property real wT: tituloMes.implicitWidth
            readonly property real wC: chipUf.implicitWidth
            readonly property int linhaChip: wT + 10 + wC <= width ? 0 : 1
            readonly property int linhaNav: linhaChip === 0 ? (wT + wC + nav.width + 20 <= width ? 0 : 1)
                                                            : (wC + 10 + nav.width <= width ? 1 : 2)
            height: (Math.max(linhaChip, linhaNav) + 1) * 52 - 8
            Text {
                id: tituloMes
                height: Kit.altura + 4
                verticalAlignment: Text.AlignVCenter
                text: pg.cal.meses[pg.cal.mes - 1].charAt(0).toUpperCase() + pg.cal.meses[pg.cal.mes - 1].slice(1) + " de " + pg.cal.ano
                color: Tema.texto; font.pixelSize: 30
            }
            Botao {
                id: chipUf
                x: cab.linhaChip === 0 ? cab.wT + 10 : 0
                y: 2 + cab.linhaChip * 52
                texto: qsTr("Feriados: %1").arg(Dados.nomeDoEstado(Dados.uf))
                icone: "pan-down-symbolic"; tamIcone: 14; iconeDepois: true
                tipo: "suave"
                dica: qsTr("Trocar o estado dos feriados")
                onClicado: pg.cal.ir("ajustes")
            }
            // revisão 26/11: ‹ Hoje › num grupo só
            Rectangle {
                id: nav
                x: cab.width - width
                y: 2 + cab.linhaNav * 52
                width: navLinha.width + 8; height: Kit.altura
                radius: height / 2
                color: Tema.secCont
                Row {
                    id: navLinha
                    x: 4; anchors.verticalCenter: parent.verticalCenter
                    Botao { implicitHeight: 32; implicitWidth: 32; tipo: "icone"; icone: "go-previous-symbolic"; tamIcone: 16
                            dica: qsTr("Mês anterior"); onClicado: pg.cal.mudarMes(-1) }
                    Botao { implicitHeight: 32; tipo: "plano"; texto: qsTr("Hoje"); onClicado: pg.cal.irPara(pg.cal.hoje) }
                    Botao { implicitHeight: 32; implicitWidth: 32; tipo: "icone"; icone: "go-next-symbolic"; tamIcone: 16
                            dica: qsTr("Próximo mês"); onClicado: pg.cal.mudarMes(1) }
                }
            }
        }
        Row {
            id: siglas
            y: cab.height + 10
            width: parent.width
            Repeater {
                model: pg.cal.siglas
                Text {
                    required property string modelData
                    width: siglas.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData; color: Tema.sub; font.pixelSize: 12; font.letterSpacing: 1
                }
            }
        }
        Grid {
            id: grade
            y: siglas.y + 24
            width: parent.width
            height: parent.height - y
            columns: 7
            spacing: 4
            // M3E eixo lateral compartilhado (10/12/2026): trocar de mês = a grade desliza 40 px do lado do passo e clareia
            transform: Translate { id: eixo }
            Connections { target: pg.cal; function onMesChanged() { if (Kit.molas) { eixo.x = 40 * pg.cal.passoMes; grade.opacity = 0; trocaMes.restart() } } }
            ParallelAnimation {
                id: trocaMes
                NumberAnimation { target: eixo; property: "x"; to: 0; duration: Kit.tEspPadrao; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEsp(Kit.curvaEspPadrao) }
                NumberAnimation { target: grade; property: "opacity"; to: 1; duration: Kit.tEfeitoLento; easing.type: Easing.BezierSpline; easing.bezierCurve: Kit.curvaEfeito }
            }
            readonly property real cw: (width - 6 * spacing) / 7
            readonly property real ch: (height - 5 * spacing) / 6
            Repeater {
                model: 42
                Rectangle {
                    id: cel
                    required property int index
                    readonly property string d: pg.cal.somar(pg.cal.iniGrade, index)
                    readonly property bool fora: +d.substr(5, 2) !== pg.cal.mes
                    readonly property bool ehHoje: d === pg.cal.hoje
                    readonly property bool ehSel: d === pg.cal.sel
                    readonly property var tdia: fora ? null : pg.cal.tempoDoDia(d)
                    readonly property var chips: {
                        const c = (pg.cal.feriadosGrade[d] || []).map(f => ({ t: f.nome, tipo: f.tipo }))
                        for (const e of (pg.cal.eventos[d] || []))
                            c.push({ t: (e.dia_todo ? "" : pg.cal.hora(e.inicio) + " ") + e.titulo, tipo: "" })
                        return c
                    }
                    readonly property bool largo: width >= 80     // estreito: bolinhas no lugar das etiquetas
                    readonly property int cabem: Math.max(0, Math.floor((height - 12 - 30) / 21))
                    readonly property int mostra: chips.length <= Math.min(3, cabem) ? chips.length : Math.max(0, Math.min(3, cabem - 1))
                    width: grade.cw; height: grade.ch
                    radius: Kit.raioCartao - 2
                    // superfície limpa uniforme, sem contorno (15/12); dia escolhido ganha destaque suave
                    color: ehSel ? Kit.misturar(Kit.cartao, Tema.pri, Tema.escuro ? 0.22 : 0.12)
                                 : area.containsMouse ? Kit.misturar(Kit.cartao, Tema.texto, 0.04) : Kit.cartao
                    Behavior on color { ColorAnimation { duration: Curvas.tRapido } }
                    opacity: fora ? 0.45 : 1
                    Toque { id: tq; raio: cel.radius; apertado: area.pressed; dentro: area.containsMouse }
                    // ao apertar o dia encolhe um pouco e volta com rebote (mola)
                    scale: area.pressed ? 0.95 : 1
                    Behavior on scale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.002 } }
                    Item {
                        id: topo
                        x: 6; y: 6; width: parent.width - 12; height: 26
                        // hoje: o número numa forma limpa (círculo; vira squircle quando hoje é o dia escolhido)
                        Item {
                            width: 28; height: 28; y: -1
                            Forma {
                                anchors.fill: parent
                                visible: cel.ehHoje
                                tipo: cel.ehSel ? "quadrado" : "circulo"
                                cor: Tema.pri
                            }
                            Text {
                                anchors.centerIn: parent
                                text: +cel.d.substr(8, 2)
                                color: cel.ehHoje ? Tema.onPri : Tema.texto
                                font.pixelSize: 13; font.weight: cel.ehHoje ? Font.Bold : Font.Normal
                            }
                        }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 3
                            visible: !!cel.tdia && cel.tdia.max !== null && cel.width > 74
                            Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: cel.tdia ? cel.tdia.icone : ""; tam: 14; cor: Tema.sub }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: cel.tdia ? cel.tdia.max + "°" : ""; color: Tema.sub; font.pixelSize: 11 }
                        }
                    }
                    Column {
                        x: 6; y: 35; width: parent.width - 12
                        spacing: 3
                        Repeater {
                            // modelo fixo (até 3): ao redimensionar só troca o visible, sem criar/destruir etiquetas
                            model: cel.chips.slice(0, 3)
                            Chip { required property var modelData; required property int index; visible: cel.largo && index < cel.mostra; cal: pg.cal; texto: modelData.t; tipo: modelData.tipo }
                        }
                        Text {
                            visible: cel.largo && cel.chips.length > cel.mostra
                            text: "+" + (cel.chips.length - cel.mostra)
                            color: Tema.sub; font.pixelSize: 11
                        }
                    }
                    Flow {
                        visible: !cel.largo
                        x: 8; y: 38; width: parent.width - 16
                        spacing: 4
                        Repeater {
                            model: cel.chips.slice(0, 6)
                            Rectangle {
                                required property var modelData
                                width: 7; height: 7; radius: 3.5
                                color: modelData.tipo === "nacional" || modelData.tipo === "estadual" ? "#B3261E"
                                     : modelData.tipo === "facultativo" ? Tema.sub : Tema.pri
                            }
                        }
                    }
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: (pt) => pg.cal.abrirMenuDia(cel, pt.position.x, pt.position.y, cel.d)
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => tq.onde = Qt.point(m.x, m.y)
                        onClicked: pg.cal.irPara(cel.d)
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: +d.substr(8, 2) + " de " + pg.cal.meses[+d.substr(5, 2) - 1] + (chips.length ? ": " + chips.map(c => c.t).join(", ") : "")
                }
            }
        }
    }

    // ───────── o painel do dia ─────────
    LadoDia {
        id: lado
        cal: pg.cal
        parent: pg.comLado ? colLado : colEstreita
        y: pg.comLado ? 0 : meio.y + meio.height + 14
        width: parent ? parent.width : 300
        // a parte vista: a rolagem do painel e a da página (a página rola quando o banner e a grade não cabem)
        readonly property real cortadoEmCima: pg.comLado ? Math.max(0, rolLargo.contentY - rolLado.y) : 0
        readonly property real cortadoEmbaixo: pg.comLado ? Math.max(0, rolLado.y + rolLado.height - rolLargo.contentY - rolLargo.height) : 0
        vistoDe: pg.comLado ? rolLado.contentY + cortadoEmCima : rolEstreita.contentY - y
        vistoAte: pg.comLado ? rolLado.contentY + rolLado.height - cortadoEmbaixo : vistoDe + rolEstreita.height
    }
    // ensaio: mostrar o fim do painel (anotações e a Iryn)
    function rolarAoFim() {
        if (comLado) { rolLargo.contentY = Math.max(0, rolLargo.contentHeight - rolLargo.height)
                       rolLado.contentY = Math.max(0, rolLado.contentHeight - rolLado.height) }
        else rolEstreita.contentY = Math.max(0, rolEstreita.contentHeight - rolEstreita.height)
    }
    Connections { target: pg.cal; function onRolarLado() { pg.rolarAoFim() } }
    // outro dia escolhido: o painel ao lado volta para o começo (o cartão do dia)
    Connections { target: pg.cal; function onSelChanged() { if (pg.comLado) rolLado.contentY = 0 } }
    // com espaço: o banner em cima e, embaixo, a grade com o painel ao lado (o painel rola sozinho); a página inteira
    // só rola quando a janela é baixa demais para o banner e a grade juntos
    Flickable {
        id: rolLargo
        visible: pg.comLado
        anchors.fill: parent
        contentWidth: width
        contentHeight: colLargo.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height + 1
        Item { id: colLargo; width: pg.width; height: meio.y + meio.height + 14 }
    }
    Flickable {
        id: rolLado
        parent: colLargo
        visible: pg.comLado
        x: pg.width - pg.folga - pg.larguraLado - 8; y: meio.y
        width: pg.larguraLado; height: meio.height
        contentHeight: colLado.implicitHeight + 8
        contentWidth: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        Item { id: colLado; width: parent.width; implicitHeight: lado.implicitHeight }
    }
    // janela estreita: a grade e o painel, um embaixo do outro (só rola para baixo)
    Flickable {
        id: rolEstreita
        visible: !pg.comLado
        anchors.fill: parent
        anchors.topMargin: 8; anchors.rightMargin: 12; anchors.bottomMargin: 8
        contentHeight: colEstreita.implicitHeight + 14
        contentWidth: width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        Item { id: colEstreita; width: parent.width; implicitHeight: lado.y + lado.implicitHeight }
    }
}
