// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick
// Curvas e tempos (docs/lavyn-2.0/estudo.md, seção 2; mola espacial do Material 3)
QtObject {
    readonly property list<real> entrar: [0, 0, 0.2, 1, 1, 1]
    readonly property list<real> sair: [0.4, 0, 1, 1, 1, 1]
    readonly property list<real> mover: [0.2, 0, 0, 1, 1, 1]
    // ───── M3 EXPRESSIVE (Compose MotionScheme.expressive(); escolha do criador na "Leva 1 M3E", 10/12) ─────
    // Originais do Material: espacial RÁPIDA  damping 0.6 / stiffness 800 (ícones, onda, botões da barra)
    //                        espacial PADRÃO  damping 0.8 / stiffness 380 (menus, painéis, avisos, Alt+Tab, pasta)
    //                        espacial LENTA   damping 0.8 / stiffness 200 (janelas, visão, encerrar/bloqueio)
    //                        EFEITO (cor/opacidade) damping 1.0 — nunca quica
    // Peca.qml integra a mola de verdade com esses números; Behaviors usam a curva equivalente abaixo
    // (Bézier/OutBack ajustadas ao mesmo passar-do-ponto e ao mesmo tempo de assentar).
    readonly property var expressiva: ({
        rapida: { amortecimento: 0.6, rigidez: 800 },
        padrao: { amortecimento: 0.8, rigidez: 380 },
        lenta:  { amortecimento: 0.8, rigidez: 200 },
        efeito: { amortecimento: 1.0, rigidez: 1600 }
    })
    // 10/12: "padrao" nas Configurações = as mesmas molas sem quique (Tema.quique falso)
    readonly property list<real> semQuique: [0.2, 0, 0, 1, 1, 1]
    readonly property list<real> semQuiqueRapida: semQuique
    readonly property list<real> mola: Tema.quique ? [0.25, 1.25, 0.35, 1, 1, 1] : semQuique          // ≈ espacial padrão (passa ~2 %)
    readonly property list<real> molaRapida: Tema.quique ? [0.34, 1.7, 0.6, 1, 1, 1] : semQuique      // ≈ espacial rápida (passa ~9 %)
    readonly property list<real> molaLenta: Tema.quique ? [0.25, 1.2, 0.3, 1, 1, 1] : semQuique       // ≈ espacial lenta
    readonly property list<real> efeito: [0.2, 0, 0, 1, 1, 1]               // cor/opacidade: sem quique
    readonly property real overRapida: Tema.quique ? 1.7 : 0    // OutBack equivalente à rápida (0.6/800)
    readonly property real overPadrao: Tema.quique ? 0.9 : 0    // OutBack equivalente à padrão (0.8/380)
    // ───── a receita do 1.0, num lugar só (comum.py: CURVA e MS; aprovada pelo criador em 30/11 e 02/12) ─────
    // abrir desacelera ("entrar"), fechar acelera ("sair") e é mais rápido; tudo pelo relógio de quadros (Peca.qml)
    readonly property list<real> abrir: [0.05, 0.7, 0.1, 1]
    readonly property list<real> fechar: [0.3, 0, 0.8, 0.15]
    readonly property list<real> realce: [0.2, 0, 0, 1]
    // por tipo de peça: abre, fecha e quanto dura o esmaecer ao abrir (ms)
    readonly property var receitas: ({
        "barra":  { abre: 280, fecha: 160, op: 180, mola: Tema.quique ? 0.82 : 1.0, rigidez: 380 },
        "menu":   { abre: 200, fecha: 90,  op: 90,  mola: Tema.quique ? 0.90 : 1.0, rigidez: 520 },
        "enfase": { abre: 280, fecha: 200, op: 200, mola: Tema.quique ? 0.80 : 1.0, rigidez: 380 },
        "visao":  { abre: 450, fecha: 350, op: 200, mola: Tema.quique ? 0.80 : 1.0, rigidez: 200 },
        "pasta":  { abre: 280, fecha: 160, op: 120, mola: Tema.quique ? 0.78 : 1.0, rigidez: 420 },
        "padrao": { abre: 300, fecha: 150, op: 150, mola: Tema.quique ? 0.82 : 1.0, rigidez: 380 },
        "tela":   { abre: 560, fecha: 150, op: 560, mola: Tema.quique ? 0.82 : 1.0, rigidez: 200 }
    })
    // molas do Material 3 Expressive (diretriz de 02/12/2026, "nada de curva fixa"): o amortecimento de cada lado.
    // Abrir: 0,72 = um rebote leve (~3 %); fechar: 1 = sem rebote. A rigidez sai do tempo da receita (assenta nele)
    // 16/12: a mesma mola oficial para a SpringAnimation do Qt (spring, damping), calibrada por medição no Qt 6.8
    // (passos de 16 ms; erro de 1,5 a 3,4 % no tempo de assentar); iguais às do Kit dos programas (Kit.molaQt)
    // comQuique false: a versão "padrão" do M3 (calma), para o que não é o principal da tela
    function molaQt(ritmo, efeito, comQuique) {
        if (efeito) return ritmo === "rapida" ? [17.45, 0.69] : ritmo === "lenta" ? [6.0, 0.46] : [9.8, 0.55]
        if (Tema.quique && comQuique !== false) return ritmo === "rapida" ? [7.45, 0.36] : ritmo === "lenta" ? [2.2, 0.26] : [3.75, 0.33]
        return ritmo === "rapida" ? [9.4, 0.51] : ritmo === "lenta" ? [3.0, 0.33] : [5.7, 0.42]
    }
    readonly property real molaAbrir: 0.8      // M3E espacial padrão
    readonly property real molaFechar: 1.0
    readonly property int tInstantaneo: Tema.animar ? 90 : 0    // apertar, realce do mouse
    readonly property int tOpacidade: Tema.animar ? 150 : 0     // aparecer e sumir pequenos (menu dentro do painel)
    readonly property int tRapido: Tema.animar ? 150 : 0
    readonly property int tPadrao: Tema.animar ? 220 : 0       // troca, mover no lugar
    readonly property int tCanto: Tema.animar ? 100 : 0        // aviso que some do canto
    readonly property int tMedio: Tema.animar ? 250 : 0
    readonly property int tMola: Tema.animar ? 500 : 0          // assentar da espacial padrão
    readonly property int tMolaRapida: Tema.animar ? 350 : 0    // assentar da espacial rápida
    readonly property int tOnda: Tema.animar ? 450 : 0        // "Onda" do clique (galeria de 10/12)
    readonly property int tSoltar: Tema.animar ? 450 : 0      // 10/12 (3ª galeria): "Mola ao soltar" (OutBack, quique leve)
    readonly property int tSaiLado: Tema.animar ? 280 : 0     // 10/12 (3ª galeria): aviso sai pela direita desbotando
    readonly property int tAviso: Tema.animar ? 320 : 0       // aviso "Subir da barra" (galeria de 10/12)
    // M3E (10/12): cantos extragrandes nos painéis grandes (menu de programas, Hoje/avisos): da escala do Material
    // (extra-large 28 → extra-extra-large 48) conforme a altura; o Moderno vai até 48, os outros até 40; sem o expressivo, o de sempre
    function raioGrande(altura) {
        if (!Tema.expressivo) return Tema.raioCartao
        const teto = Tema.estiloShell === "moderno" ? 48 : 40
        return Math.max(Tema.raioCartao, Math.min(teto, Math.round(altura * 0.06)))
    }
}
