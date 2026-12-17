// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// Roteiro dia a dia: cada dia da viagem é um grupo, com as atividades na ordem da hora
Rolagem {
    id: pag
    readonly property var jan: Window.window
    readonly property var v: jan ? jan.v : ({})
    readonly property string id_: v.id || ""
    readonly property var dias: { v; return id_ ? Viagens.dias(id_) : [] }
    function doDia(n) {
        return (v.roteiro || []).filter(x => x.dia === n).sort((a, b) => (a.hora || "99") < (b.hora || "99") ? -1 : (a.hora || "99") > (b.hora || "99") ? 1 : 0)
    }
    coluna.spacing: 24
    SemViagem { visible: !pag.id_ }
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: cab.cabecalho; texto: cab.cabecalho.titulo
                     visible: cab.visible && !!cab.cabecalho.titulo && opacity > 0 }
    Cabeca {
        id: cab
        visible: !!pag.id_
        sub: qsTr("O que fazer em cada dia. A hora é opcional.")
        Botao { tipo: "tonal"; icone: "list-add-symbolic"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Adicionar"); dica: qsTr("Adicionar ao roteiro")
                onClicado: novo.pedir(0) }
    }
    // o mapa do roteiro: as atividades achadas no OpenStreetMap viram pontos numerados (o mesmo número da ordem do
    // roteiro), ligados por uma linha fina na ordem da visita
    property var mapa: null
    readonly property int qtd: (v.roteiro || []).length
    function pedirMapa() { if (id_ && qtd) Viagens.montarMapa(id_, Math.round(cartaoMapa.width), cartaoMapa.height) }
    onId_Changed: { mapa = null; Qt.callLater(pedirMapa) }
    onQtdChanged: Qt.callLater(pedirMapa)
    Component.onCompleted: Qt.callLater(pedirMapa)
    Connections {
        target: Viagens
        function onMapaPronto(id, m) { if (id === pag.id_) pag.mapa = m.erro ? null : m }
    }
    Rectangle {
        id: cartaoMapa
        visible: !!pag.id_ && pag.qtd > 0 && !!pag.mapa
        width: parent.width; height: 300; radius: Kit.raioCartao; color: Kit.cartao
        // sem contorno (receita 15/12)
        clip: true
        layer.enabled: visible
        Repeater {
            model: pag.mapa ? pag.mapa.ladrilhos : []
            Image { required property var modelData; x: modelData.x; y: modelData.y; width: 256; height: 256
                    source: "file://" + modelData.arquivo; asynchronous: true; smooth: true }
        }
        Shape {
            anchors.fill: parent
            visible: !!pag.mapa && pag.mapa.pontos.length > 1
            ShapePath {
                strokeColor: Tema.pri; strokeWidth: 2; fillColor: "transparent"
                PathPolyline { path: pag.mapa ? pag.mapa.pontos.map(p => Qt.point(p.x, p.y)) : [] }
            }
        }
        Repeater {
            model: pag.mapa ? pag.mapa.pontos : []
            Rectangle {
                required property var modelData
                x: modelData.x - 14; y: modelData.y - 14; width: 28; height: 28; radius: 14
                color: Tema.pri; border.width: 2; border.color: Tema.onPri
                Text { anchors.centerIn: parent; text: parent.modelData.n; color: Tema.onPri; font.pixelSize: 13; font.weight: Font.DemiBold }
                Accessible.role: Accessible.StaticText; Accessible.name: qsTr("%1. %2").arg(modelData.n).arg(modelData.texto)
            }
        }
        Text {
            anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
            text: pag.mapa && pag.mapa.pontos.length < pag.mapa.total
                  ? qsTr("%1 de %2 no mapa · © OpenStreetMap").arg(pag.mapa.pontos.length).arg(pag.mapa.total) : qsTr("© OpenStreetMap")
            color: "#333"; font.pixelSize: 11
            Rectangle { anchors.fill: parent; anchors.margins: -4; z: -1; radius: 6; color: "#ccffffff" }
        }
    }
    // OPÇÃO A do criador: a trilha numerada. Cada dia é uma bolinha com o número, ligada à seguinte por uma linha
    // fina; as atividades do dia em cartões ao lado, na ordem da hora. Os dias entram em cascata, uma vez.
    Column {
        visible: !!pag.id_
        width: parent.width
        spacing: 0
        Repeater {
            model: pag.dias
            Item {
                id: grupo
                required property var modelData
                required property int index
                readonly property var atividades: { pag.v; return pag.doDia(modelData.n) }
                width: parent.width; height: corpo.implicitHeight + 20
                property real e: 0
                opacity: e
                transform: Translate { x: -16 * (1 - grupo.e) }
                Component.onCompleted: e = 1
                Behavior on e { enabled: Kit.molas; SequentialAnimation { PauseAnimation { duration: 70 * Math.min(grupo.index, 8) }
                                NumberAnimation { duration: Curvas.tMedio; easing.type: Easing.OutCubic } } }
                // a linha da trilha (até o dia seguinte)
                Rectangle { x: 19; y: 40; width: 2; height: parent.height - 40; radius: 1
                            visible: grupo.index < pag.dias.length - 1; color: Kit.alfa(Tema.pri, 0.35) }
                Rectangle {
                    width: 40; height: 40; radius: 20
                    color: grupo.atividades.length ? Tema.pri : Kit.fundo
                    border.width: grupo.atividades.length ? 0 : 2; border.color: Kit.alfa(Tema.pri, 0.5)
                    Text { anchors.centerIn: parent; text: grupo.modelData.n; font.pixelSize: 16; font.weight: Font.DemiBold
                           color: grupo.atividades.length ? Tema.onPri : Tema.pri }
                }
                Column {
                    id: corpo
                    anchors { left: parent.left; leftMargin: 56; right: parent.right }
                    spacing: 6
                    Item {
                        width: parent.width; height: Kit.altura
                        Text { anchors { left: parent.left; right: maisDia.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                               text: grupo.modelData.nome; color: Tema.pri; font.pixelSize: 16; font.weight: Font.DemiBold; elide: Text.ElideRight
                               Accessible.role: Accessible.Heading; Accessible.name: qsTr("Dia %1 · %2").arg(grupo.modelData.n).arg(grupo.modelData.nome) }
                        Botao { id: maisDia; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                tipo: "icone"; icone: "list-add-symbolic"; dica: qsTr("Adicionar neste dia"); onClicado: novo.pedir(grupo.modelData.n - 1) }
                    }
                    // dia livre: o cartão tracejado chama para planejar
                    Rectangle {
                        visible: !grupo.atividades.length
                        width: parent.width; height: Kit.m.linha; radius: Kit.raioCartao + 4
                        color: livre.containsMouse ? Kit.alfa(Tema.texto, 0.05) : "transparent"
                        border.width: 1.5; border.color: Kit.alfa(Tema.texto, 0.22)
                        Row {
                            x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                            Simbolo { anchors.verticalCenter: parent.verticalCenter; nome: "list-add-symbolic"; tam: 16; cor: Tema.sub }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Dia livre · toque para planejar"); color: Tema.sub; font.pixelSize: 14 }
                        }
                        MouseArea { id: livre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: novo.pedir(grupo.modelData.n - 1) }
                        Accessible.role: Accessible.Button; Accessible.name: qsTr("Dia livre")
                    }
                    Repeater {
                        model: grupo.atividades
                        Rectangle {
                            id: atv
                            required property var modelData
                            width: corpo.width; height: Math.max(64, colA.implicitHeight + 24); radius: 20; color: Kit.cartao
                            // sem contorno (receita 15/12)
                            Circulo { id: cA; x: 14; anchors.verticalCenter: parent.verticalCenter; tam: 36; cor: "verde"
                                      simbolo: atv.modelData.hora ? "document-open-recent-symbolic" : "starred-symbolic" }
                            Column {
                                id: colA
                                anchors { left: cA.right; leftMargin: 14; right: tira.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                spacing: 2
                                Text { width: parent.width; text: atv.modelData.texto; color: Tema.texto; font.pixelSize: 15; wrapMode: Text.Wrap }
                                Text { width: parent.width; text: atv.modelData.hora || qsTr("Sem hora"); color: Tema.sub; font.pixelSize: 12 }
                            }
                            Botao { id: tira; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Tirar do roteiro")
                                    onClicado: Viagens.tirar(pag.id_, "roteiro", atv.modelData.id) }
                        }
                    }
                }
            }
        }
    }
    // "Leve no celular": o roteiro inteiro copiado para colar na conversa (AVANÇADO mostra também o total)
    Rectangle {
        visible: !!pag.id_
        width: parent.width; height: Math.max(84, colL.implicitHeight + 32); radius: Kit.raioCartao; color: Kit.cartao
        // sem contorno (receita 15/12)
        Circulo { id: cL; x: 18; anchors.verticalCenter: parent.verticalCenter; tam: 40; cor: "verde"; simbolo: "send-to-symbolic" }
        Column {
            id: colL
            anchors { left: cL.right; leftMargin: 14; right: bL.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text { width: parent.width; text: qsTr("Leve no celular"); color: Tema.texto; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight }
            Text { width: parent.width; wrapMode: Text.Wrap; color: Tema.sub; font.pixelSize: 12
                   text: pag.jan && pag.jan.avancado
                         ? (n => n === 1 ? qsTr("1 atividade em %1 dias. Copie o resumo e cole na conversa com quem vai junto.").arg(pag.dias.length)
                                         : qsTr("%1 atividades em %2 dias. Copie o resumo e cole na conversa com quem vai junto.").arg(n).arg(pag.dias.length))((pag.v.roteiro || []).length)
                         : qsTr("Copie o resumo da viagem e cole na conversa com quem vai junto.") }
        }
        Botao { id: bL; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                tipo: "tonal"; icone: "edit-copy-symbolic"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Copiar resumo"); dica: qsTr("Copiar o resumo da viagem")
                onClicado: { copia.text = Viagens.resumo(pag.id_); copia.selectAll(); copia.copy(); pag.jan.avisar(qsTr("Resumo da viagem copiado. É só colar na conversa.")) } }
        TextEdit { id: copia; visible: false }
    }
    Dialogo {
        id: novo
        parent: pag.jan ? pag.jan.contentItem : pag
        titulo: qsTr("Adicionar ao roteiro"); texto: qsTr("Escolha o dia e escreva o que fazer."); confirmar: qsTr("Adicionar")
        fecharAoAceitar: false
        podeConfirmar: oque.texto.trim() !== ""
        function pedir(i) { dia.atual = i; hora.texto = ""; oque.texto = ""; abrir() }
        Escolha { id: dia; width: parent.width; opcoes: pag.dias.map(d => qsTr("Dia %1 · %2").arg(d.n).arg(d.nome)) }
        Campo { id: oque; width: parent.width; dica: qsTr("O que fazer (ex.: Museu às 10h, jantar no centro)") }
        Campo { id: hora; width: 140; dica: qsTr("Hora (HH:MM)") }
        onAceito: {
            if (!Viagens.adicionar(pag.id_, "roteiro", { dia: dia.atual + 1, texto: oque.texto, hora: hora.texto })) {
                pag.jan.avisar(qsTr("Hora inválida. Use o formato 09:30, ou deixe em branco.")); return }
            fechar()
        }
    }
    readonly property alias dialogo: novo
}
