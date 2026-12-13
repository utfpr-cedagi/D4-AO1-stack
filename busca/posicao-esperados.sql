-- posicao-esperados.sql — onde ficaram os vizinhos que um humano esperava
-- para a os-022 (os-029, os-037, os-040), no ranking completo dos 49 restantes.
--
--     python rodar-sql.py posicao-esperados.sql
WITH ref AS (SELECT vetor FROM documentos WHERE caminho = 'brutos/os-022.txt'),
     ranking AS (
       SELECT caminho,
              round((d.vetor <=> ref.vetor)::numeric, 3) AS distancia,
              rank() OVER (ORDER BY d.vetor <=> ref.vetor) AS posicao
       FROM documentos d, ref
       WHERE caminho <> 'brutos/os-022.txt')
SELECT posicao, caminho, distancia
FROM   ranking
WHERE  caminho IN ('brutos/os-029.txt', 'brutos/os-037.txt', 'brutos/os-040.txt')
ORDER  BY posicao;
