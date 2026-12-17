// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A carteira anotada pela própria pessoa: o que tem e quanto vale hoje. Fica só neste PC
// (~/.local/share/lavyn/investimentos/carteira.json); o Lavyn não liga em banco nem corretora.
Rolagem {
    id: pag
    signal anotar()
    signal mudar(var item)
    readonly property var lista: Dados.carteira.slice().sort((a, b) => b.valor - a.valor)
    readonly property var porTipo: {
        const t = {}
        for (const i of Dados.carteira) t[i.tipo || qsTr("Outro")] = (t[i.tipo || qsTr("Outro")] || 0) + i.valor
        return Object.keys(t).map(k => ({ tipo: k, valor: t[k] })).sort((a, b) => b.valor - a.valor)
    }
    readonly property real proventos: Dados.carteira.reduce((s, i) => s + (i.proventosTotal || 0), 0)
    coluna.spacing: 20
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Carteira"); sub: qsTr("Anote o que você tem. Fica só neste computador; o Lavyn não liga em banco nem corretora.") }
    ListaGrupo {
        visible: pag.lista.length > 0
        ItemLista { clicavel: false; tituloGrande: true; titulo: Dados.dinheiro(Dados.totalCarteira)
                    detalhe: (pag.lista.length === 1 ? qsTr("Total anotado · 1 item") : qsTr("Total anotado · %1 itens").arg(pag.lista.length))
                            + (pag.proventos > 0 ? qsTr(" · %1 em proventos").arg(Dados.dinheiro(pag.proventos)) : "") }
        Repeater {
            model: pag.porTipo
            ItemLista {
                required property var modelData
                clicavel: false
                titulo: modelData.tipo
                detalhe: Dados.dinheiro(modelData.valor) + " · " + Math.round(modelData.valor / Math.max(1e-9, Dados.totalCarteira) * 100) + " %"
                Rectangle { width: 120; height: 8; radius: 4; color: Kit.alfa(Tema.pri, 0.15)
                    Rectangle { width: Math.max(6, parent.width * modelData.valor / Math.max(1e-9, Dados.totalCarteira)); height: 8; radius: 4; color: Tema.pri } }
            }
        }
    }
    ListaGrupo {
        visible: pag.lista.length > 0
        titulo: qsTr("Itens")
        Repeater {
            model: pag.lista
            ItemLista {
                required property var modelData
                titulo: modelData.nome
                detalhe: Dados.dinheiro(modelData.valor) + " · " + (modelData.tipo || qsTr("Outro")) + (modelData.nota ? " · " + modelData.nota : "")
                         + qsTr(" · anotado em %1").arg(modelData.data.split("-").reverse().join("/"))
                         + (modelData.proventosTotal > 0 ? qsTr(" · %1 em proventos").arg(Dados.dinheiro(modelData.proventosTotal)) : "")
                onClicado: pag.mudar(modelData)
                Botao { tipo: "icone"; icone: "user-trash-symbolic"; dica: qsTr("Apagar"); onClicado: Dados.apagar(modelData.id) }
            }
        }
    }
    // PROVENTOS POR MÊS: os últimos 12 meses em barras (soma do que foi registrado em cada item)
    readonly property var meses: {
        const r = [], hoje = new Date()
        for (let k = 11; k >= 0; k--) {
            const d = new Date(hoje.getFullYear(), hoje.getMonth() - k, 1)
            r.push({ chave: d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0"),
                     nome: Qt.locale("pt_BR").monthName(d.getMonth(), Locale.ShortFormat).replace(".", ""), valor: 0 })
        }
        for (const i of Dados.carteira)
            for (const p of (i.proventos || [])) {
                const m = r.find(x => String(p.data).startsWith(x.chave))
                if (m) m.valor += Number(p.valor) || 0
            }
        return r
    }
    readonly property real maiorMes: meses.reduce((s, m) => Math.max(s, m.valor), 0)
    ListaGrupo {
        visible: pag.maiorMes > 0
        titulo: qsTr("Proventos por mês")
        Item {
            width: parent ? parent.width : 300; height: 150
            Row {
                anchors { fill: parent; margins: 12 }
                spacing: 6
                Repeater {
                    model: pag.meses
                    Item {
                        required property var modelData
                        width: (parent.width - 66) / 12; height: parent.height
                        Rectangle {
                            anchors { bottom: rotMes.top; bottomMargin: 4; horizontalCenter: parent.horizontalCenter }
                            width: Math.min(parent.width, 28); radius: 6
                            height: Math.max(modelData.valor > 0 ? 4 : 2, (parent.height - 22) * modelData.valor / Math.max(1e-9, pag.maiorMes))
                            color: modelData.valor > 0 ? Tema.pri : Kit.alfa(Tema.pri, 0.15)
                        }
                        Text { id: rotMes; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                               text: modelData.nome; color: Tema.sub; font.pixelSize: 11 }
                    }
                }
            }
        }
    }
    // AJUDA PARA O IMPOSTO DE RENDA: o que vai em "Bens e Direitos" (o valor anotado) e em "Rendimentos" (os proventos
    // do ano passado), pronto para copiar. Só organiza o que a pessoa anotou; não é orientação fiscal.
    readonly property int anoIr: new Date().getFullYear() - 1
    function textoIr() {
        let t = qsTr("BENS E DIREITOS (situação anotada)") + "\n"
        for (const i of pag.lista) t += "- " + i.nome + " (" + (i.tipo || qsTr("Outro")) + "): " + Dados.dinheiro(i.valor) + "\n"
        t += "\n" + qsTr("RENDIMENTOS RECEBIDOS EM %1 (proventos)").arg(pag.anoIr) + "\n"
        let algum = false
        for (const i of pag.lista) {
            const s = (i.proventos || []).filter(p => String(p.data).startsWith(String(pag.anoIr))).reduce((a, p) => a + (Number(p.valor) || 0), 0)
            if (s > 0) { t += "- " + i.nome + ": " + Dados.dinheiro(s) + "\n"; algum = true }
        }
        if (!algum) t += qsTr("Nenhum provento anotado nesse ano.") + "\n"
        return t
    }
    ListaGrupo {
        visible: pag.lista.length > 0
        titulo: qsTr("Ajuda para o Imposto de Renda")
        ItemLista {
            clicavel: false
            titulo: qsTr("Lista de bens e rendimentos de %1").arg(pag.anoIr)
            detalhe: qsTr("Organiza o que você anotou para copiar na declaração. Confira com os informes da corretora; não é orientação fiscal.")
            Botao { tipo: "tonal"; texto: qsTr("Copiar"); icone: "edit-copy-symbolic"
                    onClicado: { copiador.text = pag.textoIr(); copiador.selectAll(); copiador.copy(); texto = qsTr("Copiado") } }
        }
        TextEdit { id: copiador; visible: false }
    }
    Vazio {
        visible: !pag.lista.length
        titulo: qsTr("Nada anotado ainda")
        texto: qsTr("Anote seus investimentos para ver o total e a divisão por tipo. Nada sai deste computador.")
        Botao { tipo: "cheio"; texto: qsTr("Anotar investimento"); icone: "list-add-symbolic"; onClicado: pag.anotar() }
    }
}
