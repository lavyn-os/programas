// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// "Pedir à Iryn": entende o pedido (as regras do 1.0) e pergunta antes de fazer
Rectangle {
    id: ir
    width: parent ? parent.width : 400
    height: Kit.m.aviso48
    radius: height / 2
    color: Kit.irynFundo
    property var pedido: null
    function pedir() {
        const t = campo.texto.trim()
        if (!t) return
        const r = Dados.entender(t)
        const j = ir.Window.window
        if (!r.tipo) { j.avisar(qsTr("A Iryn não entendeu. Tente: “me acorda às 6h”, “timer de 10 minutos” ou “desliga o PC em 1 hora”."), 6); return }
        pedido = r
        confirmar.texto = r.frase
        confirmar.abrir()
    }
    Image { smooth: true;
        id: ic
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 28; sourceSize: Qt.size(56, 56); asynchronous: true
        source: Ponte.icone("org.lavyn.Iryn")
    }
    Campo {
        id: campo
        anchors { left: ic.right; leftMargin: 4; right: bt.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
        color: "transparent"
        corTexto: Kit.irynTexto
        dica: qsTr("“me acorda às 6h” · “desliga o PC em 1 hora” · “timer de 10 minutos”")
        onConfirmado: ir.pedir()
    }
    Botao {
        id: bt
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        texto: qsTr("Pedir à Iryn"); tipo: "cheio"
        corFundo: Kit.irynBotao; corTexto: Kit.irynBotaoTexto
        onClicado: ir.pedir()
    }
    // o diálogo abre na janela toda
    Dialogo {
        id: confirmar
        parent: ir.Window.window ? ir.Window.window.contentItem : ir
        titulo: qsTr("A Iryn vai fazer isto:"); confirmar: qsTr("Fazer")
        onAceito: {
            const r = ir.pedido
            Dados.fazer(r)
            campo.texto = ""
            const j = ir.Window.window
            j.avisar(qsTr("Feito: %1").arg(r.frase))
            j.ir(r.tipo === "alarme" ? "alarmes" : r.tipo === "timer" ? "timer" : "acoes")
        }
    }
}
