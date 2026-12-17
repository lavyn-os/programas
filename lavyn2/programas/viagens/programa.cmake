# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Viagens (novo no 2.0): planejador que fica no PC; o clima vem da API aberta do open-meteo (só leitura, por curl)
programa_lavyn(lavyn2-viagens Lavyn.Viagens
    FONTES viagens/src/main.cpp viagens/src/viagens.h viagens/src/viagens.cpp
    QML viagens/qml/Main.qml viagens/qml/JanelaViagens.qml viagens/qml/Cabeca.qml viagens/qml/SemViagem.qml
        viagens/qml/Inicio.qml viagens/qml/Roteiro.qml viagens/qml/Malas.qml viagens/qml/Documentos.qml
        viagens/qml/Orcamento.qml viagens/qml/Rota.qml
    RECURSOS viagens/arte/mapa-folha.png viagens/arte/aviao-papel-folha.png)

# as contas (datas, contagem, totais) e o arquivo, sem janela
qt_add_executable(teste-viagens viagens/src/teste-viagens.cpp viagens/src/viagens.h viagens/src/viagens.cpp)
target_link_libraries(teste-viagens PRIVATE Qt6::Core)
