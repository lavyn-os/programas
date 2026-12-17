// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes
// A Calculadora do Lavyn: o visor (a conta e o resultado que já aparece enquanto se digita), as teclas grandes do
// Material 3 Expressive (redondas; ao apertar viram um quadrado de cantos suaves e voltam com mola), o modo
// científico, graus ou radianos e o histórico. Tudo também pelo teclado do computador.
Janela {
    id: jan
    nome: "Calculadora"
    larguraNormal: 1040
    alturaNormal: 720
    minimumWidth: 320; minimumHeight: 480
    property string conta: ""
    property bool fechada: false            // acabou de apertar "=": o próximo número começa outra conta
    property string erro: ""
    property string filtroFita: ""          // a pesquisa da barra de título procura nas contas da fita (08/12)
    readonly property var previa: Conta.calcular(conta)
    readonly property bool largo: width >= 600 + (fitaPainel.visible ? fitaPainel.width : 0)
    // as abas da opção B: Conta, Científica (a escolha fica guardada, como antes) e Converter
    property string modo: Conta.cientifica ? "cientifica" : "conta"
    function irModo(m) { modo = m; if (m !== "converter" && m !== "datas" && m !== "programador") Conta.cientifica = m === "cientifica" }
    readonly property var modos: [["conta", qsTr("Conta"), "lavyn-carteira-calculadora-symbolic"], ["cientifica", qsTr("Científica"), "accessories-dictionary-symbolic"],
                                  ["converter", qsTr("Converter"), "object-flip-horizontal-symbolic"],
                                  ["datas", qsTr("Datas"), "x-office-calendar-symbolic"],    // 10/12/2026: dias entre datas
                                  ["programador", qsTr("Programador"), "utilities-terminal-symbolic"]]    // 10/12/2026: bases
    // as abas ficam no título (depois do nome, como as do Bloco; o "Normal | Avançado" vai para a direita) enquanto
    // cabem; na janela média ou compacta descem para o alto da página (componente Abas), sem passar por cima de nada
    readonly property bool abasNoTitulo: width >= 820
    noTitulo: [
        Row {
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            visible: jan.abasNoTitulo
            spacing: 4
            Repeater {
                model: jan.modos
                Botao {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    tamanho: "pp"; tipo: jan.modo === modelData[0] ? "tonal" : "plano"
                    texto: modelData[1]; onClicado: jan.irModo(modelData[0])
                }
            }
        }
    ]
    component Abas: GrupoBotoes {
        visible: !jan.abasNoTitulo
        // bem estreita: só os símbolos (os nomes não cabem ao lado do botão da fita)
        opcoes: jan.modos.map(m => jan.width < 520 ? ["", m[2]] : [m[1]])
        controlado: true
        atual: Math.max(0, jan.modos.findIndex(m => m[0] === jan.modo))
        onEscolhido: (i) => jan.irModo(jan.modos[i][0])
    }

    function por(t) {
        erro = ""
        const op = "+−×÷^%²!".indexOf(t) >= 0
        if (fechada) { conta = op ? ultimo : ""; fechada = false }
        // duas operações seguidas ("2++3"): a nova troca a anterior; só o "−" depois de × ou ÷ fica (é o sinal: 2×−3)
        if ("+−×÷".indexOf(t) >= 0 && conta.length > 0 && "+−×÷".indexOf(conta.slice(-1)) >= 0
                && !(t === "−" && "×÷".indexOf(conta.slice(-1)) >= 0)) {
            conta = conta.slice(0, -1)
            if ("+−×÷".indexOf(conta.slice(-1)) >= 0) conta = conta.slice(0, -1)    // "2×−" e outra operação: some o sinal também
            if (!conta) return
        }
        conta += t
    }
    property string ultimo: ""              // o último resultado, pronto para continuar a conta
    // o resultado da tela de volta para conta: sem os pontos de milhar; "1,5 × 10¹⁸" vira "1,5×10^18"
    function paraConta(v) {
        const sobe = "⁰¹²³⁴⁵⁶⁷⁸⁹"
        let t = v.replace(/\./g, "")
        const k = t.indexOf(" × 10")
        if (k < 0) return t
        let ex = ""
        for (const c of t.slice(k + 5)) ex += c === "⁻" ? "−" : String(sobe.indexOf(c))
        return "(" + t.slice(0, k) + "×10^(" + ex + "))"
    }
    property string contaFeita: ""
    property string resultado: ""
    function apagar() { erro = ""; if (fechada) { conta = ultimo; fechada = false; return }
                        const fs = ["sen(", "cos(", "tan(", "ln(", "log(", "√("]
                        for (const f of fs) if (conta.endsWith(f)) { conta = conta.slice(0, -f.length); return }
                        conta = conta.slice(0, -1) }
    function limpar() { conta = ""; erro = ""; fechada = false }
    // ───────── memória (MC, MR, M+, M−): guarda um número enquanto a Calculadora estiver aberta ─────────
    property var memoria: null              // número ou null (vazia)
    function valorAtual() {                 // o resultado na tela: o do "=" ou a prévia da conta
        if (fechada) { const r = Conta.calcular(ultimo); return r.ok ? r.numero : null }
        const r = Conta.calcular(conta)
        return conta && r.ok ? r.numero : null
    }
    function memoriaSomar(sinal) {
        const v = valorAtual()
        if (v === null || v === undefined) { avisar(qsTr("Faça uma conta primeiro.")); return }
        memoria = (memoria || 0) + sinal * v
    }
    function memoriaLer() {
        if (memoria === null) return
        const t = paraConta(Conta.formatar(memoria))
        por(memoria < 0 ? "(" + t + ")" : t)
    }
    function igual() {
        if (!conta) return
        const r = Conta.calcular(conta)
        if (!r.ok) { erro = r.erro || qsTr("Conta inválida"); return }
        Conta.guardar(conta, r.valor)
        contaFeita = conta
        resultado = r.valor
        ultimo = paraConta(r.valor)
        conta = ""
        fechada = true
    }
    // ───────── teclado do computador ─────────
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => {
            const t = e.text
            if (e.matches(StandardKey.Copy)) { Conta.copiar(jan.fechada ? jan.resultado : jan.previa.ok ? jan.previa.valor : jan.conta); jan.avisar(qsTr("Resultado copiado")); }
            else if (e.matches(StandardKey.Paste)) jan.por(Conta.colado())
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || t === "=") jan.igual()
            else if (e.key === Qt.Key_Backspace) jan.apagar()
            else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Delete) jan.limpar()
            else if (/[0-9()%!^]/.test(t)) jan.por(t)
            else if (t === "," || t === ".") jan.por(",")
            else if (t === "+") jan.por("+")
            else if (t === "-") jan.por("−")
            else if (t === "*" || t === "x") jan.por("×")
            else if (t === "/") jan.por("÷")
            else return
            e.accepted = true
        }

        // a pesquisa no meio da barra de título: procura nas contas da fita (sem a fita ao lado, abre o histórico)
        PesquisaTitulo {
            dica: qsTr("Procurar no histórico")
            texto: jan.filtroFita
            onEditado: (t) => { jan.filtroFita = t; if (t && !fitaPainel.visible) hist.aberto = true }
        }

        // opção B (escolha do criador, 08/12): a fita de papel à esquerda (a conta inteira descendo, para copiar ou
        // salvar), o visor grande e as teclas à direita; as abas Conta, Científica e Converter ficam na barra de título
        Rectangle {
            id: fitaPainel
            // a científica tem 7 colunas de teclas: a fita só fica ao lado quando sobra largura para elas
            visible: jan.width >= (Conta.cientifica ? 1000 : 820) && jan.modo !== "converter" && jan.modo !== "datas" && jan.modo !== "programador"
            onVisibleChanged: if (visible) hist.aberto = false
            x: 8; y: 4; width: Math.min(380, Math.round(parent.width * 0.32)); height: parent.height - 12
            radius: 24; color: Kit.fundo
            clip: true
            Fita { anchors { fill: parent; margins: 16 } }
        }
        Rectangle {
        id: miolo
        visible: jan.modo !== "converter" && jan.modo !== "datas" && jan.modo !== "programador"
        anchors { top: parent.top; topMargin: 4; bottom: parent.bottom; bottomMargin: 8
                  left: fitaPainel.visible ? fitaPainel.right : parent.left; leftMargin: 8; right: parent.right; rightMargin: 8 }
        radius: 24; color: Kit.fundo
        clip: true
        // ───────── o alto: graus ou radianos (científica) e, sem a fita ao lado, o botão que abre a fita ─────────
        // 17/12: Flow, e não Row: na janela estreita o "Graus" descia para fora da borda; agora desce para a linha de baixo
        Flow {
            id: topo
            x: 16; y: 10; spacing: 8
            width: parent.width - 32 - (fitaBotao.visible ? fitaBotao.width + 8 : 0)
            Abas {}
            GrupoBotoes {
                visible: Conta.cientifica && (jan.abasNoTitulo || jan.width >= 600)
                opcoes: [[qsTr("Graus")], [qsTr("Rad")]]
                controlado: true
                atual: Conta.graus ? 0 : 1
                onEscolhido: (i) => Conta.graus = i === 0
            }
            // janela estreita: graus ou radianos num botão só (o grupo não cabe ao lado do histórico)
            Botao {
                visible: Conta.cientifica && !(jan.abasNoTitulo || jan.width >= 600)
                texto: Conta.graus ? qsTr("Graus") : qsTr("Rad"); tipo: "tonal"; dica: qsTr("Trocar entre graus e radianos")
                onClicado: Conta.graus = !Conta.graus
            }
        }
        Botao { id: fitaBotao; anchors { right: parent.right; rightMargin: 16; top: topo.top }
                visible: !fitaPainel.visible
                tipo: "icone"; icone: "document-open-recent-symbolic"; dica: qsTr("Fita (as contas feitas)"); alternar: true
                selecionado: hist.aberto; onClicado: hist.aberto = selecionado }

        // ───────── o visor ─────────
        Rectangle {
            id: visor
            anchors { left: parent.left; right: parent.right; top: topo.bottom; margins: 16; topMargin: 10 }
            height: Math.max(150, parent.height * 0.26)
            radius: Kit.raioCartao
            color: Kit.misturar(Kit.cartao, Tema.pri, Tema.escuro ? 0.06 : 0.04)
            Rectangle {                         // há um número guardado na memória
                anchors { left: parent.left; top: parent.top; margins: 16 }
                visible: jan.memoria !== null
                width: tMem.implicitWidth + 20; height: 26; radius: 13
                color: Tema.secCont
                Text {
                    id: tMem
                    anchors.centerIn: parent
                    text: qsTr("M = %1").arg(jan.memoria !== null ? Conta.formatar(jan.memoria) : "")
                    color: Tema.onSecCont; font.pixelSize: 12; font.weight: Font.DemiBold
                }
            }
            Text {
                id: tConta
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                horizontalAlignment: Text.AlignRight
                text: jan.fechada ? jan.contaFeita + " =" : (jan.conta || "0")
                color: jan.fechada ? Tema.sub : Tema.texto
                font.pixelSize: jan.fechada ? 24 : Math.max(26, Math.min(48, 48 * 14 / Math.max(14, jan.conta.length)))
                font.weight: Font.Light
                wrapMode: Text.WrapAnywhere; maximumLineCount: 3; elide: Text.ElideLeft
                Behavior on font.pixelSize { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            Text {
                id: tResultado
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 20 }
                horizontalAlignment: Text.AlignRight
                text: jan.erro ? jan.erro : jan.fechada ? jan.resultado
                    : (jan.previa.ok && jan.conta !== jan.previa.valor.replace(/\./g, "") ? "= " + jan.previa.valor : "")
                color: jan.erro ? Kit.erro : jan.fechada ? Tema.texto : Tema.sub
                font.pixelSize: jan.fechada ? 92 : jan.erro ? 16 : 28
                font.weight: jan.fechada ? Font.Normal : Font.Light
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
                elide: Text.ElideLeft
                Behavior on font.pixelSize { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: !jan.erro && !!parent.text
                            onClicked: { Conta.copiar(parent.text.replace(/^= /, "")); jan.avisar(qsTr("Resultado copiado")) } }
            }
        }

        Row {
            id: linhaMemoria
            // a memória (MC, MR, M+, M−) fica no Avançado
            visible: jan.avancado
            height: visible ? implicitHeight : 0
            // termina na mesma linha da última coluna de teclas (17/12: ficava encostada na borda, longe do teclado)
            x: teclado.x + linhaTeclas.x + linhaTeclas.width - width
            anchors { top: visor.bottom; topMargin: visible ? 8 : 0 }
            spacing: 10                                 // o mesmo das teclas: cada M fica em cima de uma coluna
            Repeater {
                model: [["MC", qsTr("Limpar a memória")], ["MR", qsTr("Usar o número da memória")],
                        ["M+", qsTr("Somar à memória")], ["M−", qsTr("Tirar da memória")]]
                Botao {
                    required property var modelData
                    required property int index
                    texto: modelData[0]; dica: modelData[1]; tipo: "plano"; tamanho: "pp"
                    width: teclado.lado
                    enabled: index >= 2 || jan.memoria !== null
                    onClicado: index === 0 ? jan.memoria = null : index === 1 ? jan.memoriaLer() : jan.memoriaSomar(index === 2 ? 1 : -1)
                }
            }
        }

        // ───────── as teclas ─────────
        Item {
            id: teclado
            anchors { left: parent.left; right: parent.right; top: linhaMemoria.bottom; bottom: parent.bottom; margins: 16; topMargin: 8 }
            readonly property var cient: [["sen", "sen("], ["cos", "cos("], ["tan", "tan("],
                                          ["ln", "ln("], ["log", "log("], ["√", "√("],
                                          ["π", "π"], ["e", "e"], ["xʸ", "^"],
                                          ["x²", "²"], ["n!", "!"], ["(", "("]]
            // Material 3 Expressive, sóbrio (uma cor de destaque): números em tonal, operações no contêiner da cor
            // principal (suave), C/( )/%/⌫ no tom neutro (neutro) e o = cheio
            readonly property var basico: [["C", "limpar", "neutro"], ["( )", "parenteses", "neutro"], ["%", "%", "neutro"], ["÷", "÷", "suave"],
                                           ["7", "7"], ["8", "8"], ["9", "9"], ["×", "×", "suave"],
                                           ["4", "4"], ["5", "5"], ["6", "6"], ["−", "−", "suave"],
                                           ["1", "1"], ["2", "2"], ["3", "3"], ["+", "+", "suave"],
                                           ["0", "0"], [",", ","], ["", "apagar", "neutro", "apagar"], ["=", "igual", "cheio"]]
            readonly property bool comCient: Conta.cientifica
            readonly property int colsC: comCient ? (jan.largo ? 3 : 0) : 0
            readonly property int cols: 4 + colsC
            readonly property bool cientEmCima: comCient && colsC === 0      // janela estreita: a científica fica em cima
            // em pixel inteiro: com fração o desenho sem placa cortava a beirada direita e a de baixo das teclas
            readonly property real lado: Math.floor(Math.min((width - (cols - 1) * 10) / cols,
                                                  (height - 4 * 10 - (cientEmCima ? 30 : 0)) / (5 + (cientEmCima ? 3 * 0.6 : 0))))
            readonly property var extras: [[")", ")"], ["1/x", "1÷"], ["Ans", "ans"]]
            function apertarCient(acao) { if (acao === "ans") jan.por(jan.ultimo); else apertar(acao) }
            function apertar(acao) {
                if (acao === "limpar") jan.limpar()
                else if (acao === "apagar") jan.apagar()
                else if (acao === "igual") jan.igual()
                else if (acao === "parenteses") {
                    const abertos = (jan.conta.match(/\(/g) || []).length - (jan.conta.match(/\)/g) || []).length
                    jan.por(abertos > 0 && /[0-9)π!²e]$/.test(jan.conta) ? ")" : "(")
                } else jan.por(acao)
            }
            Grid {
                id: cientCima
                visible: teclado.cientEmCima
                anchors { horizontalCenter: parent.horizontalCenter; bottom: linhaTeclas.top; bottomMargin: 10 }
                columns: 5; spacing: 10
                Repeater {
                    model: teclado.cientEmCima ? teclado.cient.concat(teclado.extras) : []
                    Tecla { required property var modelData; lado: teclado.lado; texto: modelData[0]; tipo: "plano"; menor: true
                            width: (4 * teclado.lado - 10) / 5; height: teclado.lado * 0.6
                            onApertada: teclado.apertarCient(modelData[1]) }
                }
            }
            Row {
                id: linhaTeclas
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: teclado.cientEmCima ? (cientCima.height + 10) / 2 : 0
                spacing: 10
                Grid {
                    visible: teclado.colsC > 0
                    columns: 3; spacing: 10
                    Repeater {
                        model: teclado.cient.slice(0, 12)
                        Tecla { required property var modelData; lado: teclado.lado; texto: modelData[0]; tipo: "plano"
                                onApertada: teclado.apertar(modelData[1]) }
                    }
                    Repeater {                       // ao lado das básicas as teclas têm o mesmo tamanho (linhas alinhadas); a 5ª linha: o fecha-parêntese, o inverso, o "Ans"
                        model: teclado.extras
                        Tecla { required property var modelData; lado: teclado.lado; texto: modelData[0]; tipo: "plano"
                                onApertada: teclado.apertarCient(modelData[1]) }
                    }
                }
                Grid {
                    columns: 4; spacing: 10
                    Repeater {
                        model: teclado.basico
                        Tecla { required property var modelData; lado: teclado.lado; texto: modelData[0]; tipo: modelData[2] || "tonal"
                                icone: modelData[3] || ""; nome: modelData[3] ? qsTr("Apagar") : modelData[0]
                                onApertada: teclado.apertar(modelData[1]) }
                    }
                }
            }
        }

        }
        // ───────── a fita na janela estreita (Side sheet sem véu escuro) ─────────
        MouseArea { anchors.fill: parent; enabled: hist.aberto; visible: hist.aberto; onClicked: hist.aberto = false }
        Rectangle {
            id: hist
            property bool aberto: false
            width: Math.min(380, parent.width - 32); height: parent.height - 16
            y: 8; x: aberto ? parent.width - width - 8 : parent.width + 8
            radius: 24; color: Kit.fundo
            border.width: 1; border.color: Kit.alfa(Tema.texto, Tema.escuro ? 0.14 : 0.08)
            visible: x < parent.width
            Behavior on x { enabled: Kit.molas && ((!Kit.redimensionando || Kit.adaptando)); SpringAnimation { spring: Kit.molaQt("padrao", false, false)[0]; damping: Kit.molaQt("padrao", false, false)[1]; epsilon: 0.25 } }
            MouseArea { anchors.fill: parent }
            Botao { anchors { right: parent.right; top: parent.top; margins: 10 } z: 2
                    tipo: "icone"; icone: "window-close-symbolic"; dica: qsTr("Fechar"); onClicado: hist.aberto = false }
            Fita { anchors { fill: parent; margins: 16; topMargin: 56 } onEscolhida: hist.aberto = false }
        }
        // ───────── Converter: unidades (Normal: as do dia a dia; Avançado: todas) ─────────
        Rectangle {
            anchors { fill: parent; topMargin: 4; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
            visible: jan.modo === "converter" || jan.modo === "datas" || jan.modo === "programador"
            radius: 24; color: Kit.fundo
            clip: true
            Converter { anchors.fill: parent; visible: jan.modo === "converter" }
            Datas { anchors.fill: parent; visible: jan.modo === "datas" }
            Programador { anchors.fill: parent; visible: jan.modo === "programador" }
        }
    }

    // Converter (aba da opção B): o valor (aceita conta: "1,5 × 3"), a unidade de origem e a de destino, o resultado
    // grande e o botão de inverter. Normal: comprimento, massa, temperatura e volume; Avançado: todas as grandezas.
    readonly property var grandezas: [
        { nome: qsTr("Comprimento"), un: [["m", qsTr("metros"), 1], ["km", qsTr("quilômetros"), 1000], ["cm", qsTr("centímetros"), 0.01], ["mm", qsTr("milímetros"), 0.001],
                                         ["mi", qsTr("milhas"), 1609.344], ["ft", qsTr("pés"), 0.3048], ["in", qsTr("polegadas"), 0.0254]] },
        { nome: qsTr("Massa"), un: [["kg", qsTr("quilos"), 1], ["g", qsTr("gramas"), 0.001], ["mg", qsTr("miligramas"), 1e-6], ["t", qsTr("toneladas"), 1000],
                                   ["lb", qsTr("libras"), 0.45359237], ["oz", qsTr("onças"), 0.028349523125]] },
        { nome: qsTr("Temperatura"), temp: true, un: [["°C", qsTr("graus Celsius")], ["°F", qsTr("graus Fahrenheit")], ["K", qsTr("kelvin")]] },
        { nome: qsTr("Volume"), un: [["L", qsTr("litros"), 1], ["mL", qsTr("mililitros"), 0.001], ["m³", qsTr("metros cúbicos"), 1000], ["gal", qsTr("galões (EUA)"), 3.785411784],
                                    ["xíc.", qsTr("xícaras"), 0.24], ["colh.", qsTr("colheres de sopa"), 0.015]] },
        { nome: qsTr("Área"), avancado: true, un: [["m²", qsTr("metros quadrados"), 1], ["km²", qsTr("quilômetros quadrados"), 1e6], ["ha", qsTr("hectares"), 1e4],
                                                   ["ft²", qsTr("pés quadrados"), 0.09290304], ["alq.", qsTr("alqueires paulistas"), 24200]] },
        { nome: qsTr("Velocidade"), avancado: true, un: [["km/h", qsTr("quilômetros por hora"), 1 / 3.6], ["m/s", qsTr("metros por segundo"), 1], ["mph", qsTr("milhas por hora"), 0.44704],
                                                         ["nós", qsTr("nós"), 0.514444]] },
        { nome: qsTr("Tempo"), avancado: true, un: [["s", qsTr("segundos"), 1], ["min", qsTr("minutos"), 60], ["h", qsTr("horas"), 3600], ["dia", qsTr("dias"), 86400],
                                                    ["sem.", qsTr("semanas"), 604800]] },
        { nome: qsTr("Dados"), avancado: true, un: [["B", qsTr("bytes"), 1], ["KB", qsTr("quilobytes"), 1024], ["MB", qsTr("megabytes"), 1048576], ["GB", qsTr("gigabytes"), 1073741824],
                                                    ["TB", qsTr("terabytes"), 1099511627776]] }]
    function converter(v, g, de, para) {
        if (!g.temp) return v * g.un[de][2] / g.un[para][2]
        const c = de === 0 ? v : de === 1 ? (v - 32) * 5 / 9 : v - 273.15
        return para === 0 ? c : para === 1 ? c * 9 / 5 + 32 : c + 273.15
    }
    component Converter: Rolagem {
        id: cv
        readonly property var lista: jan.grandezas.filter(g => jan.avancado || !g.avancado)
        property int g: 0
        readonly property var gr: lista[Math.min(g, lista.length - 1)]
        property int de: 0
        property int para: 1
        onGrChanged: { de = 0; para = 1; eDe.atual = 0; ePara.atual = 1 }
        readonly property var lido: Conta.calcular(entrada.texto || "0")
        readonly property string resultado: lido.ok ? Conta.formatar(jan.converter(lido.numero, gr, de, para)) : ""
        Abas {}
        CabecalhoPagina { programa: qsTr("Calculadora"); titulo: qsTr("Converter"); sub: qsTr("Medidas do dia a dia. No Avançado: área, velocidade, tempo e dados.") }
        Flow {
            width: parent.width; spacing: 8
            Repeater {
                model: cv.lista
                Botao { required property var modelData; required property int index
                        readonly property var catCor: Kit.apoio(index, null)
                        tipo: cv.g === index ? "tonal" : "plano"; texto: modelData.nome
                        corFundo: cv.g === index ? catCor.fundo : Kit.cartao
                        corTexto: cv.g === index ? catCor.tinta : Tema.texto
                        onClicado: cv.g = index }
            }
        }
        Rectangle {
            width: parent.width; height: colCv.implicitHeight + 48; radius: Kit.raioCartao; color: Kit.cartao
            Column {
                id: colCv
                x: 24; y: 24; width: parent.width - 48; spacing: 14
                Flow {
                    width: parent.width; spacing: 10
                    Campo { id: entrada; width: Math.min(260, parent.width); tamLetra: 24; texto: "1"; dica: qsTr("Valor (aceita conta)") }
                    Escolha { id: eDe; opcoes: cv.gr.un.map(u => u[1]); atual: cv.de; onEscolhido: (i) => cv.de = i }
                    Botao { tipo: "icone"; icone: "object-flip-horizontal-symbolic"; dica: qsTr("Inverter")
                            onClicado: { const a = cv.de; cv.de = cv.para; cv.para = a; eDe.atual = cv.de; ePara.atual = cv.para } }
                    Escolha { id: ePara; opcoes: cv.gr.un.map(u => u[1]); atual: cv.para; onEscolhido: (i) => cv.para = i }
                }
                Text { width: parent.width; text: cv.resultado ? cv.resultado + " " + cv.gr.un[cv.para][0] : qsTr("Valor inválido")
                       color: cv.resultado ? Tema.texto : Kit.erro; font.pixelSize: cv.resultado ? 64 : 18; font.weight: Font.Light
                       fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; height: 80; verticalAlignment: Text.AlignVCenter }
                Text { width: parent.width; visible: !!cv.resultado; color: Tema.sub; font.pixelSize: 14
                       text: (cv.lido.ok ? Conta.formatar(cv.lido.numero) : "") + " " + cv.gr.un[cv.de][0] + " = " + cv.resultado + " " + cv.gr.un[cv.para][0] }
                Botao { texto: qsTr("Copiar o resultado"); icone: "edit-copy-symbolic"; tipo: "tonal"; tamanho: "pp"; visible: !!cv.resultado
                        onClicado: { Conta.copiar(cv.resultado); jan.avisar(qsTr("Resultado copiado")) } }
            }
        }
    }

    // Datas (10/12/2026, o "cálculo de datas" da Calculadora do Windows): "Entre datas" mostra quantos dias há de uma
    // data a outra; "Somar dias" diz que dia cai depois (ou antes, com número negativo) de N dias. Datas no jeito
    // brasileiro (dd/mm/aaaa); a conta é feita ao meio-dia em UTC para o horário de verão não roubar um dia.
    function lerData(t) {
        const m = (t || "").trim().match(/^(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{2,4})$/)
        if (!m) return null
        let a = parseInt(m[3]); if (a < 100) a += 2000
        const d = new Date(Date.UTC(a, parseInt(m[2]) - 1, parseInt(m[1]), 12))
        return d.getUTCDate() === parseInt(m[1]) && d.getUTCMonth() === parseInt(m[2]) - 1 ? d : null
    }
    function hojeTexto(soma) {
        const h = new Date(); const d = new Date(Date.UTC(h.getFullYear(), h.getMonth(), h.getDate() + (soma || 0), 12))
        return jan.dataTexto(d)
    }
    function dataTexto(d) { return ("0" + d.getUTCDate()).slice(-2) + "/" + ("0" + (d.getUTCMonth() + 1)).slice(-2) + "/" + d.getUTCFullYear() }
    readonly property var diasSemana: [qsTr("domingo"), qsTr("segunda-feira"), qsTr("terça-feira"), qsTr("quarta-feira"), qsTr("quinta-feira"), qsTr("sexta-feira"), qsTr("sábado")]
    component Datas: Rolagem {
        id: dt
        property int tipo: 0                     // 0 entre datas, 1 somar dias
        readonly property var d1: jan.lerData(c1.texto)
        readonly property var d2: jan.lerData(c2.texto)
        readonly property var nDias: Conta.calcular(cDias.texto || "0")
        readonly property string resultado: {
            if (tipo === 0) {
                if (!d1 || !d2) return ""
                const n = Math.round((d2 - d1) / 86400000)
                return Math.abs(n) === 1 ? qsTr("1 dia") : qsTr("%1 dias").arg(Conta.formatar(Math.abs(n)))
            }
            if (!d1 || !nDias.ok) return ""
            const r = new Date(d1.getTime() + Math.round(nDias.numero) * 86400000)
            return jan.dataTexto(r)
        }
        readonly property string detalhe: {
            if (!resultado) return ""
            if (tipo === 0) {
                const n = Math.round((d2 - d1) / 86400000), s = Math.floor(Math.abs(n) / 7), r = Math.abs(n) % 7
                return s > 0 ? qsTr("%1 semanas e %2 dias").arg(s).arg(r) : ""
            }
            const r = new Date(d1.getTime() + Math.round(nDias.numero) * 86400000)
            return jan.diasSemana[r.getUTCDay()]
        }
        Abas {}
        CabecalhoPagina { programa: qsTr("Calculadora"); titulo: qsTr("Datas"); sub: qsTr("Quantos dias entre duas datas, ou que dia cai daqui a alguns dias.") }
        GrupoBotoes {
            opcoes: [[qsTr("Entre datas")], [qsTr("Somar dias")]]
            controlado: true; atual: dt.tipo
            onEscolhido: (i) => dt.tipo = i
        }
        Rectangle {
            width: parent.width; height: colDt.implicitHeight + 48; radius: Kit.raioCartao; color: Kit.cartao
            Column {
                id: colDt
                x: 24; y: 24; width: parent.width - 48; spacing: 14
                Flow {
                    width: parent.width; spacing: 10
                    Campo { id: c1; width: Math.min(200, parent.width); tamLetra: 20; texto: jan.hojeTexto(0); dica: qsTr("De (dd/mm/aaaa)") }
                    Campo { id: c2; visible: dt.tipo === 0; width: Math.min(200, parent.width); tamLetra: 20; texto: jan.hojeTexto(30); dica: qsTr("Até (dd/mm/aaaa)") }
                    Campo { id: cDias; visible: dt.tipo === 1; width: Math.min(200, parent.width); tamLetra: 20; texto: "30"; dica: qsTr("Dias (use − para voltar)") }
                }
                Text { width: parent.width; text: dt.resultado || qsTr("Data inválida: use dd/mm/aaaa")
                       color: dt.resultado ? Tema.texto : Kit.erro; font.pixelSize: dt.resultado ? 64 : 18; font.weight: Font.Light
                       fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24; height: 80; verticalAlignment: Text.AlignVCenter }
                Text { width: parent.width; visible: !!dt.detalhe; color: Tema.sub; font.pixelSize: 14; text: dt.detalhe }
                Botao { texto: qsTr("Copiar o resultado"); icone: "edit-copy-symbolic"; tipo: "tonal"; tamanho: "pp"; visible: !!dt.resultado
                        onClicado: { Conta.copiar(dt.resultado); jan.avisar(qsTr("Resultado copiado")) } }
            }
        }
    }

    // Programador (10/12/2026, o modo da Calculadora do Windows): dois números na base escolhida, uma operação
    // (soma, conta, E/OU/OU exclusivo, deslocar) e o resultado nas quatro bases. Números inteiros; as operações de
    // bits usam 32 bits (como o "DWORD" do Windows), as de conta vão até 2^53.
    readonly property var bases: [[10, qsTr("Decimal"), "DEC"], [16, qsTr("Hexadecimal"), "HEX"], [8, qsTr("Octal"), "OCT"], [2, qsTr("Binário"), "BIN"]]
    function lerInteiro(t, base) {
        const s = (t || "").trim().replace(/[\s._]/g, "").toUpperCase()
        if (!s) return 0
        const neg = s[0] === "-" || s[0] === "−"
        const d = neg ? s.slice(1) : s
        const ok = { 2: /^[01]+$/, 8: /^[0-7]+$/, 10: /^[0-9]+$/, 16: /^[0-9A-F]+$/ }[base]
        if (!d || !ok.test(d)) return null
        const v = parseInt(d, base)
        return Number.isSafeInteger(v) ? (neg ? -v : v) : null
    }
    function emBase(v, base) {
        if (v === null || !Number.isFinite(v)) return ""
        if (base === 10) return Conta.formatar(v)
        const neg = v < 0
        // negativo em hexa/octal/binário: complemento de dois em 32 bits, como o Windows
        let s = (neg && v >= -2147483648 ? (v >>> 0) : Math.abs(v)).toString(base).toUpperCase()
        if (base === 2) s = s.replace(/\B(?=(\d{4})+(?!\d))/g, " ")
        return s
    }
    readonly property var operacoesProg: [["+", "+"], ["−", "-"], ["×", "*"], ["÷", "/"], ["E", "and"], ["OU", "or"],
                                          ["OU exc.", "xor"], ["NÃO", "not"], ["<<", "shl"], [">>", "shr"], ["resto", "mod"]]
    function operar(a, b, op) {
        if (a === null || (op !== "not" && b === null)) return null
        switch (op) {
        case "+": return a + b
        case "-": return a - b
        case "*": return a * b
        case "/": return b === 0 ? null : Math.trunc(a / b)
        case "mod": return b === 0 ? null : a % b
        case "and": return (a & b)
        case "or": return (a | b)
        case "xor": return (a ^ b)
        case "not": return ~a
        case "shl": return (b < 0 || b > 31) ? null : (a << b)
        case "shr": return (b < 0 || b > 31) ? null : (a >> b)
        }
        return null
    }
    component Programador: Rolagem {
        id: pg
        property int base: 0                        // índice em jan.bases
        property int op: 0
        readonly property int b: jan.bases[base][0]
        readonly property string chaveOp: jan.operacoesProg[op][1]
        readonly property var va: jan.lerInteiro(cA.texto, b)
        readonly property var vb: jan.lerInteiro(cB.texto, b)
        readonly property var res: { const r = jan.operar(va, vb, chaveOp); return r === null || !Number.isSafeInteger(r) ? null : r }
        onBChanged: { cA.texto = ""; cB.texto = "" }
        Abas {}
        CabecalhoPagina { programa: qsTr("Calculadora"); titulo: qsTr("Programador"); sub: qsTr("Números em decimal, hexadecimal, octal e binário, e as operações de bits.") }
        GrupoBotoes {
            opcoes: jan.bases.map(x => [jan.width < 640 ? x[2] : x[1]])
            controlado: true; atual: pg.base
            onEscolhido: (i) => pg.base = i
        }
        Rectangle {
            width: parent.width; height: colPg.implicitHeight + 48; radius: Kit.raioCartao; color: Kit.cartao
            Column {
                id: colPg
                x: 24; y: 24; width: parent.width - 48; spacing: 14
                Flow {
                    width: parent.width; spacing: 10
                    Campo { id: cA; width: Math.min(240, parent.width); tamLetra: 20; texto: ""; dica: qsTr("Primeiro número (%1)").arg(jan.bases[pg.base][2]) }
                    Campo { id: cB; visible: pg.chaveOp !== "not"; width: Math.min(240, parent.width); tamLetra: 20; texto: ""
                            dica: pg.chaveOp === "shl" || pg.chaveOp === "shr" ? qsTr("Quantas casas (%1)").arg(jan.bases[pg.base][2]) : qsTr("Segundo número (%1)").arg(jan.bases[pg.base][2]) }
                }
                Flow {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: jan.operacoesProg
                        Botao { required property var modelData; required property int index
                                tamanho: "pp"; tipo: pg.op === index ? "tonal" : "plano"; texto: modelData[0]; onClicado: pg.op = index }
                    }
                }
                Text { width: parent.width; text: pg.res !== null ? jan.emBase(pg.res, pg.b) : qsTr("Número inválido para esta base")
                       color: pg.res !== null ? Tema.texto : Kit.erro; font.pixelSize: pg.res !== null ? 56 : 18; font.weight: Font.Light
                       fontSizeMode: Text.HorizontalFit; minimumPixelSize: 20; height: 72; verticalAlignment: Text.AlignVCenter }
                Repeater {
                    model: jan.bases
                    Row {
                        required property var modelData
                        required property int index
                        readonly property var baseCor: Kit.apoio(index, null)
                        width: colPg.width; spacing: 12; visible: pg.res !== null
                        readonly property string valor: jan.emBase(pg.res, modelData[0])
                        Text { width: 48; text: modelData[2]; color: parent.baseCor.tinta; font.pixelSize: 14; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                        Text { width: parent.width - 48 - 12 - 44; text: parent.valor; color: Tema.texto; font.pixelSize: 16; font.family: "monospace"
                               elide: Text.ElideLeft; anchors.verticalCenter: parent.verticalCenter }
                        Botao { tipo: "icone"; icone: "edit-copy-symbolic"; dica: qsTr("Copiar")
                                onClicado: { Conta.copiar(parent.valor); jan.avisar(qsTr("Copiado")) } }
                    }
                }
            }
        }
    }

    // a fita de papel: as contas de cima para baixo (a mais nova embaixo), cada uma com o "=" e um traço; ao chegar
    // uma conta nova o papel desce (uma vez). Vazia: a tela vazia do molde com a calculadora realista.
    component Fita: Item {
        id: fita
        signal escolhida()
        readonly property var contas: Conta.historico.slice().reverse().filter(c => !jan.filtroFita.trim()
                                      || (c.conta + " " + c.valor).toLowerCase().indexOf(jan.filtroFita.trim().toLowerCase()) >= 0)
        function texto() { return contas.map(c => c.conta + "\n= " + c.valor).join("\n\n") }
        property real desce: 0
        Connections { target: Conta; function onHistoricoMudou() { if (Tema.animar) { fita.desce = -40; volta.restart() } } }
        NumberAnimation { id: volta; target: fita; property: "desce"; to: 0; duration: 420; easing.type: Easing.OutCubic }
        Vazio {
            anchors.centerIn: parent; width: parent.width
            visible: !fita.contas.length; compacto: true
            objeto: "arte/calculadora-folha.png"; quadros: 32; cor: "azul"
            titulo: jan.filtroFita ? qsTr("Nenhuma conta com isso") : qsTr("Nenhuma conta ainda")
            texto: jan.filtroFita ? qsTr("Tente outro número ou apague a pesquisa.") : qsTr("As contas feitas descem aqui na fita. Toque numa para continuar.")
        }
        Flickable {
            id: rolarFita
            visible: fita.contas.length > 0
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: botoesFita.top; bottomMargin: 12 }
            clip: true; contentHeight: papel.height; boundsBehavior: Flickable.StopAtBounds
            contentY: Math.max(0, contentHeight - height)
            Rectangle {
                id: papel
                // 09/12/2026: o papel só do tamanho das contas, encostado embaixo (antes ia até o alto, metade vazia)
                width: rolarFita.width; height: linhas.implicitHeight + 48
                y: Math.max(0, rolarFita.height - height) + fita.desce
                radius: 14
                // papel é papel: claro nos dois temas
                color: Tema.escuro ? "#F1EAD6" : "#FFFDF6"
                Column {
                    id: linhas
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 24 }
                    spacing: 2
                    Repeater {
                        model: fita.contas
                        Column {
                            id: lin
                            required property var modelData
                            required property int index
                            width: linhas.width; spacing: 5
                            Text { width: parent.width; horizontalAlignment: Text.AlignRight; text: lin.modelData.conta
                                   color: "#3A3426"; font.family: "monospace"; font.pixelSize: 17; wrapMode: Text.WrapAnywhere }
                            Rectangle { anchors.right: parent.right; width: Math.min(parent.width, 140); height: 1.5; color: "#3A3426"; opacity: 0.7 }
                            Text { width: parent.width; horizontalAlignment: Text.AlignRight; text: lin.modelData.valor + " ="
                                   color: "#3A3426"; font.family: "monospace"; font.pixelSize: 19; font.weight: Font.DemiBold; wrapMode: Text.WrapAnywhere }
                            Item { width: 1; height: 14 }
                            TapHandler { onTapped: { jan.conta = lin.modelData.conta; jan.fechada = false; jan.erro = ""; fita.escolhida() } }
                            TapHandler { acceptedButtons: Qt.RightButton
                                         onTapped: (pt) => { ctxFita.itemAtual = lin.modelData; ctxFita.abrirEm(lin, pt.position.x, pt.position.y) } }
                        }
                    }
                }
            }
        }
        MenuContexto {
            id: ctxFita
            property var itemAtual: null
            opcoes: [
                { icone: "edit-copy-symbolic", texto: qsTr("Copiar resultado"), chave: "res" },
                { icone: "edit-copy-symbolic", texto: qsTr("Copiar conta"), chave: "conta" },
                { icone: "edit-redo-symbolic", texto: qsTr("Usar na calculadora"), chave: "usar" }
            ]
            onEscolhido: (c) => {
                if (!itemAtual) return
                if (c === "res") { Conta.copiar(itemAtual.valor); jan.avisar(qsTr("Resultado copiado")) }
                else if (c === "conta") { Conta.copiar(itemAtual.conta); jan.avisar(qsTr("Conta copiada")) }
                else if (c === "usar") { jan.conta = itemAtual.conta; jan.fechada = false; jan.erro = ""; fita.escolhida() }
            }
        }
        Flow {
            id: botoesFita
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            spacing: 8
            visible: fita.contas.length > 0
            Botao { texto: qsTr("Copiar fita"); icone: "edit-copy-symbolic"; tipo: "tonal"; tamanho: "pp"
                    onClicado: { Conta.copiar(fita.texto()); jan.avisar(qsTr("Fita copiada")) } }
            Botao { texto: qsTr("Salvar"); icone: "document-save-symbolic"; tipo: "tonal"; tamanho: "pp"
                    onClicado: { const c = Conta.salvarFita(fita.texto())
                                 jan.avisar(c ? qsTr("Fita salva em %1").arg(c) : qsTr("Não deu para salvar a fita."), 5) } }
            Botao { texto: qsTr("Apagar tudo"); icone: "user-trash-symbolic"; tipo: "plano"; tamanho: "pp"; onClicado: Conta.limparHistorico() }
        }
    }

    // uma tecla (Material 3 Expressive): redonda; ao apertar vira um quadrado de cantos suaves, encolhe e volta com
    // mola (rebote) só na tecla principal (=); as outras com curva suave (02/12: mola só no principal). As teclas são a peça principal da Calculadora. Cores por papel: tonal (números), suave (operações),
    // neutro (C, ( ), %, ⌫), cheio (=).
    component Tecla: Item {
        id: t
        property string texto
        property string icone
        property string nome: texto
        property string tipo: "tonal"
        property real lado: 64
        property bool menor: false
        signal apertada()
        width: lado; height: lado * (menor ? 0.82 : 1)
        readonly property color corFundo: tipo === "cheio" ? Tema.pri : tipo === "suave" ? Tema.cont : tipo === "neutro" ? Tema.contMaisAlto
                                        : tipo === "plano" ? Kit.alfa(Tema.texto, 0.05) : Tema.secCont
        readonly property color corTexto: tipo === "cheio" ? Tema.onPri : tipo === "suave" ? Tema.onCont : tipo === "neutro" ? Tema.texto
                                        : tipo === "plano" ? Tema.texto : Tema.onSecCont
        Rectangle {
            id: f
            anchors.fill: parent
            radius: area.pressed ? Kit.raioApertado(height) : height / 2
            color: t.corFundo
            Behavior on radius { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.25 } }
        }
        scale: area.pressed ? 0.93 : 1
        Behavior on scale { enabled: Kit.molas; SpringAnimation { spring: Kit.molaQt("rapida")[0]; damping: Kit.molaQt("rapida")[1]; epsilon: 0.002 } }
        Toque { id: toque; raio: f.radius; apertado: area.pressed; dentro: area.containsMouse }
        // a tecla de apagar: o símbolo "backspace" do Material Symbols (o tema ainda não tem um próprio), desenhado aqui
        Item {
            id: ic
            visible: t.icone === "apagar"
            anchors.centerIn: parent
            width: Math.round(t.height * 0.44); height: width
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                transform: Translate { y: ic.height }
                ShapePath {
                    strokeColor: "transparent"; fillColor: t.corTexto
                    scale: Qt.size(ic.width / 960, ic.height / 960)
                    PathSvg { path: "M360-200q-20 0-37.5-9T294-234L120-480l174-246q11-16 28.5-25t37.5-9h400q33 0 56.5 23.5T840-680v400q0 33-23.5 56.5T760-200H360Zm400-80v-400 400Zm-400 0h400v-400H360L218-480l142 200Zm96-40 104-104 104 104 56-56-104-104 104-104-56-56-104 104-104-104-56 56 104 104-104 104 56 56Z" }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: t.texto
            color: t.corTexto
            font.pixelSize: Math.max(13, Math.round(t.height * (t.menor ? 0.30 : t.tipo === "suave" || t.tipo === "cheio" ? 0.40 : 0.36)))
            font.weight: t.tipo === "plano" ? Font.Normal : Font.Medium
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => toque.onde = Qt.point(m.x, m.y); onClicked: t.apertada() }
        Accessible.role: Accessible.Button; Accessible.name: nome
    }

    // ensaio: LAVYN_CALCULADORA_PRINTS=pasta fotografa (básica, conta, científica, histórico) e sai
    readonly property string pastaFotos: Ponte.ambiente("LAVYN_CALCULADORA_PRINTS")
    // revisão dos tamanhos (02/12): os tamanhos da setinha do título (0 Normal, 1 Compacta, 2 Média, 3 Maximizada),
    // como a Janela da base faz; compacta → média → normal → maximizada → normal → média → compacta, uma foto em cada
    function tamanho(i) {
        // sem tela de verdade (offscreen) a "tela" tem 800 × 600 e a maximizada fica presa nela: nas fotos, a
        // maximizada é uma janela de 1920 × 1080 (o tamanho de uma tela Full HD)
        if (i === 3) { jan.showNormal(); jan.width = 1920; jan.height = 1080; return }
        jan.showNormal()
        const t = [[jan.larguraNormal, jan.alturaNormal], [460, 720], [840, 640]][i]
        jan.width = t[0]; jan.height = t[1]
    }
    function passosTamanhos(prefixo, antes) {
        return [["compacta", 1], ["media", 2], ["normal", 0], ["maximizada", 3], ["normal", 0], ["media", 2], ["compacta", 1]]
            .map((c, k) => [prefixo + "-" + (k + 1) + "-" + c[0], () => { if (k === 0 && antes) antes(); jan.tamanho(c[1]) }])
    }
    Timer {
        property int passo: 0
        readonly property var roteiro: [["01-basica", () => { jan.conta = "1.250,5 × 3 + 10%" }],
            ["02-resultado", () => jan.igual()],
            ["03-cientifica", () => { jan.irModo("cientifica"); jan.limpar(); jan.conta = "sen(30) + √(16) × 2²" }],
            ["04-historico", () => { jan.width = 460; hist.aberto = true }],
            ["05-basica-larga", () => { hist.aberto = false; jan.tamanho(0); jan.irModo("conta"); jan.avancado = true; jan.limpar(); jan.conta = "12 × 7" }],
            ["06-historico-vazio", () => { jan.avancado = false; jan.width = 460; Conta.limparHistorico(); hist.aberto = true }],
            ["06b-converter", () => { hist.aberto = false; jan.tamanho(0); jan.irModo("converter") }],
            ["06c-converter-avancado", () => { jan.avancado = true }],
            // continuar a conta de um resultado grande (10²⁰ + 1) e o "2" depois de "=" com ²
            ["07-continuar", () => { jan.avancado = false; jan.irModo("conta"); jan.limpar(); jan.conta = "10^20"; jan.igual(); jan.por("×"); jan.por("2") }],
            ["08-ao-quadrado", () => { jan.igual(); jan.por("²"); jan.igual() }],
            ["09-cientifica-estreita", () => { jan.irModo("cientifica"); jan.width = 400; jan.limpar(); jan.conta = "ln(e) + 3!" }],
            ["09b-converter-estreita", () => { jan.irModo("converter") }],
            ["10-erro", () => { jan.irModo("cientifica"); jan.conta = "1 ÷ 0"; jan.igual() }],
            ["11-datas", () => { jan.tamanho(0); jan.irModo("datas") }],
            ["12-datas-estreita", () => { jan.width = 400 }]]
            .concat(jan.passosTamanhos("20-basica", () => { jan.irModo("conta"); jan.limpar(); jan.conta = "1.250,5 × 3 + 10%" }),
                    jan.passosTamanhos("30-cientifica", () => { jan.irModo("cientifica"); jan.limpar(); jan.conta = "sen(30) + √(16) × 2²" }),
                    [["40-historico-maximizada", () => { jan.igual(); hist.aberto = true; jan.tamanho(3) }],
                     ["41-historico-compacta", () => jan.tamanho(1)], ["42-historico-normal", () => jan.tamanho(0)]])
        running: !!jan.pastaFotos && jan.visible
        interval: 1500; repeat: true
        onTriggered: {
            if (passo > 0) Ponte.foto(jan, jan.pastaFotos + "/" + roteiro[passo - 1][0] + ".png")
            if (passo >= roteiro.length) { jan.irModo("conta"); Qt.quit(); return }
            roteiro[passo][1]()
            passo++
        }
    }
}
