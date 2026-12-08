*** Settings ***
Documentation       A cliente autenticada vê só o saldo da própria conta.
Resource            ../../resources/palavras.resource
Suite Setup         Subir A Aplicação
Suite Teardown      Derrubar A Aplicação

*** Test Cases ***
Cliente Consulta O Saldo Da Própria Conta
    [Documentation]    Aceite: o saldo visível é o da conta autenticada.
    Dado que a cliente "ana" tem saldo 150.00
    E que a cliente "bia" tem saldo 80.00
    Quando a cliente "ana" consulta o saldo
    Então o saldo exibido é 150.00
    E o saldo de "bia" não aparece

Consulta Sem Autenticação É Recusada
    [Documentation]    Aceite: sem sessão, a consulta não devolve saldo.
    Quando alguém consulta o saldo sem sessão
    Então a consulta é recusada
