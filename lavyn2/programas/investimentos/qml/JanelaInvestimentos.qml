// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// Investimentos: SÓ INFORMA (regra da CVM). Indicadores do Banco Central, três simuladores e a carteira anotada.
// MOLDE 08/12 (Configurações C): a BarraLateral do kit com o "Anotar investimento" como botão principal no topo, cada
// página com a cor do assunto e a dica. As cinco páginas aparecem sempre (como na prévia A que o criador escolheu); o
// Avançado da barra de título acrescenta a curva mês a mês e o número anterior de cada indicador. O aviso fixo e
// discreto (CVM) fica no pé.
Janela {
    id: jan
    nome: "Investimentos"
    larguraNormal: 1100; alturaNormal: 760
    readonly property var paginas: [
        { chave: "indicadores", icone: "utilities-system-monitor-symbolic", nome: qsTr("Indicadores"), dica: qsTr("Selic, CDI, IPCA, dólar"), cor: "azul", arq: "Indicadores.qml" },
        { chave: "simular", icone: "lavyn-carteira-calculadora-symbolic", nome: qsTr("Juros"), dica: qsTr("Quanto um valor pode virar"), cor: "verde", arq: "Simular.qml" },
        { chave: "comparar", icone: "lavyn-comparar-symbolic", nome: qsTr("Comparar"), dica: qsTr("Poupança, CDB ou Tesouro"), cor: "lilas", arq: "Comparar.qml" },
        { chave: "reserva", icone: "security-high-symbolic", nome: qsTr("Reserva"), dica: qsTr("Para os imprevistos"), cor: "laranja", arq: "Reserva.qml" },
        { chave: "carteira", icone: "lavyn-carteira-inicio-symbolic", nome: qsTr("Carteira"), dica: qsTr("O que você anotou"), cor: "ciano", arq: "Carteira.qml" }]
    function anotarInvestimento() { anotar.abrir() }
    property string atual: "indicadores"
    function ir(chave) { if (paginas.find(x => x.chave === chave)) atual = chave }
    readonly property var tipos: ["Renda fixa", "Tesouro Direto", "Poupança", "Ações", "Fundos", "Previdência", "Cripto", "Outro"]
    Component.onCompleted: Dados.atualizar()

    Item {
        anchors.fill: parent
        BarraLateral {
            id: trilho
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            itens: jan.paginas
            atual: jan.atual
            onEscolhido: (c) => jan.ir(c)
            Botao { tipo: "cheio"; icone: "list-add-symbolic"; width: parent.width; dica: qsTr("Anotar investimento")
                    texto: trilho.estreita ? "" : qsTr("Anotar investimento"); onClicado: anotar.abrir() }
        }
        Item {
            id: palco
            anchors { left: trilho.right; right: parent.right; top: parent.top; bottom: aviso.top; bottomMargin: 6 }
            clip: true   // a página rola por baixo do aviso, sem encostar nele
            Repeater {
                id: rep
                model: jan.paginas
                Loader {
                    required property var modelData
                    anchors.fill: parent
                    readonly property bool minha: jan.atual === modelData.chave
                    active: minha || item !== null
                    source: modelData.arq
                    opacity: minha ? 1 : 0
                    visible: opacity > 0.01
                    enabled: minha
                    Behavior on opacity { OpacityAnimator { duration: Curvas.tPadrao } }
                    transform: Translate { y: minha ? 0 : 16
                        Behavior on y { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando)); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } } }
                    onLoaded: if (modelData.chave === "carteira") {
                        item.anotar.connect(() => anotar.abrir())
                        item.mudar.connect((i) => { mudar.item = i; mudar.abrir() })
                    }
                }
            }
        }
        // o aviso fixo (regra da CVM), discreto, no pé
        Text {
            id: aviso
            anchors { left: trilho.right; right: parent.right; bottom: parent.bottom; margins: 8 }
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            text: qsTr("Informativo. Não é recomendação de investimento.")
            color: Tema.sub; font.pixelSize: 12
        }
    }
    Dialogo {
        id: anotar
        titulo: qsTr("Anotar investimento"); texto: qsTr("Só fica neste computador."); confirmar: qsTr("Salvar")
        fecharAoAceitar: false
        podeConfirmar: !!nomeInv.texto.trim() && !!valorInv.texto.trim() && !Dados.erroValor(valorInv.texto)
        onAbertoChanged: if (aberto) { nomeInv.texto = ""; valorInv.texto = ""; notaInv.texto = ""; tipoInv.atual = 0 }
        Campo { id: nomeInv; width: parent.width; dica: qsTr("Nome (ex.: CDB do banco, Tesouro 2029)") }
        Campo { id: valorInv; width: parent.width; dica: qsTr("Quanto vale hoje (R$)") }
        AvisoCampo { erro: Dados.erroValor(valorInv.texto) }
        Escolha { id: tipoInv; width: parent.width; opcoes: jan.tipos }
        Campo { id: notaInv; width: parent.width; dica: qsTr("Anotação (opcional, ex.: vence em 2029)") }
        onAceito: {
            if (!Dados.adicionar(nomeInv.texto, jan.tipos[tipoInv.atual], Dados.numero(valorInv.texto), notaInv.texto)) {
                jan.avisar(qsTr("Confira o nome e o valor.")); return
            }
            fechar()
            jan.avisar(qsTr("Anotado na carteira."))
            jan.ir("carteira")
        }
    }
    Dialogo {
        id: mudar
        property var item: null
        titulo: item ? item.nome : ""; texto: qsTr("Quanto vale hoje?"); confirmar: qsTr("Salvar")
        fecharAoAceitar: false
        podeConfirmar: !!novoValor.texto.trim() && !Dados.erroValor(novoValor.texto)
                       && (!provento.texto.trim() || (!Dados.erroValor(provento.texto) && Dados.numero(provento.texto) > 0))
        onAbertoChanged: if (aberto && item) { novoValor.texto = Dados.dinheiro(item.valor).replace("R$ ", ""); provento.texto = "" }
        Campo { id: novoValor; width: parent.width; dica: qsTr("Valor (R$)") }
        AvisoCampo { erro: Dados.erroValor(novoValor.texto) }
        // proventos: dividendos, juros sobre capital próprio, rendimentos de FII recebidos hoje
        Campo { id: provento; width: parent.width; dica: qsTr("Provento recebido hoje (R$, opcional)") }
        AvisoCampo { erro: provento.texto.trim() ? Dados.erroValor(provento.texto) : "" }
        onAceito: {
            if (!Dados.mudarValor(item.id, Dados.numero(novoValor.texto))) { jan.avisar(qsTr("Valor inválido.")); return }
            const p = provento.texto.trim() ? Dados.numero(provento.texto) : 0
            if (p > 0 && !Dados.registrarProvento(item.id, p)) { jan.avisar(qsTr("Provento inválido.")); return }
            fechar()
            jan.avisar(p > 0 ? qsTr("Valor e provento anotados.") : qsTr("Valor atualizado."))
        }
    }

    // ensaio: LAVYN_INVESTIMENTOS_PRINTS=pasta fotografa as páginas, as funções e os tamanhos, e sai
    readonly property string pastaFotos: Ponte.ambiente("LAVYN_INVESTIMENTOS_PRINTS")
    function tamanho(i) {
        if (i === 3) { jan.showNormal(); jan.width = 1920; jan.height = 1080; return }
        jan.showNormal()
        const t = [[jan.larguraNormal, jan.alturaNormal], [460, 720], [840, 640]][i]
        jan.width = t[0]; jan.height = t[1]
    }
    readonly property var passos: [
        ["01-indicadores", () => jan.ir("indicadores")],
        ["02-juros", () => jan.ir("simular")],
        ["03-comparar", () => jan.ir("comparar")],
        ["04-reserva", () => jan.ir("reserva")],
        ["05-carteira-vazia", () => jan.ir("carteira")],
        ["06-anotar", () => { anotar.abrir(); nomeInv.texto = qsTr("CDB do banco"); valorInv.texto = "8.500,00"; notaInv.texto = qsTr("vence em 2028") }],
        ["07-carteira", () => { anotar.aceito(); Dados.adicionar(qsTr("Tesouro Selic 2029"), qsTr("Tesouro Direto"), 12000, ""); Dados.adicionar(qsTr("Poupança da casa"), qsTr("Poupança"), 3200, "") }],
        ["08-indicadores-media", () => { jan.ir("indicadores"); jan.tamanho(2) }],
        ["09-indicadores-compacta", () => jan.tamanho(1)],
        ["09b-indicadores-compacta-fim", () => { rep.itemAt(0).item.contentY = rep.itemAt(0).item.contentHeight - rep.itemAt(0).item.height }],
        ["10-juros-compacta", () => jan.ir("simular")],
        ["11-comparar-compacta", () => jan.ir("comparar")],
        ["12-carteira-compacta", () => jan.ir("carteira")],
        ["13-reserva-media", () => { jan.ir("reserva"); jan.tamanho(2) }],
        ["14-indicadores-maximizada", () => { jan.ir("indicadores"); jan.tamanho(3) }],
        ["15-comparar-maximizada", () => jan.ir("comparar")],
        // o Avançado da barra de título: a curva mês a mês e o número anterior de cada indicador
        ["16-juros-avancado", () => { jan.tamanho(0); jan.avancado = true; jan.ir("simular"); rep.itemAt(1).item.contentY = 1e6; rep.itemAt(1).item.returnToBounds() }],
        ["17-indicadores-avancado", () => { jan.ir("indicadores"); rep.itemAt(0).item.contentY = 0 }]]
    Timer {
        property int passo: 0
        running: !!jan.pastaFotos && jan.visible
        interval: 2500; repeat: true
        onTriggered: {
            if (passo > 0) Ponte.foto(jan, jan.pastaFotos + "/" + jan.passos[passo - 1][0] + ".png")
            if (passo >= jan.passos.length) { Qt.quit(); return }
            jan.passos[passo][1]()
            passo++
        }
    }
}
