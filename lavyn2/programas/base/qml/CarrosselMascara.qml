// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Carrossel com máscara do Material 3 Expressive (16/12/2026, criador aprovou o exemplo): um cartão grande e os outros
// em faixas finas ao lado; clicar numa faixa faz ela crescer com a mola (as outras encolhem); clicar no grande abre
// (fn). A imagem não muda de tamanho (só a máscara), então não é recarregada enquanto anda. Nada passa dos lados.
//   CarrosselMascara { width: parent.width; height: 220; itens: [{ titulo, sub, imagem, cor, fn }] }
//   imagem: caminho ou url (vazio: só a cor)
Item {
    id: cr
    property var itens: []                       // [{ titulo, sub, imagem, cor, fn }]
    property int atual: 0
    readonly property real estreita: 64
    readonly property real espaco: 8
    readonly property int n: Math.min(itens.length, Math.max(2, Math.floor((width - 240) / (estreita + espaco)) + 1), 6)
    readonly property real grande: Math.max(estreita, width - (n - 1) * (estreita + espaco))
    implicitHeight: 220
    clip: true
    onItensChanged: if (atual >= itens.length) atual = 0
    Row {
        spacing: cr.espaco
        Repeater {
            model: cr.itens.slice(0, cr.n)
            Item {
                id: fx
                required property var modelData
                required property int index
                readonly property bool aberto: index === cr.atual
                width: aberto ? cr.grande : cr.estreita
                height: cr.height
                Behavior on width { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("padrao")[0]; damping: Kit.molaQt("padrao")[1]; epsilon: 0.25 } }
                clip: true
                layer.enabled: !Ponte.software && Qt.platform.pluginName !== "offscreen"
                layer.effect: Recorte { raio: 28 }
                Rectangle { anchors.fill: parent; color: fx.modelData.cor || Tema.secCont }
                Image {
                    width: cr.grande; height: parent.height; anchors.horizontalCenter: parent.horizontalCenter
                    readonly property string c: fx.modelData.imagem || ""
                    source: !c ? "" : (c.startsWith("/") ? "file://" + c : c)
                    sourceSize: Qt.size(Math.round(cr.grande * 1.5), Math.round(cr.height * 1.5))
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                    visible: status === Image.Ready
                }
                Rectangle {                      // o véu de baixo, para o nome ler bem em qualquer capa
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: parent.height * 0.5
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.55) }
                    }
                }
                Column {
                    x: 20; anchors.bottom: parent.bottom; anchors.bottomMargin: 18
                    width: cr.grande - 40
                    opacity: fx.aberto ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Kit.molas ? Kit.tEfeitoPadrao : 0 } }
                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: fx.modelData.titulo || ""
                           color: "white"; font.pixelSize: 22; font.weight: Font.Bold }
                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: fx.modelData.sub || ""
                           color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: 13 }
                }
                MouseArea {
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: fx.aberto ? (fx.modelData.fn && fx.modelData.fn()) : cr.atual = fx.index
                }
                Accessible.role: Accessible.Button
                Accessible.name: fx.modelData.titulo || ""
                Accessible.onPressAction: fx.aberto ? (fx.modelData.fn && fx.modelData.fn()) : cr.atual = fx.index
            }
        }
    }
}
