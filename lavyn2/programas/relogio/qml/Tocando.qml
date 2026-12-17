// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// A tela do alarme tocando: hora grande, nome, Soneca e Parar. O som toca em laço; 10 min sem resposta, para sozinho.
Janela {
    id: jan
    property string ident
    readonly property var al: Dados.alarme(ident)
    nome: "Alarme"
    larguraNormal: 560; alturaNormal: 420
    property bool parado: false
    function parar(soneca) {
        if (parado) return
        parado = true
        Dados.tocar(false)
        if (soneca) Dados.soneca(ident)
        jan.close()
        jan.destroy()
    }
    Component.onCompleted: { show(); requestActivate(); Dados.tocar(true, jan.al.som || "") }
    onClosing: parar(false)
    Timer { interval: 10 * 60 * 1000; running: true; onTriggered: jan.parar(false) }
    property string hora: Dados.horaAgora()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: jan.hora = Dados.horaAgora() }
    Rectangle {
        anchors.fill: parent
        color: Kit.fundo
        bottomLeftRadius: jan.raio; bottomRightRadius: jan.raio
        Column {
            anchors.centerIn: parent
            spacing: 14
            Ilustracao { anchors.horizontalCenter: parent.horizontalCenter; width: 160; height: 120; simbolo: "lavyn-alarme-symbolic"; variante: 0 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: jan.hora
                   color: Tema.texto; font.pixelSize: 80; font.weight: Font.Light }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: jan.al.nome || qsTr("Alarme"); color: Tema.texto; font.pixelSize: 16; font.weight: Font.DemiBold }
            // o clima de agora, da previsão que o Calendário já guardou (some se não houver)
            Text { readonly property string clima: Dados.climaAgora()
                   visible: clima !== ""; anchors.horizontalCenter: parent.horizontalCenter; text: clima; color: Tema.sub; font.pixelSize: 14 }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 12; topPadding: 10
                Botao { texto: qsTr("Soneca · %1 min").arg((jan.al.soneca || 10)); onClicado: jan.parar(true) }
                Botao { texto: qsTr("Parar"); tipo: "cheio"; onClicado: jan.parar(false) }
            }
        }
    }
}
