*** Settings ***
Documentation       Linguagem do aceite e o acesso HTTP que ela esconde.
Library             RequestsLibrary
Library             Process
Library             OperatingSystem
Library             Collections

*** Variables ***
${PORTA}            8765
${BASE_URL}         http://127.0.0.1:${PORTA}

*** Keywords ***
Subir A Aplicação
    [Documentation]    Sobe o servidor sob o coverage e espera ele responder.
    ${raiz}=    Normalize Path    ${CURDIR}${/}..
    Set Suite Variable    ${RAIZ}    ${raiz}
    ${python}=    Evaluate    sys.executable    modules=sys
    Set Suite Variable    ${PYTHON}    ${python}
    Create Directory    ${raiz}${/}results
    Run Process    ${python}    -m    coverage    erase    cwd=${raiz}
    Start Process    ${python}    -m    coverage    run
    ...    ${raiz}${/}app${/}servidor.py    ${PORTA}
    ...    cwd=${raiz}
    ...    stdout=${raiz}${/}results${/}servidor.log
    ...    stderr=STDOUT
    ...    alias=aplicacao
    Create Session    app    ${BASE_URL}    timeout=2    max_retries=0
    Wait Until Keyword Succeeds    15s    0.5s    A Aplicação Responde
    Log To Console    ${\n}Aplicação em ${BASE_URL}. Log: results/servidor.log

A Aplicação Responde
    GET On Session    app    /saude    expected_status=200

Derrubar A Aplicação
    [Documentation]    Encerra o servidor para gravar a cobertura e publica o relatório.
    ${encerrou}=    Run Keyword And Return Status
    ...    POST On Session    app    /encerrar    expected_status=200
    IF    ${encerrou}
        Wait For Process    aplicacao    timeout=15s
        Publicar Cobertura
    ELSE
        Run Keyword And Ignore Error    Terminate Process    aplicacao    kill=True
    END

Publicar Cobertura
    [Documentation]    Imprime a tabela de linhas e gera o HTML em results/coverage.
    ${relatorio}=    Run Process    ${PYTHON}    -m    coverage    report    cwd=${RAIZ}
    Log    ${relatorio.stdout}
    Log To Console    ${\n}${relatorio.stdout}
    Run Process    ${PYTHON}    -m    coverage    html    cwd=${RAIZ}    stdout=DEVNULL
    Log To Console    Cobertura de linhas: results/coverage/index.html

Dado que a cliente "${cliente}" tem saldo ${saldo}
    [Documentation]    Prepara uma conta. Repetir o passo substitui o saldo.
    ${valor}=    Convert To Number    ${saldo}
    &{conta}=    Create Dictionary    cliente=${cliente}    saldo=${valor}
    POST On Session    app    /contas    json=${conta}    expected_status=201

E que a cliente "${cliente}" tem saldo ${saldo}
    [Documentation]    Mesmo efeito de "Dado que a cliente". O "E" faz parte do nome.
    Dado que a cliente "${cliente}" tem saldo ${saldo}

Quando a cliente "${cliente}" consulta o saldo
    [Documentation]    Abre uma sessão dessa cliente e guarda o corpo da consulta.
    &{pedido}=    Create Dictionary    cliente=${cliente}
    ${login}=    POST On Session    app    /sessao    json=${pedido}    expected_status=200
    ${token}=    Set Variable    ${login.json()}[token]
    &{cabecalho}=    Create Dictionary    Authorization=Bearer ${token}
    ${http}=    GET On Session    app    /saldo    headers=${cabecalho}    expected_status=200
    Set Test Variable    ${CLIENTE_ATIVA}    ${cliente}
    Set Test Variable    ${CONTA}    ${http.json()}
    Set Test Variable    ${CORPO}    ${http.text}

Então o saldo exibido é ${esperado}
    [Documentation]    O valor é numérico e pertence a quem consultou.
    Should Be Equal    ${CONTA}[cliente]    ${CLIENTE_ATIVA}
    Should Be Equal As Numbers    ${CONTA}[saldo]    ${esperado}

E o saldo de "${outra}" não aparece
    [Documentation]    A resposta só traz a conta de quem consultou.
    Should Not Contain    ${CORPO}    ${outra}
    ${chaves}=    Get Dictionary Keys    ${CONTA}
    Sort List    ${chaves}
    @{esperadas}=    Create List    cliente    saldo
    Lists Should Be Equal    ${chaves}    ${esperadas}

Quando alguém consulta o saldo sem sessão
    ${resposta}=    GET On Session    app    /saldo    expected_status=401
    Set Test Variable    ${STATUS}    ${resposta.status_code}

Então a consulta é recusada
    Should Be Equal As Integers    ${STATUS}    401
