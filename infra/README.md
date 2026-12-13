# AO1 — o stack sobe em um comando

Entrega da Atividade Orientada 1 da D4 (Computação em Nuvem para IA,
CEDAGI/UTFPR). **Caminho padrão**, sobre o **projeto de referência** do pacote
`D4-04-comecar-a-ao1` — uso liberado pelo professor em aula (05/12/2026: "vocês
podem escolher… qualquer um dos dois não tem diferença de nota"). Perfil
**completo** (tudo em container local).

O que é meu nesta entrega: este guia (com a explicação escrita), a pasta
`busca/` (item 5, com uma consulta minha) e a pasta `evidencias/` (as saídas
reais de cada comando abaixo). O resto é o projeto de referência sem nenhuma
alteração — o primeiro commit do repositório é ele como veio, e o `git diff`
contra esse commit mostra exatamente o que acrescentei.

| Item da AO1 | Onde está |
|---|---|
| 1. `infra/docker-compose.yml` | seis serviços; banco (pgvector), objetos (MinIO) e a aplicação (`build:`) são o mínimo pedido |
| 2. `Dockerfile` em dois estágios + `.dockerignore` | raiz do repositório |
| 3. `infra/README.md` | este arquivo |
| 4. `scripts/verifica_stack.py` | relatório item a item, roda de dentro do conjunto |
| 5. busca por similaridade | `busca/` — 50 trechos, 5 vizinhos de uma consulta |

---

## 1. Como subir

Pré-requisito: Docker rodando (`docker --version` responde). Todos os comandos
saem da **raiz do repositório**, exceto os do passo 5.

### Passo 1 — o arquivo de variáveis

```
copy infra\.env.example infra\.env          # Windows (cmd/PowerShell)
cp infra/.env.example infra/.env            # Git Bash, Linux, macOS
```

O `.env` fica **em `infra/`**, ao lado do arquivo de orquestração. Na raiz ele
é ignorado, e o stack sobe com tudo vazio — com os containers `healthy` do
mesmo jeito.

Preencha estas variáveis (as demais ficam vazias):

| Variável | Valor | Observação |
|---|---|---|
| `POSTGRES_PASSWORD` | uma senha sua | **só letras e números**: ela entra dentro de uma URL |
| `OBJETOS_ACCESS_KEY` | um usuário seu para o MinIO | 3 caracteres ou mais |
| `OBJETOS_SECRET_KEY` | uma senha sua para o MinIO | 8 caracteres ou mais |
| `N8N_ENCRYPTION_KEY` | qualquer texto longo | obrigatória: sem ela o n8n guarda credenciais em claro |
| `MODELO_ORIGEM` | `local` | |
| `MODELO_URL` | `http://modelo:11434/v1` | |
| `MODELO_NOME` | `qwen2.5:3b-instruct-q4_K_M` | |
| `RASTROS_DESTINO` | `local` | coletor local (Phoenix), sem conta externa |
| `RASTROS_URL` | `http://rastros:6006` | |

`OBJETOS_BUCKET=projeto` e `API_PORT=8000` já vêm preenchidas no exemplo.
`BANCO_URL` e `OBJETOS_URL` ficam **vazias** no perfil completo: o compose monta
as duas a partir dos nomes de serviço. Se a porta 5432 já estiver ocupada na
sua máquina, acrescente `PORTA_BANCO=5433`.

Se você subir antes de preencher, derrube com `down -v` antes de subir de novo:
senha do banco e credencial dos objetos só valem na primeira subida do volume.

### Passo 2 — subir, com um comando

```
docker compose -f infra/docker-compose.yml up --wait --build
```

O `--wait` só devolve o terminal quando todas as verificações de saúde passam.

### Passo 3 — o relatório item a item, de dentro do conjunto

```
docker compose -f infra/docker-compose.yml exec api python scripts/verifica_stack.py
```

Roda **de dentro** porque banco, objetos e modelo não publicam porta: do seu
terminal, `banco` não é um endereço (o verificador detecta isso e sai com
código 2, "não foi possível verificar"). Esperado: nenhum ❌; o modelo aparece
como ➖ enquanto não for baixado, e isso não é falha.

### Passo 4 — a aplicação respondendo

```
curl http://localhost:8000/health
```

E `http://localhost:8000/docs` no navegador → `POST /decidir` → *Try it out*,
com o corpo `{"texto": "bomba com vibracao alta", "prioridade": 2}`.

### Passo 5 — a busca por similaridade (item 5)

Roda da **sua máquina**, da pasta `busca/`, contra a porta do banco publicada
só em `127.0.0.1`. Precisa do `psycopg` no Python que você usar:

```
cd busca
pip install "psycopg[binary]==3.2.4"
```

A `BANCO_URL` de fora usa `localhost` e a senha do passo 1:

```
$env:BANCO_URL = "postgresql://postgres:<a sua senha>@localhost:5432/projeto"     # PowerShell
export BANCO_URL=postgresql://postgres:<a sua senha>@localhost:5432/projeto       # Git Bash
```

```
python rodar-sql.py carregar.sql
python rodar-sql.py consulta-os022.sql
python rodar-sql.py posicao-esperados.sql
```

A tabela `documentos` já existe (quem a cria é a subida da API). A última linha
da carga é `documentos_carregados | 50`.

### Passo 6 — derrubar

```
docker compose -f infra/docker-compose.yml down
```

O dado sobrevive (volumes nomeados). `down -v` apaga os volumes — só de
propósito.

### Perfil leve

Não foi usado nesta entrega (a máquina tem 15,3 GB de RAM e o perfil completo
coube; ver a medição de memória abaixo). O arquivo
`infra/docker-compose.leve.yml` do projeto de referência continua no
repositório, sem alteração e **sem ter sido executado por mim**.

---

## 2. A explicação: o que cada serviço faz aqui, e o que cada verificação de saúde garante

Números medidos em 13/12/2026, Windows 11, Docker 29.9.3, WSL2 limitado a
5,8 GB pelo `.wslconfig`. As saídas completas estão em `evidencias/`.

**Medições do conjunto:**

- **Primeira subida** (com download de todas as imagens e construção da API):
  **21 min 42 s** (1 302 s), código 0. Quase tudo foi download: só a imagem do
  Ollama tem **8,45 GB**; n8n 2,47 GB; Phoenix 1,55 GB; a imagem da API,
  construída em dois estágios, 287 MB.
- **Subida a quente** (`down` e `up --wait`, imagens já baixadas): **60 s**
  até os seis serviços `healthy` (`evidencias/07-down-up-persistencia.txt`).
- **Memória em repouso** (`docker stats`): rastros 523 MiB, automação 459 MiB,
  objetos 211 MiB, modelo 119 MiB (sem modelo carregado), API 92 MiB, banco
  52 MiB — cerca de **1,45 GiB** no total, dentro do limite de 5,8 GB do WSL.
- **Verificador:** 8 ✅, 1 ➖ (modelo não baixado), código 0
  (`evidencias/01-verifica-stack.txt`).

### `banco` — Postgres 16 com pgvector 0.8.6

**No meu stack:** guarda os 50 trechos de ordens de serviço da oficina com os
vetores de 384 dimensões, na tabela `documentos`, e responde a busca por
similaridade do item 5. A API fala com ele por `banco:5432`; o `rodar-sql.py`,
de fora, por `localhost:5432` — a porta é publicada só em `127.0.0.1`, para o
banco não ficar exposto na rede da casa.

**O healthcheck** (`pg_isready -U postgres -d projeto`) **garante** que o
servidor aceita conexão. **Não garante** que a senha do `.env` é a do volume
(a senha só vale na primeira subida do volume), nem que a extensão `vector` e a
tabela existem — quem as cria é a subida da API, e quem confere é o
verificador (itens 2 e 3). Uma observação do meu laboratório 02: sem `-h
localhost`, o `pg_isready` testa o socket local e pode dizer "pronto" enquanto
o servidor temporário do `initdb` ainda não aceita conexão pela rede. O compose
de referência não usa `-h`; nesta máquina não deu problema, e a API só fica
`healthy` depois de conseguir preparar o banco.

**Observação da execução:** depois da carga, `documentos_carregados | 50`.
Depois de `down` (sem `-v`) e `up --wait`, `SELECT count(*) FROM documentos`
devolveu **50** — o volume nomeado `dados_banco` segurou o dado. Antes de
subir, tive de derrubar o stack do meu laboratório 02, que ocupava a mesma
porta 5432.

### `objetos` — MinIO (`bitnamilegacy/minio`, versão fixada)

**No meu stack:** o armazenamento compatível com S3, no bucket `projeto`, com os
cinco prefixos que a subida da API cria (`brutos/`, `processados/`,
`indices/`, `modelos/`, `avaliacao/`). Os trechos do item 5 se chamam
`brutos/os-0NN.txt` justamente porque a coluna `caminho` do banco é a ponte para
a chave do objeto: o banco guarda vetor e metadado, o objeto guarda o
conteúdo. A API o alcança por `http://objetos:9000`; ele não publica porta.

**O healthcheck** (`curl /minio/health/live`) **garante** que o processo do
MinIO está vivo e respondendo HTTP. **Não garante** que as credenciais
funcionam nem que o bucket existe: é uma rota de vida, sem autenticação — com o
`.env` vazio o serviço fica `healthy` e o bucket responde 403. Quem confere
credencial, bucket e prefixos é o verificador (item 4).

**Observação da execução — o teste de honestidade**
(`evidencias/06-honestidade-objetos-parado.txt`). Com o stack de pé, parei só
este serviço (`docker compose … stop objetos`):

- o verificador acusou: `[4] crítico bucket responde, cinco prefixos ❌ — Could
  not connect to the endpoint URL: "http://objetos:9000/projeto"`, e saiu com
  **código 1**. A verificação é honesta: não respondeu bem com um serviço fora.
- mas a **instrução** que ele deu ("confira OBJETOS_URL, OBJETOS_ACCESS_KEY e
  OBJETOS_SECRET_KEY no .env") manda olhar o lugar errado: o `.env` estava
  certo, o serviço é que estava parado. A instrução útil ali seria
  `docker compose -f infra/docker-compose.yml start objetos`.
- a rota `/health` da API respondeu `{"pronto":false, … "objetos":"falhou"}`
  — certo —, mas levou **25,9 s** para responder (contra **0,27 s** com tudo de
  pé): o cliente S3 tenta de novo antes de desistir. Como o verificador espera a
  rota por 10 s, o item 8 saiu `timed out` com a instrução "suba a API" — e a
  API estava de pé. Uma falha real produziu duas instruções enganosas.
- depois do `start`, o serviço voltou a `healthy` em **6 s**, e a rota de saúde
  voltou a `pronto:true` em 0,27 s.

### `api` — a aplicação (FastAPI, construída do `Dockerfile` da raiz)

**No meu stack:** é a aplicação de exemplo do projeto de referência (domínio da
oficina), sem alteração. Na subida ela cria a extensão `vector`, a tabela
`documentos` e os cinco prefixos do bucket; depois expõe `GET /health`,
`POST /decidir` e `/docs`. É o único serviço que fala com todos os outros, e
sempre pelo nome (`banco`, `objetos`, `modelo`, `automacao`, `rastros`). O
`depends_on` dela espera `banco`, `objetos` e `automacao` ficarem `healthy` —
sem isso, numa máquina lenta ela subiria antes do banco aceitar conexão.

O `Dockerfile` (item 2) é o do projeto de referência: estágio `construcao` em
`python:3.12` instalando em `/instalado`, estágio final em `python:3.12-slim`
copiando só o resultado — imagem de **287 MB**. O `.dockerignore` deixa de fora
`.env`, `infra/.env`, `.venv`, `.git`, `tests` e `data`.

**O healthcheck** (abre `http://localhost:8000/health`) **garante** que a API
terminou a preparação da subida, porque o servidor só aceita conexão depois
dela — é por isso que o verificador, rodado logo depois do `up --wait`, não
acusa tabela nem prefixo faltando. **Não garante** que as dependências estão de
pé: no teste acima, com o `objetos` parado, a rota respondeu **HTTP 200** com
`"pronto": false`. O healthcheck só olha se a rota respondeu, não o que ela
disse — a API continuaria `healthy` com o armazenamento fora.

**Observação da execução:** `POST /decidir` com
`{"texto": "bomba com vibracao alta", "prioridade": 2}` devolveu
`{"decisao":{"decisao":"atender agora","fonte":"baseline (regra por prioridade)"}}`
— a regra de fábrica, trivial de propósito; o campo `fonte` diz quem decidiu.

### `modelo` — Ollama 0.33.2

**No meu stack:** servidor de modelo aberto local, alcançado pela API em
`http://modelo:11434/v1`. Ainda não há modelo baixado: o download do
`qwen2.5:3b-instruct-q4_K_M` (1,9 GB) fica para o intervalo, antes da segunda
sexta — o serviço não baixa nada na subida, de propósito.

**O healthcheck** (`ollama list`) **garante** que o servidor responde. **Não
garante** que há um modelo para responder — com a lista vazia ele passa do
mesmo jeito. Quem distingue é o verificador: `[5] aviso modelo responde ➖ —
serviço no ar, NENHUM modelo baixado — ausente, não falha`.

**Observação da execução:** a imagem tem **8,45 GB** e foi a maior parte dos
21 min da primeira subida; em repouso, sem modelo carregado, o serviço usa
119 MiB.

### `automacao` — n8n 2.37.7

**No meu stack:** ainda nenhum fluxo. Ele está aqui porque o stack de
referência é o conjunto que o curso vai usar (a automação entra na D4-E4), e a
interface fica em `http://localhost:5678`. O estado dele mora no volume
`dados_n8n`, não no Postgres — por isso não depende do `banco`.

**O healthcheck** (`/healthz`) **garante** que o n8n está respondendo. **Não
garante** que algum fluxo funciona — não há fluxo nenhum para funcionar.

**Observação da execução:** imagem de 2,47 GB; 459 MiB de memória em repouso,
o segundo maior consumo do conjunto sem fazer nada ainda.

### `rastros` — Arize Phoenix 20.5.0

**No meu stack:** o coletor local de rastros (OTLP) — a rota escolhida
(`RASTROS_DESTINO=local`) porque não manda nada para fora da máquina e não exige
conta. Interface em `http://localhost:6006`. Os dados ficam no volume
`dados_rastros` (a variável `PHOENIX_WORKING_DIR` é o que faz o volume ser
usado de fato).

**O healthcheck** (abre `http://localhost:6006/`) **garante** que a interface
responde. **Não garante** que rastros estão chegando: nenhuma chamada ao modelo
foi feita ainda, então não há rastro nenhum.

**Observação da execução:** é o serviço que mais usa memória em repouso,
**523 MiB**; imagem de 1,55 GB.

---

## 3. O item 5: a busca por similaridade, com uma consulta minha

Vetores pré-calculados do pacote (50 ordens de serviço da oficina, 384
dimensões) — o domínio da aplicação entregue. Índice HNSW com a medida de
cosseno, a mesma da consulta.

**A consulta:** a `os-022`, *"Motor superaquecendo no trânsito; ventoinha não
aciona no primeiro estágio. Relé térmico sob suspeita."* — e não a os-003 do
laboratório 03. Diferente do laboratório, a própria referência fica **fora** do
resultado (lá ela ocupava a primeira vaga, com distância 0).

**O que eu esperava, escrito antes de rodar:** os-029 (ar no sistema de
arrefecimento), os-037 (mangueira do radiador inchada) e os-040 (fumaça branca,
suspeita de junta do cabeçote) — os três falam de arrefecimento ou de
superaquecimento.

**Os 5 mais próximos** (`evidencias/04-busca-os022.txt`):

| # | Trecho | Distância |
|---|---|---|
| 1 | os-017 — vidro elétrico desce mas não sobe; motor do mecanismo com escovas | 0,340 |
| 2 | os-004 — dificuldade de partida a frio; motor exige várias tentativas | 0,413 |
| 3 | os-027 — luz de freio acesa; interruptor do pedal com contato colado | 0,465 |
| 4 | os-047 — cheiro de combustível com motor ligado; mangueira de retorno | 0,472 |
| 5 | os-014 — escape com barulho alto próximo ao motor; coletores com trinca | 0,472 |

**E onde ficaram os esperados** (`busca/posicao-esperados.sql`,
`evidencias/05-posicao-esperados.txt`), entre os 49 restantes: os-040 em
**12º** (0,516), os-037 em **22º** (0,571) e os-029 em **43º** (0,644).

**O que eu concluo:** nenhum dos cinco faz sentido para um mecânico olhando a
os-022, e o mais parecido de verdade (os-029, o arrefecimento) ficou entre os
últimos. Quatro dos cinco vizinhos têm a palavra **"motor"**, e o primeiro é
um *motor elétrico de vidro* — o vetor desses trechos curtos parece pesar a
superfície do texto (a palavra, o tipo de frase) mais que o sintoma. É o mesmo
fenômeno da os-004 no laboratório 03, agora medido com posição. A busca
vetorial funciona — devolve cinco linhas ordenadas por distância, com índice e
filtro por data na mesma consulta —, mas sozinha não basta para este domínio;
a disciplina de recuperação (busca híbrida) é onde isso se corrige.

Com o filtro `criado_em >= '2026-01-01'` na mesma consulta, a os-004 e a os-014
(de 2025) saem, e entram a os-049 (0,489) e a os-018 (0,500).

---

## 4. Teste do clone limpo

O critério de aceite foi executado como procedimento: clone numa pasta nova,
`.env` criado a partir do `.env.example`, `up --wait`, verificador de dentro do
conjunto, e o `conferir-ao1.py` do pacote sobre o clone. O resultado está em
`evidencias/08-clone-limpo.txt`:

- clone do GitHub numa pasta nova, `.env` preenchido só com a tabela do passo 1
  (valores novos, volumes zerados): `up --wait --build` com os seis serviços
  `healthy` em **111 s**, código 0;
- verificador de dentro do conjunto: 8 ✅, 1 ➖ (modelo), código 0;
- item 5 num ambiente Python novo, só com `psycopg`: 50 documentos carregados
  e os mesmos 5 vizinhos, com as mesmas distâncias;
- `conferir-ao1.py` num segundo clone, sem `.env`: "a forma da entrega está
  completa", código 0. O único ➖ é o item 5, que o programa declara não julgar
  ("precisa de banco de pé e de domínio seu") — os comandos estão no passo 5.
