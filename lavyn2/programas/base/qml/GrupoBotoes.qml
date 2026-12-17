// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Grupo de botões ligados do Material 3 Expressive (no lugar das abas e dos "segmentos"): as peças encostadas, com
// cantos pequenos por dentro e redondos nas pontas; a escolhida vira pílula cheia na cor principal (transição curta,
// sem mola: o grupo não é o controle principal da tela).
// Uso: GrupoBotoes { opcoes: [[qsTr("Dia"), "icone"], [qsTr("Semana")], [qsTr("Mês")]]; atual: 0; onEscolhido: (i) => … }
Row {
    id: g
    property var opcoes: []
    property int atual: 0
    property string tamanho: "m"
    // controlado: true = só avisa (escolhido) e mostra o "atual" que o programa der; false = troca "atual" sozinho
    property bool controlado: false
    // 10/12 (prévia LAVYN_CORES_VARIADAS=1): cada opção não escolhida com uma cor de apoio ({fundo, tinta}); a escolhida fica na cor do programa
    property var cores: []
    signal escolhido(int i)
    // segue o estilo da interface (Compacto, Padrão, Moderno), também o "Normal | Avançado" da barra de título (criador, 08/12)
    readonly property int alturaPadrao: ({ pp: Kit.estilo === "b" ? 28 : Kit.estilo === "c" ? 34 : 32, p: Kit.altura - 4, m: Kit.altura, g: Kit.m.botaoG })[tamanho] || Kit.altura
    spacing: Kit.estilo === "c" ? 6 : 4          // vão visível entre as peças (10/12: pareciam coladas)
    Repeater {
        model: g.opcoes
        Item {
            id: peca
            required property var modelData
            required property int index
            readonly property bool on: index === g.atual
            readonly property bool primeiro: index === 0
            readonly property bool ultimo: index === g.opcoes.length - 1
            readonly property real base: rot.implicitWidth + (modelData[1] || on ? 26 : 0) + g.alturaPadrao * 0.9
            width: base + (area.pressed && Kit.molas ? 8 : 0)
            Behavior on width { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
            height: g.alturaPadrao
            // raios: metamorfose M3 Expressive entre pílula e squircle suave
            readonly property real cheio: height / 2
            readonly property real ativo: Math.round(height * 0.32)
            readonly property real dentro: Kit.estilo === "b" ? 6 : Math.round(height * 0.24)
            property real rE: on ? ativo : primeiro ? cheio : dentro
            property real rD: on ? ativo : ultimo ? cheio : dentro
            Behavior on rE { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
            Behavior on rD { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
            // Padronagem 2.0: abas/grupos ligados sempre numa única cor (ativa na cor do programa, demais limpas em Kit.cartao)
            readonly property color letra: on ? Tema.onPri : Tema.texto
            property color tinta: on ? Tema.pri : Kit.cartao
            Behavior on tinta { ColorAnimation { duration: Curvas.tRapido } }
            Canto { anchors.fill: parent; cor: peca.tinta; raioSE: peca.rE; raioIE: peca.rE; raioSD: peca.rD; raioID: peca.rD
                    larguraBorda: peca.on ? 0 : 1; corBorda: Kit.alfa(Tema.texto, Tema.escuro ? 0.14 : 0.08) }
            Canto { anchors.fill: parent; raioSE: peca.rE; raioIE: peca.rE; raioSD: peca.rD; raioID: peca.rD
                    cor: Kit.alfa(peca.letra, area.pressed ? 0.12 : area.containsMouse ? 0.08 : 0) }
            Row {
                anchors.centerIn: parent; spacing: Kit.estilo === "b" ? 6 : 8
                Simbolo { visible: !!peca.modelData[1] || peca.on; anchors.verticalCenter: parent.verticalCenter; tam: Kit.estilo === "b" ? 15 : 18
                          nome: peca.on && !peca.modelData[1] ? "object-select-symbolic" : (peca.modelData[1] || "")
                          cor: peca.letra
                          scale: peca.on ? 1.06 : 1.0
                          Behavior on scale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } } }
                Text { id: rot; anchors.verticalCenter: parent.verticalCenter; text: peca.modelData[0]
                       color: peca.letra; font.pixelSize: Kit.estilo === "b" ? 13 : 14
                       font.weight: peca.on ? Font.DemiBold : Font.Medium }
            }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (!g.controlado) g.atual = peca.index; g.escolhido(peca.index) } }
            Accessible.role: Accessible.RadioButton; Accessible.name: modelData[0]; Accessible.checked: on
        }
    }
}
