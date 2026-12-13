# D4-AO1-stack

Atividade Orientada 1 da D4 — Computação em Nuvem para IA (CEDAGI/UTFPR):
**o stack sobe em um comando.**

Caminho padrão, sobre o projeto de referência do pacote `D4-04`, perfil
completo. Seis serviços: `banco` (Postgres + pgvector), `objetos` (MinIO),
`modelo` (Ollama), `automacao` (n8n), `rastros` (Phoenix) e `api` (FastAPI).

**Como subir, as variáveis, os comandos de verificação e a explicação escrita
estão em [`infra/README.md`](infra/README.md).**

```
copy infra\.env.example infra\.env      # e preencha (ver infra/README.md)
docker compose -f infra/docker-compose.yml up --wait --build
docker compose -f infra/docker-compose.yml exec api python scripts/verifica_stack.py
```

| Pasta | O quê |
|---|---|
| `infra/` | arquivo de orquestração, `.env.example` e o guia |
| `api/`, `src/exemplo/`, `Dockerfile` | a aplicação de exemplo do projeto de referência, sem alteração |
| `scripts/verifica_stack.py` | o verificador item a item |
| `busca/` | item 5: 50 trechos, vetores e a consulta |
| `evidencias/` | as saídas reais da execução |
