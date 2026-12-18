// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick
// As cores e medidas dos programas (as do kit Lume, lume_kit.py, com o Tema da barra):
// fundo = surface (Tema.barra), lateral = surface_container (Tema.cartao), solido, claro, tonal, cont…
QtObject {
    function misturar(a: color, b: color, t: real): color { return Qt.rgba(a.r * (1 - t) + b.r * t, a.g * (1 - t) + b.g * t, a.b * (1 - t) + b.b * t, 1) }
    function alfa(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }
    // Moderno (c): o fundo e a lateral tingidos pela cor do papel de parede; o escolhido na cor forte (criador, 08/12:
    // "o moderno não vi muita mudança… de mais modernidade e cores e vidro")
    readonly property bool moderno: Tema.interface === "c"
    readonly property color fundo: Tema.escuro ? "#0E0F12" : Tema.barra   // escuro grafite profundo e neutro (ref. 04 do criador, 13/12)
    readonly property color lateral: Tema.escuro ? (moderno ? misturar("#15171B", Tema.cont, 0.22) : "#15171B") : moderno ? misturar(Tema.cartao, Tema.cont, 0.40) : Tema.cartao
    readonly property color escolhidoFundo: moderno ? Tema.pri : Tema.secCont
    readonly property color escolhidoTinta: moderno ? Tema.onPri : Tema.onSecCont
    // janelas dos programas SEM vidro e sem transparência (criador, 07/12/2026 à noite: "volte a parte que fica sem os
    // efeitos… tava tudo muito rápido"; barra e menus da barra continuam com vidro). O título próprio, os cantos e a
    // adaptação ao tamanho ficam. LAVYN_JANELA_VIDRO=1 liga de novo, para teste.
    // estilo Moderno (c) liga o vidro nas janelas (se o PC aguenta: Tema.comVidro); Compacto (a) nunca tem vidro
    // vidro só no Shell (criador, 09/12/2026: "melhor deixar isso só na shell e nos apps só usar sombra"): janelas sólidas
    readonly property bool vidro: false
    // Interface 3 "Diário" (09/12, referência do Diário do iPad): janela num cinza bem leve, a lateral vira um
    // cartão claro solto com os ícones em círculos coloridos, e o título some no fundo.
    // Interface 5 "Expressivo" (09/12, M3 Expressive): medidas do Moderno (mais redondo e maior), janela num tom
    // claro da cor principal e o título no mesmo tom.
    readonly property bool expressivo: Tema.expressivo
    // o desfoque da barra de título (09/12): só no Expressivo e se o PC aguenta (Tema.comVidro)
    // 09/12/2026 à noite (criador): vidro fosco SÓ na barra de título (a nossa, não a do KDE); janela e lateral sólidas
    // 10/12/2026: o vidro do KWin saiu dos programas (vale a Mica da Janela); LAVYN_VIDRO_KWIN=1 volta o antigo
    readonly property bool vidroTitulo: Tema.comVidro && Ponte.ambiente("LAVYN_VIDRO_KWIN") === "1"
    readonly property color moldura: cinzaEscuro ? lateral : expressivo ? Tema.cartao : vidro ? alfa(lateral, Tema.escuro ? 0.70 : 0.76) : lateral
    // 11/12 (criador: "e na barra também na mesma tonalidade"): o título no mesmo tom da lateral
    readonly property color titulo: lateral
    readonly property color tituloParado: lateral
    readonly property color dialogo: Tema.escuro ? Tema.claro : Tema.solido
    readonly property color trilho: alfa(Tema.texto, Tema.escuro ? 0.20 : 0.18)
    // a Iryn tem o lilás dela (lavyn_ui.cores_iryn)
    readonly property color irynFundo: Tema.escuro ? "#2E2546" : "#E8DEFF"
    readonly property color irynTexto: Tema.escuro ? "#E8DEFF" : "#1D1535"
    readonly property color irynBotao: Tema.escuro ? "#CFBCFF" : "#6E56A9"
    readonly property color irynBotaoTexto: Tema.escuro ? "#381E72" : "#FFFFFF"
    // ───── Material 3 Expressive (docs/lavyn-2.0/diretrizes-googlebook-m3-expressive.md) ─────
    // molas de verdade (SpringAnimation): as espaciais com rebote; cor e opacidade sem mola
    readonly property real mola: 4.2               // rigidez das molas espaciais (posição, tamanho, forma)
    readonly property real amortecer: 0.28         // pouco amortecimento = rebote expressivo
    readonly property real molaRapida: 6.5         // apertar, pequenos estados
    readonly property real amortecerRapido: 0.42
    // ───── esquema EXPRESSIVO oficial do M3 (Compose MotionScheme.expressive(), 10/12/2026) ─────
    // Compose:  espacial rápida  damping 0.6 / stiffness 800  (botões, interruptor, chips, campos)
    //           espacial padrão  damping 0.8 / stiffness 380  (menus, painéis, cartões, abas, páginas)
    //           espacial lenta   damping 0.8 / stiffness 200  (telas inteiras, cartão vira tela)
    //           efeito (cor/opacidade) damping 1.0 (sem quique): rápida 3800 / padrão 1600 / lenta 800
    // QML SpringAnimation: spring ∝ √stiffness (a "padrão" 380 → 4.2, o valor que já estava aprovado);
    // damping do QML ≈ dampingRatio × 0.5 (0.6 → 0.30, 0.8 → 0.40)
    readonly property real molaEspRapida: 6.1      // √800 / √380 × 4.2
    readonly property real amortEspRapida: 0.30
    readonly property real molaEspPadrao: 4.2
    readonly property real amortEspPadrao: 0.40
    readonly property real molaEspLenta: 3.0       // √200 / √380 × 4.2
    readonly property real amortEspLenta: 0.40
    // o mesmo esquema em duração + curva (para NumberAnimation, Behavior com fim exato e transições de página):
    // tokens CSS do M3 Expressive: spatial fast 350 ms (0.42,1.67,0.21,0.90), default 500 ms (0.38,1.21,0.22,1.00),
    // slow 650 ms (0.39,1.29,0.35,0.98); effects fast 150 / default 200 / slow 300 ms (0.31,0.94,0.34,1.00)
    readonly property int tEspRapida: molas ? (animacoes === "reduzidas" ? 200 : 350) : 0
    readonly property int tEspPadrao: molas ? (animacoes === "reduzidas" ? 250 : 500) : 0
    readonly property int tEspLenta: molas ? (animacoes === "reduzidas" ? 300 : 650) : 0
    readonly property var curvaEspRapida: [0.42, 1.67, 0.21, 0.90, 1, 1]
    readonly property var curvaEspPadrao: [0.38, 1.21, 0.22, 1.00, 1, 1]
    readonly property var curvaEspLenta:  [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property int tEfeitoRapido: 150
    readonly property int tEfeitoPadrao: 200
    readonly property int tEfeitoLento: 300
    readonly property var curvaEfeito: [0.31, 0.94, 0.34, 1.00, 1, 1]
    // 16/12: as outras duas curvas de efeito oficiais (página specs do M3) — padrão 200 ms e lenta 300 ms
    readonly property var curvaEfeitoPadrao: [0.34, 0.80, 0.34, 1.00, 1, 1]
    readonly property var curvaEfeitoLenta:  [0.34, 0.88, 0.34, 1.00, 1, 1]
    // MOLAS OFICIAIS (física, 16/12): [amortecimento, rigidez] de ExpressiveMotionTokens.kt / StandardMotionTokens.kt
    // do AndroidX. "expressivas" = com quique; "padrao"/"reduzidas" = o esquema Standard (quase sem quique).
    // Usadas pela Mola.qml, que guarda a velocidade quando o movimento é interrompido no meio.
    // a MESMA física na mola nativa do Qt (SpringAnimation, que também guarda a velocidade): o Qt anda em passos de
    // 16 ms com "velocidade += spring × distância − damping × velocidade" (medido em 16/12); [spring, damping] abaixo
    // são os que mais se aproximam da curva oficial (erro máximo 1,5–3,4%). Para Behavior { SpringAnimation {…} }.
    function molaQt(ritmo, efeito, comQuique) {
        if (efeito) return ritmo === "rapida" ? [17.45, 0.69] : ritmo === "lenta" ? [6.0, 0.46] : [9.8, 0.55]
        if (quique && comQuique !== false) return ritmo === "rapida" ? [7.45, 0.36] : ritmo === "lenta" ? [2.2, 0.26] : [3.75, 0.33]
        return ritmo === "rapida" ? [9.4, 0.51] : ritmo === "lenta" ? [3.0, 0.33] : [5.7, 0.42]
    }
    function molaToken(ritmo, efeito, comQuique) {
        if (efeito) return ritmo === "rapida" ? [1.0, 3800] : ritmo === "lenta" ? [1.0, 800] : [1.0, 1600]
        if (quique && comQuique !== false) return ritmo === "rapida" ? [0.6, 800] : ritmo === "lenta" ? [0.8, 200] : [0.8, 380]
        return ritmo === "rapida" ? [0.9, 1400] : ritmo === "lenta" ? [0.9, 300] : [0.9, 700]
    }
    // Configurações → Shell → Animações: "expressivas" (padrão com 8 GB ou mais), "padrao", "reduzidas" ou "desligadas"
    // (padrão abaixo de 8 GB). Arquivo ~/.config/lavyn/animacoes; o padrão vem do LAVYN_ANIMACOES que a ponte calcula.
    readonly property string animacoes: Ponte.ambiente("LAVYN_ANIMACOES") || "expressivas"
    // "padrão" e "reduzidas" tiram o quique: a curva espacial vira a padrão do M3 sem passar do ponto
    readonly property bool quique: animacoes === "expressivas"
    function curvaEsp(c) { return quique ? c : [0.2, 0, 0, 1, 1, 1] }
    readonly property bool molas: Tema.animar && estilo !== "a" && animacoes !== "desligadas"   // Compacto: sem efeitos (criador, 08/12)
    // efeitos M3E escolhidos nas Configurações (efeitos-m3e.json, lido em programa.cpp); sem arquivo = ligados
    readonly property bool esticar: Ponte.ambiente("LAVYN_EFEITO_ESTICAR") !== "0"
    readonly property bool brilhoToque: Ponte.ambiente("LAVYN_EFEITO_BRILHO_TOQUE") !== "0"
    readonly property bool iconesTematicos: Ponte.ambiente("LAVYN_EFEITO_ICONES_TEMATICOS") === "1"
    readonly property string paleta: Ponte.ambiente("LAVYN_PALETA") || "tonal"
    readonly property bool efeitos: estilo !== "a"                  // sombra da janela e enfeites animados
    // ligado pela Janela enquanto a pessoa arrasta a borda (até 150 ms parado): sem Behavior em tamanho/raio/margens
    property bool redimensionando: false
    // 09/12/2026: no arraste as animações de tamanho ficam desligadas (tremida), MAS quando a arrumação muda de nível
    // (compacta → média → larga) elas ligam por um instante: barra lateral, colunas e cartões deslizam e param
    property bool adaptando: false
    // forma: botões redondos que viram quadrado de cantos suaves ao apertar ou ao ficarem escolhidos
    function raioApertado(h: real): int { return Math.round(h * 0.3) }
    readonly property int raioGrande: m.grupo          // pontas de um grupo de lista
    readonly property int raioPequeno: m.grupoDentro   // entre os itens de um grupo de lista
    // 10/12 (criador: "nem todos os programas têm que ser de uma cor só. Pode ser predominante, mas tudo de uma cor só
    // não"): PRÉVIA das cores de apoio, ligada só com LAVYN_CORES_VARIADAS=1 (desligada, nada muda). A cor do programa
    // continua na lateral, no escolhido e no botão principal; cartões, círculos de atalho, chips e categorias ganham uma
    // família de acentos (estilo M3 Expressive). Regra: CLARO = tons saturados e vibrantes (contêiner forte, letra
    // escura); ESCURO = os mesmos matizes suaves (pouca saturação, contêiner calmo e letra clara pastel).
    readonly property bool dicasTeste: Ponte.ambiente("LAVYN_DICAS_TESTE") === "1"   // fotos: todas as dicas visíveis (18/12)
    readonly property bool coresVariadas: Ponte.ambiente("LAVYN_CORES_VARIADAS") !== "0"   // padrão desde 10/12 (aprovado); =0 desliga para teste
    readonly property var familiaApoio: ["azul", "laranja", "verde", "rosa", "lilas", "amarelo", "ciano"]
    function corApoioNome(nome) {
        const claro = { azul: ["#A8CBFF", "#002A5C", "#1A73E8"], verde: ["#9EE6A8", "#00391A", "#1E8E3E"],
                        rosa: ["#FFB0CF", "#5C0030", "#D6337A"], laranja: ["#FFC08A", "#4A1F00", "#F06A00"],
                        amarelo: ["#FFDF6E", "#3D2E00", "#C99400"], lilas: ["#CDB8FF", "#2A0E6B", "#7B4FE0"],
                        ciano: ["#8EE3EE", "#00363D", "#0097A7"], cinza: ["#DADCE0", "#2A2D31", "#5F6368"] }
        const escuro = { azul: ["#2E3D52", "#C9DBF5", "#A9C7EE"], verde: ["#2C4334", "#C6E6CC", "#A6D3AE"],
                         rosa: ["#4B3440", "#F0CEDC", "#E2AEC4"], laranja: ["#4D3B2E", "#F2D6C0", "#E5BC9C"],
                         amarelo: ["#48412A", "#EFE2B6", "#DCCB8E"], lilas: ["#3B3550", "#DCD3F3", "#C2B6E6"],
                         ciano: ["#2B4447", "#C5E6E9", "#9FD1D6"], cinza: ["#3A3D42", "#E2E3E6", "#C4C7CC"] }
        // variante LAVYN_CORES_ESCURO=forte: no escuro, tons claros e saturados (como os do claro) com letra escura
        const forte = { azul: ["#8FB8FF", "#001F45", "#A8CBFF"], verde: ["#7EDB8F", "#00290F", "#9EE6A8"],
                        rosa: ["#FF9CC2", "#4A0026", "#FFB0CF"], laranja: ["#FFAE6B", "#3A1700", "#FFC08A"],
                        amarelo: ["#FFD54F", "#2E2200", "#FFDF6E"], lilas: ["#BBA2FF", "#1F0756", "#CDB8FF"],
                        ciano: ["#6FD8E6", "#002A30", "#8EE3EE"], cinza: ["#C4C7CC", "#1F2124", "#DADCE0"] }
        const tab = escuroForte ? forte : Tema.escuro ? escuro : claro
        const t = tab[nome] || tab.cinza
        return { fundo: t[0], tinta: t[1], letra: t[1], forte: t[2] }
    }
    // a i-ésima cor de apoio (gira pela família); padrao = a receita de sempre quando a prévia está desligada
    // ESCURO (criador, 10/12: "mais cinza do que colorido", como a App Store e o Finder): cinzas neutros e só um em
    // cada três cartões com cor (suave); a cor forte fica nos destaques pequenos (botão principal, ícones)
    readonly property bool escuroForte: coresVariadas && Tema.escuro && Ponte.ambiente("LAVYN_CORES_ESCURO") === "forte"   // 13/12 (criador, ref. 04): no escuro, círculos em tom escuro suave com o símbolo colorido; =forte volta à paleta forte
    readonly property bool cinzaEscuro: coresVariadas && Tema.escuro && !Tema.temPaletaFixa
    readonly property color cartao: Tema.escuro ? "#1A1C21" : Tema.cartao   // cartões elevados e limpos no escuro (M3E)
    readonly property var cinzaNeutro: ({ fundo: "#1A1C21", tinta: "#E5E5EA", letra: "#E5E5EA", forte: "#AEAEB2" })
    function apoio(i, padrao) {
        if (!coresVariadas) return padrao
        if (cinzaEscuro && !escuroForte && i % 3 !== 0) return cinzaNeutro
        return corApoioNome(familiaApoio[i % familiaApoio.length])
    }
    // cores de assunto (ícones em círculos coloridos, como nas Configurações do Googlebook)
    // 08/12 à tarde (criador, vendo os programas reformados: "menos cara de carnaval", "alguns programas têm que ser mais
    // sóbrios"): o nível de cor de cada programa. 0 = cada assunto com a sua cor; 1 = uma cor só (o tom do programa);
    // 2 = sóbrio (círculos neutros e o topo da página menor). O vermelho continua vermelho (é aviso).
    // A Janela do programa escolhe (sobriedade: N); LAVYN_SOBRIO=N força, para as fotos de comparação.
    readonly property string sobrioForcado: Ponte.ambiente("LAVYN_SOBRIO")
    property int sobriedade: sobrioForcado !== "" ? parseInt(sobrioForcado) : 0
    // o nível de cor também segue o estilo: Moderno = cores de cada assunto; Compacto = uma cor (Material 3);
    // Padrão = o do programa, nunca abaixo de 1 ("lapidado e sóbrio", criador 08/12)
    readonly property int nivelCor: estilo === "a" || estilo === "c" ? 1 : Math.max(sobriedade, 1)
    function corAssunto(nome) {
        if (coresVariadas && nome) return corApoioNome(nome)
        if (nivelCor >= 1 && nome !== "vermelho")
            return nivelCor >= 2 ? { fundo: alfa(Tema.texto, Tema.escuro ? 0.12 : 0.07), tinta: Tema.texto }
                                   : { fundo: Tema.cont, tinta: Tema.onCont }
        const claro = { azul: ["#D3E4FF", "#0B4A8C"], verde: ["#C8F0CB", "#155D27"], rosa: ["#E9E0E4", "#5B4752"],
                        laranja: ["#FFDCC4", "#7A3A00"], amarelo: ["#FFE7A3", "#5E4600"], lilas: ["#E7DEFF", "#4F3790"],
                        ciano: ["#C6EEF2", "#00515A"], vermelho: ["#FFDAD6", "#8C1D18"], cinza: ["#E2E3E6", "#3A3D42"] }
        const escuro = { azul: ["#244C7C", "#D3E4FF"], verde: ["#22502C", "#C8F0CB"], rosa: ["#4A3D44", "#E9E0E4"],
                         laranja: ["#683400", "#FFDCC4"], amarelo: ["#4E3D00", "#FFE7A3"], lilas: ["#46337A", "#E7DEFF"],
                         ciano: ["#004F57", "#C6EEF2"], vermelho: ["#7A2620", "#FFDAD6"], cinza: ["#3A3D42", "#E2E3E6"] }
        const t = (Tema.escuro ? escuro : claro)[nome] || (Tema.escuro ? escuro : claro).cinza
        return { fundo: t[0], tinta: t[1] }
    }
    // MOLDE 08/12: a cor forte de cada assunto (o ponto que gira na órbita, o anel aceso do círculo)
    function corForte(nome) {
        if (coresVariadas && nome) return corApoioNome(nome).forte
        if (nivelCor >= 1 && nome !== "vermelho") return Tema.pri
        const f = { azul: "#1A73E8", verde: "#1E8E3E", lilas: "#7B5CD6", laranja: "#E8710A", amarelo: "#C99400",
                    ciano: "#0F9AAE", vermelho: "#D93025", cinza: "#5F6368", rosa: "#C2477C" }
        return f[nome] || f.cinza
    }
    // estados (papéis error/aviso/sucesso do Material 3): uma receita só para todos os programas
    readonly property color erro: Tema.escuro ? "#FFB4AB" : "#BA1A1A"
    readonly property color erroFundo: Tema.escuro ? "#93000A" : "#FFDAD6"
    readonly property color erroTexto: Tema.escuro ? "#FFDAD6" : "#410002"
    readonly property color avisoFundo: Tema.escuro ? "#5A3B12" : "#FFDDB7"
    readonly property color avisoTexto: Tema.escuro ? "#FFDDB7" : "#2A1700"
    readonly property color sucessoFundo: Tema.escuro ? "#1F4D24" : "#C8EFC4"
    readonly property color sucessoTexto: Tema.escuro ? "#C8EFC4" : "#04210A"
    // ───── os três estilos de interface (08/12/2026, docs/lavyn-2.0/diretrizes-m3-lavyn.md, seção 1) ─────
    // a = Compacto (Material 3 idêntico, densidade compacta, sem efeitos); b = Padrão (lapidado e sóbrio);
    // c = Moderno (mais redondo, cores e vidro). Nomes e pedido do criador, 08/12/2026.
    // Escolhido em Configurações → Papel de parede → Interface (~/.config/lavyn/interface; Tema.interface).
    readonly property string estilo: Tema.interface === "a" || Tema.interface === "c" ? Tema.interface : "b"
    readonly property var medidas: ({
        a: { altura: 32, cartao: 12, cartaoCompacto: 12, grupo: 12, grupoDentro: 4, linha: 40, linhaIcone: 48, circuloIcone: 28,
             menu: 4, menuItem: 32, menuItemRaio: 0, dialogo: 28, aviso: 4, dica: 4, flutAltura: 48, flutRaio: 24,
             interruptorL: 44, interruptorA: 26, trilhoGaveta: 34, botaoG: 40, aviso48: 36, abaAltura: 32 },
        b: { altura: 36, cartao: 16, cartaoCompacto: 12, grupo: 16, grupoDentro: 4, linha: 44, linhaIcone: 56, circuloIcone: 32,
             menu: 16, menuItem: 34, menuItemRaio: 8, dialogo: 28, aviso: 12, dica: 8, flutAltura: 48, flutRaio: 16,
             interruptorL: 40, interruptorA: 24, trilhoGaveta: 40, botaoG: 48, aviso48: 40, abaAltura: 32 },
        c: { altura: 40, cartao: 24, cartaoCompacto: 20, grupo: 28, grupoDentro: 8, linha: 56, linhaIcone: 64, circuloIcone: 40,
             menu: 28, menuItem: 40, menuItemRaio: 20, dialogo: 32, aviso: 20, dica: 16, flutAltura: 56, flutRaio: 28,
             interruptorL: 52, interruptorA: 32, trilhoGaveta: 48, botaoG: 56, aviso48: 48, abaAltura: 36 } })
    readonly property var m: medidas[estilo]
    readonly property int altura: m.altura    // botões, campos e chips: todos do mesmo tamanho
    readonly property int tDesktopCurto: 180
    readonly property int tDesktopPainel: 260
    readonly property int raioCartao: m.cartao
    // o raio dos cartões acompanha a densidade da janela (opção B: compacta 12, demais 16)
    function raioCartaoPara(densidade: string): int { return densidade === "compacta" ? m.cartaoCompacto : raioCartao }
    readonly property int larguraMaxima: 1040 // ao maximizar não estica
}
