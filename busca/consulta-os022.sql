-- consulta-os022.sql — item 5 da AO1: os 5 vizinhos de uma consulta MINHA.
--
-- Rode DEPOIS da carga (carregar.sql), da pasta busca/:
--
--     python rodar-sql.py carregar.sql
--     python rodar-sql.py consulta-os022.sql
--
-- A consulta é a os-022 ("motor superaquecendo no trânsito; ventoinha não
-- aciona"), e não a os-003 do laboratório 03. A expectativa de um humano,
-- escrita ANTES de rodar: os-029 (ar no arrefecimento), os-037 (mangueira do
-- radiador) e os-040 (fumaça branca, junta do cabeçote) deveriam aparecer.
--
-- Diferença em relação ao lab 03: a própria referência fica FORA do
-- resultado (no lab 03 ela aparecia em 1º lugar, com distância 0, e ocupava
-- uma das cinco vagas).

-- O índice HNSW com a MESMA medida (cosseno) que a consulta usa — medida
-- diferente faz o banco ignorar o índice, sem aviso. Com nome e IF NOT EXISTS
-- para o arquivo poder ser rodado quantas vezes for preciso.
CREATE INDEX IF NOT EXISTS documentos_vetor_hnsw
    ON documentos USING hnsw (vetor vector_cosine_ops);

-- Os 5 mais próximos da os-022, por distância de cosseno, em ordem crescente.
SELECT caminho,
       trecho,
       round((vetor <=> (SELECT vetor FROM documentos
                         WHERE caminho = 'brutos/os-022.txt'))::numeric, 3) AS distancia
FROM   documentos
WHERE  caminho <> 'brutos/os-022.txt'
ORDER  BY vetor <=> (SELECT vetor FROM documentos WHERE caminho = 'brutos/os-022.txt')
LIMIT  5;

-- A mesma consulta com filtro por data na MESMA instrução: só 2026 em diante.
SELECT caminho,
       trecho,
       round((vetor <=> (SELECT vetor FROM documentos
                         WHERE caminho = 'brutos/os-022.txt'))::numeric, 3) AS distancia
FROM   documentos
WHERE  caminho <> 'brutos/os-022.txt'
  AND  criado_em >= '2026-01-01'
ORDER  BY vetor <=> (SELECT vetor FROM documentos WHERE caminho = 'brutos/os-022.txt')
LIMIT  5;
