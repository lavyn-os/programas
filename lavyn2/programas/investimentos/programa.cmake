# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
programa_lavyn(lavyn2-investimentos Lavyn.Investimentos
    FONTES investimentos/src/main.cpp investimentos/src/dados.h investimentos/src/dados.cpp
    QML investimentos/qml/Main.qml investimentos/qml/JanelaInvestimentos.qml investimentos/qml/Indicadores.qml
        investimentos/qml/Simular.qml investimentos/qml/Comparar.qml investimentos/qml/Reserva.qml
        investimentos/qml/Carteira.qml investimentos/qml/Grafico.qml investimentos/qml/Titulo.qml investimentos/qml/AvisoCampo.qml
        investimentos/qml/CartaoIndicador.qml investimentos/qml/BarrasJuros.qml
    RECURSOS investimentos/arte/roteador-folha.png investimentos/arte/tela-grafico-folha.png)

# as contas dos simuladores
qt_add_executable(teste-contas-investimentos investimentos/src/teste-contas.cpp investimentos/src/dados.h investimentos/src/dados.cpp)
target_link_libraries(teste-contas-investimentos PRIVATE Qt6::Core Qt6::Network)
