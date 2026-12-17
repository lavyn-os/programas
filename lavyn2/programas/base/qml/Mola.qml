// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// MOLA de verdade do Material 3 Expressivo (16/12/2026): a física oficial (amortecimento e rigidez do Android, em
// Kit.molaToken) andando a cada quadro da tela, só enquanto se mexe. Diferente de uma curva com duração fixa, ela
// GUARDA A VELOCIDADE: se o alvo muda no meio (apertou e soltou rápido, arrastou e largou), o movimento continua de
// onde está, sem tranco. Baseada no "M3Spring" que o criador trouxe do Google/Gemini.
// Uso:   Mola { id: m; alvo: apertado ? 12 : 28; ritmo: "rapida" }   radius: m.valor
//   ritmo: "rapida" (botões, chaves), "padrao" (painéis, menus), "lenta" (tela cheia)
//   efeito: true para cor/transparência (sem quique)
//   impulso(v): soma velocidade (ao soltar um arraste)   saltar(v): vai direto, sem animar
// Sem animações (Kit.molas desligado): o valor pula direto para o alvo.
QtObject {
    id: m
    property real alvo: 0
    property real valor: 0
    property real velocidade: 0                  // unidades por segundo
    property string ritmo: "padrao"
    property bool efeito: false
    property bool quique: true                  // false: a versão "padrão" do M3 (quase sem quique), para o que não é o principal da tela
    property real precisao: 0.01                 // 0,001 para escala e transparência
    readonly property bool andando: _quadro.running
    signal parou()
    property bool _pronto: false
    readonly property var _t: Kit.molaToken(ritmo, efeito, quique)

    function saltar(v) { _quadro.running = false; velocidade = 0; alvo = v; valor = v }
    function impulso(v) { velocidade += v; if (Kit.molas) _quadro.running = true }
    function _parado() { return Math.abs(alvo - valor) <= precisao && Math.abs(velocidade) <= precisao * 10 }

    onAlvoChanged: {
        if (!_pronto || !Kit.molas) { saltar(alvo); return }
        if (!_parado()) _quadro.running = true
    }
    Component.onCompleted: { valor = alvo; _pronto = true }

    property FrameAnimation _quadro: FrameAnimation {
        running: false
        onTriggered: {
            // passos de 4 ms (estável até a rigidez 3800); quadro travado conta no máximo 50 ms
            let resto = Math.min(frameTime, 0.05)
            const z = m._t[0], k = m._t[1], c = 2 * z * Math.sqrt(k)
            let x = m.valor, v = m.velocidade
            while (resto > 0) {
                const h = Math.min(resto, 0.004)
                v += (-k * (x - m.alvo) - c * v) * h
                x += v * h
                resto -= h
            }
            m.valor = x; m.velocidade = v
            if (m._parado()) { running = false; m.valor = m.alvo; m.velocidade = 0; m.parou() }
        }
    }
}
