// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Reservas e documentos ANOTADOS pela pessoa (códigos, horários de voo, endereço do hotel). Nada é reservado aqui.
Rolagem {
    id: pag
    readonly property var jan: Window.window
    readonly property var v: jan ? jan.v : ({})
    readonly property string id_: v.id || ""
    readonly property var icones: ({ "Voo": "airplane-mode-symbolic", "Hospedagem": "go-home-symbolic", "Ônibus ou trem": "mark-location-symbolic",
                                     "Carro": "find-location-symbolic", "Ingresso": "starred-symbolic", "Seguro": "lavyn-carteira-seguranca-symbolic",
                                     "Documento": "x-office-document-symbolic" })
    coluna.spacing: 24
    SemViagem { visible: !pag.id_ }
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: cab.cabecalho; texto: cab.cabecalho.titulo
                     visible: cab.visible && !!cab.cabecalho.titulo && opacity > 0 }
    Cabeca {
        id: cab
        visible: !!pag.id_
        sub: qsTr("Anote códigos de reserva, horários e endereços. Ficam só neste computador; o Lavyn não compra nem reserva nada.")
        Botao { tipo: "tonal"; icone: "list-add-symbolic"; texto: pag.jan && pag.jan.compacta ? "" : qsTr("Anotar"); dica: qsTr("Anotar reserva ou documento")
                onClicado: novo.pedir() }
    }
    ListaGrupo {
        visible: !!pag.id_ && (pag.v.docs || []).length > 0
        Repeater {
            model: pag.v.docs || []
            ItemLista {
                required property var modelData
                icone: pag.icones[modelData.tipo] || "x-office-document-symbolic"
                titulo: modelData.titulo; clicavel: false
                detalhe: [modelData.tipo, modelData.quando, modelData.codigo ? qsTr("Código %1").arg(modelData.codigo): "", modelData.notas].filter(x => !!x).join(" · ")
                Row {
                    spacing: 8
                    Botao { anchors.verticalCenter: parent.verticalCenter; tipo: "icone"; icone: "edit-copy-symbolic"; dica: qsTr("Copiar o código")
                            visible: !!modelData.codigo; onClicado: { copia.text = modelData.codigo; copia.selectAll(); copia.copy(); pag.jan.avisar(qsTr("Código copiado.")) } }
                    Botao { anchors.verticalCenter: parent.verticalCenter; tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Apagar a anotação")
                            onClicado: Viagens.tirar(pag.id_, "docs", modelData.id) }
                }
            }
        }
    }
    TextEdit { id: copia; visible: false }
    Texto { visible: !!pag.id_ && !(pag.v.docs || []).length; width: parent.width; leftPadding: 4; papel: "legenda"; wrapMode: Text.Wrap
            text: qsTr("Nada anotado ainda. Ex.: o voo de ida com o código da reserva e o horário de embarque.") }
    Dialogo {
        id: novo
        parent: pag.jan ? pag.jan.contentItem : pag
        titulo: qsTr("Anotar reserva ou documento"); texto: qsTr("Tudo digitado por você; nada é enviado."); confirmar: qsTr("Salvar")
        podeConfirmar: tit.texto.trim() !== ""
        function pedir() { tipo.atual = 0; tit.texto = ""; codigo.texto = ""; quando.texto = ""; notas.texto = ""; abrir() }
        Escolha { id: tipo; width: parent.width; opcoes: Viagens.tiposDoc }
        Campo { id: tit; width: parent.width; dica: qsTr("Título (ex.: Voo de ida, Hotel no centro)") }
        Campo { id: quando; width: parent.width; dica: qsTr("Quando (ex.: 12/01 às 22:40, check-in 14h)") }
        Campo { id: codigo; width: parent.width; dica: qsTr("Código da reserva (opcional)") }
        Campo { id: notas; width: parent.width; dica: qsTr("Notas (portão, endereço, telefone…)") }
        onAceito: Viagens.adicionar(pag.id_, "docs", { tipo: Viagens.tiposDoc[tipo.atual], titulo: tit.texto, codigo: codigo.texto, quando: quando.texto, notas: notas.texto })
    }
}
