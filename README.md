# Testes de aceite com Robot Framework

Projeto mínimo para aprender ATDD (Acceptance Test-Driven Development) com [Robot Framework](https://robotframework.org/). O critério de aceite é um arquivo executável. A aplicação em `app/` existe para esse critério passar.

O exemplo é uma consulta de saldo: a cliente autenticada vê o valor da própria conta, e não vê o saldo de outra pessoa.

## O ciclo

ATDD aqui tem uma ordem fixa.

1. **Conversar.** O que uma pessoa observa quando o comportamento está pronto? A frase precisa ser concreta. Neste projeto: "Ana consulta o saldo e vê 150,00, que é o dela. O saldo da Bia não aparece. Sem sessão, a consulta é recusada."
2. **Destilar.** Essa frase vira um caso de teste em `tests/aceite/`. O nome do caso é o critério. Os passos usam Dado / Quando / Então.
3. **Desenvolver.** Rode a suíte. Se o comportamento não existir, o teste fica vermelho. Implemente em `app/` só o que o teste pede, e rode de novo.
4. **Demonstrar.** O mesmo `.robot` é a especificação e a evidência. O relatório em `results/report.html` mostra o que foi aceito.

TDD clássico testa uma função. Este nível testa o que o negócio aceita, pela borda HTTP, sem olhar o código interno.

## Mapa do repositório

```text
app/servidor.py                 a API. Sobe vazia, na porta 8765
resources/palavras.resource     as frases do aceite e as chamadas HTTP
tests/aceite/saldo.robot        os critérios, em linguagem de negócio
.coveragerc                     quais arquivos entram na cobertura e onde o HTML sai
requirements.txt                Robot, RequestsLibrary, Flask e coverage
results/                        relatório do Robot, log do servidor e cobertura, depois de rodar
```

Cada arquivo tem um papel só.

| Arquivo | O que responde |
| --- | --- |
| `tests/aceite/saldo.robot` | O que tem que ser verdade para o aceite |
| `resources/palavras.resource` | Como essa frase fala com o sistema |
| `app/servidor.py` | O que o sistema faz |
| `.coveragerc` | Quais linhas entram na medição e onde o relatório de cobertura é gravado |

O caso de teste não tem URL, cabeçalho, JSON nem porta. Isso fica nas keywords. Quando a API mudar de caminho, muda `palavras.resource`. O texto do aceite continua o mesmo.

## Os dois critérios

Os dois casos estão em `tests/aceite/saldo.robot`.

**Cliente consulta o saldo da própria conta.** Existem Ana com 150,00 e Bia com 80,00. Ana consulta. O saldo exibido é 150,00 e o nome da Bia não aparece no corpo.

**Consulta sem autenticação é recusada.** Alguém chama a consulta sem sessão. A resposta é HTTP 401 e não há saldo no fluxo de sucesso.

Os dados não estão gravados no servidor. O próprio teste cria as contas no passo "Dado que". A aplicação nasce vazia de propósito: o cenário é autossuficiente e pode rodar de novo.

## Como ler um caso de teste

```robot
Cliente Consulta O Saldo Da Própria Conta
    Dado que a cliente "ana" tem saldo 150.00
    E que a cliente "bia" tem saldo 80.00
    Quando a cliente "ana" consulta o saldo
    Então o saldo exibido é 150.00
    E o saldo de "bia" não aparece
```

No Robot, a linha inteira é o nome da keyword. "E" não é um sinônimo automático de "Dado". Por isso existe a keyword `E que a cliente "${cliente}" tem saldo ${saldo}`, que só encaminha para `Dado que a cliente ...`. O ".robot" fica legível; o atalho mora no resource.

O que cada frase faz, já por baixo da linguagem de negócio:

| Frase no teste | Efeito |
| --- | --- |
| Dado que a cliente tem saldo | `POST /contas`. Repetir o passo substitui o saldo dessa cliente. |
| Quando a cliente consulta o saldo | `POST /sessao`, depois `GET /saldo` com `Authorization: Bearer <token>`. O teste não fixa o token; usa o que a sessão devolveu. |
| Então o saldo exibido é | Confere o dono e o valor. 150.00 e 150.0 contam como o mesmo número. |
| E o saldo de outra cliente não aparece | O corpo não contém o nome da outra cliente, e a resposta só tem as chaves `cliente` e `saldo`. |
| Quando alguém consulta sem sessão | `GET /saldo` sem cabeçalho de autorização. |
| Então a consulta é recusada | O status é 401. |

`GET /saude` e `POST /encerrar` não fazem parte do aceite. A suíte usa `/saude` para saber que o processo subiu, e `/encerrar` para ele terminar sozinho. O coverage só grava o arquivo de dados quando o processo acaba por conta própria.

## A aplicação

`app/servidor.py` é uma API Flask em memória, em `127.0.0.1`.

| Método e caminho | Para que serve |
| --- | --- |
| `GET /saude` | Responde `{"status": "ok"}` quando o processo está no ar |
| `POST /contas` | Corpo `{"cliente", "saldo"}`. Grava ou substitui a conta. Responde 201 |
| `POST /sessao` | Corpo `{"cliente"}`. Abre sessão se a conta existe. Responde o `token`. Conta inexistente: 404 |
| `GET /saldo` | Exige `Authorization: Bearer <token>`. Devolve `cliente` e `saldo` dessa sessão. Sem sessão válida: 401 |
| `POST /encerrar` | A suíte chama no teardown. O processo termina e a cobertura é gravada |

O token deste exemplo é previsível (`tok-` mais o nome). Serve para o estudo. O teste mesmo assim não escreve o token no caso de aceite: ele lê o valor que `/sessao` devolveu.

Não há banco, login de verdade nem tela. O próximo passo natural de estudo, quando este ciclo estiver claro, é um aceite que observa o browser. Não entra neste esqueleto.

## Como rodar

Na raiz do projeto, com Python 3.13:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
$env:PYTHONUTF8 = "1"
.\.venv\Scripts\python.exe -m robot --outputdir results tests
```

`PYTHONUTF8=1` faz o terminal do Windows mostrar os acentos dos nomes dos casos. Sem isso, o relatório HTML continua certo e o console é que troca letras.

As versões estão fixadas em `requirements.txt`: Robot Framework 7.5.1, RequestsLibrary 0.9.7, Flask 3.1.3 e coverage 7.18.0. A pasta `.venv` e o relatório em `results/` ficam de fora do Git.

O comando sobe a API sob o coverage (Suite Setup), roda os dois casos, encerra o processo e imprime a tabela de linhas (Suite Teardown). Não é preciso abrir outro terminal para o Flask.

Rode a partir da raiz. O resource acha `app/servidor.py` pela pasta dele, então o caminho do servidor não depende do diretório de onde o `robot` foi chamado. O relatório, sim: `--outputdir results` grava os arquivos no diretório atual.

A porta é a variável `${PORTA}` em `resources/palavras.resource` (8765). O setup passa essa mesma porta para `servidor.py`. Se 8765 estiver ocupada, mude `${PORTA}` e rode de novo.

## Como ler o resultado

Na saída do terminal, `PASS` ao lado do nome do caso é o aceite cumprido. O fim da suíte mostra a contagem, por exemplo `2 tests, 2 passed`.

Depois da execução, `results/` fica assim:

| Arquivo | O que é |
| --- | --- |
| `report.html` | Resumo: o que passou e o que falhou. É a demonstração do aceite. |
| `log.html` | Cada keyword, com o pedido HTTP e a resposta. É onde se investiga um vermelho. |
| `output.xml` | O mesmo resultado em XML, para uma ferramenta de CI no futuro. |
| `servidor.log` | Saída do processo Flask. Útil quando a suíte nem chega a falar com a API. |
| `coverage/index.html` | Linhas de `app/servidor.py` que executaram nesta suíte. A linha sem execução fica marcada. |
| `.coverage` | Dados brutos que o comando `coverage` lê para montar a tabela e o HTML. |

Abra `results/report.html` no browser. Os nomes que aparecem são os nomes dos casos em `saldo.robot`.

Um vermelho honesto, no meio do estudo, é o teste descrevendo um comportamento que `app/` ainda não faz. Leia a keyword que falhou em `log.html`, altere o servidor e rode o mesmo comando. Não mude o caso de teste para combinar com um comportamento que o aceite não pediu.

## Cobertura de linhas

A cobertura responde a outra pergunta, diferente do PASS/FAIL. O Robot diz se o critério de aceite aconteceu. O [coverage](https://coverage.readthedocs.io/) diz quais linhas de `app/servidor.py` chegaram a executar enquanto esses critérios rodavam.

A medição está no mesmo comando da suíte. O setup apaga a medição anterior e sobe o servidor com `coverage run`. O teardown chama `POST /encerrar`, espera o processo acabar e roda `coverage report` e `coverage html`. A configuração mora em `.coveragerc`: entram arquivos de `app/`, a tabela lista as linhas que ficaram de fora (`show_missing`), e o HTML vai para `results/coverage/`.

No terminal, a tabela aparece depois dos testes. As colunas são:

| Coluna | Significado |
| --- | --- |
| Stmts | Linhas executáveis do arquivo |
| Miss | Quantas não rodaram nesta suíte |
| Cover | Percentual de linhas que rodaram |
| Missing | Números das linhas que ficaram de fora |

Abra `results/coverage/index.html` e clique em `servidor.py`. A linha executada e a linha sem execução ficam com cores diferentes.

Uma linha em Missing é um caminho que nenhum pedido desta suíte percorreu. A sessão de uma cliente que não existe responde 404, e nenhum critério pede isso hoje: essa linha permanece em Missing. Se esse caminho for um comportamento que o negócio aceita, ele vira um caso novo em `tests/aceite/`. A cobertura mostra o buraco; o critério de aceite é que decide se ele importa.

Os arquivos `.robot` continuam sendo a especificação. O percentual é das linhas Python da API.

## Como acrescentar um critério

1. Escreva a frase com alguém que definiria "pronto". Uma observação, não um passo de implementação.
2. Acrescente um caso em `tests/aceite/saldo.robot`, com o nome dessa frase.
3. Se faltar vocabulário, crie a keyword em `resources/palavras.resource`. URL e JSON ficam lá.
4. Rode `.\.venv\Scripts\python.exe -m robot --outputdir results tests` a partir da raiz.
5. Implemente em `app/servidor.py` até esse caso passar, sem quebrar os que já passavam.

Um arquivo novo em `tests/aceite/` entra na suíte sozinho, porque o comando aponta para a pasta `tests`.

## Um detalhe do Robot

Variável no Robot não distingue maiúsculas de minúsculas. `${conta}` e `${CONTA}` são a mesma variável. Por isso `palavras.resource` usa nomes diferentes para a resposta HTTP (`${http}`) e para o JSON já lido (`${CONTA}` e `${CORPO}`). Reaproveitar o mesmo nome, mudando só a caixa, apaga o valor anterior no meio da keyword.
