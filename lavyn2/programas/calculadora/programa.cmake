# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
programa_lavyn(lavyn2-calculadora Lavyn.Calculadora
    FONTES calculadora/src/main.cpp calculadora/src/conta.h calculadora/src/conta.cpp
    QML calculadora/qml/Main.qml calculadora/qml/JanelaCalculadora.qml
    RECURSOS calculadora/arte/calculadora-folha.png)
qt_add_executable(teste-conta calculadora/src/teste-conta.cpp calculadora/src/conta.h calculadora/src/conta.cpp)
target_link_libraries(teste-conta PRIVATE Qt6::Gui)
