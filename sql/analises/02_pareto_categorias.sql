-- PERGUNTA 1b: Quais categorias puxam a receita? Poucas categorias concentram o faturamento (curva ABC)?
-- Técnicas: JOIN fato x dimensão, RANK, SUM OVER (participação e % acumulado), classificação ABC.
-- Receita de categoria = preço dos itens (sem frete), pedidos não cancelados, jan/2017 a ago/2018.
WITH por_categoria AS (
    SELECT p.categoria,
           count(DISTINCT i.order_id) AS pedidos,
           sum(i.preco)               AS receita
    FROM dw.fato_item_pedido i
    JOIN dw.dim_produto p USING (produto_key)
    JOIN dw.dim_data d USING (data_key)
    WHERE i.status NOT IN ('canceled', 'unavailable')
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY p.categoria
), ranqueado AS (
    SELECT *,
           RANK() OVER (ORDER BY receita DESC)                                      AS posicao,
           100.0 * receita / SUM(receita) OVER ()                                   AS participacao_pct,
           100.0 * SUM(receita) OVER (ORDER BY receita DESC) / SUM(receita) OVER () AS acumulado_pct,
           count(*) OVER ()                                                         AS total_categorias
    FROM por_categoria
)
SELECT posicao, categoria, pedidos,
       round(receita, 2)          AS receita,
       round(participacao_pct, 2) AS participacao_pct,
       round(acumulado_pct, 1)    AS acumulado_pct,
       CASE WHEN acumulado_pct <= 80 THEN 'A'
            WHEN acumulado_pct <= 95 THEN 'B' ELSE 'C' END AS classe_abc,
       total_categorias
FROM ranqueado
ORDER BY posicao
LIMIT 20;
