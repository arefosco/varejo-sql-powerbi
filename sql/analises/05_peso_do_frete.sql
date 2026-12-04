-- PERGUNTA 3: Onde o frete pesa demais sobre o valor do pedido?
-- Técnicas: agregação por região, percentil (PERCENTILE_CONT = mediana), FILTER,
-- e um segundo recorte por categoria com volume mínimo (HAVING).
-- peso do frete = frete / (produtos + frete).
WITH pedidos AS (
    SELECT c.regiao,
           f.valor_frete / NULLIF(f.valor_total, 0) AS peso_frete,
           f.nota
    FROM dw.fato_pedido f
    JOIN dw.dim_cliente c USING (cliente_key)
    JOIN dw.dim_data d USING (data_key)
    WHERE f.status NOT IN ('canceled', 'unavailable') AND f.valor_total > 0
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
)
SELECT 'regiao' AS recorte, regiao AS grupo,
       count(*)                                                        AS qtd,
       round(100.0 * avg(peso_frete), 1)                               AS peso_frete_medio_pct,
       round(100.0 * PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY peso_frete)::NUMERIC, 1) AS peso_frete_mediana_pct,
       round(100.0 * count(*) FILTER (WHERE peso_frete > 0.3) / count(*), 1) AS pct_frete_acima_30pct,
       round(avg(nota), 2)                                             AS nota_media
FROM pedidos
GROUP BY regiao
UNION ALL
-- Categorias (>= 1.000 itens) em que o frete mais pesa sobre o preço do item
SELECT * FROM (
    SELECT 'categoria', p.categoria,
           count(*),
           round(100.0 * avg(i.frete / NULLIF(i.preco + i.frete, 0)), 1),
           round(100.0 * PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY i.frete / NULLIF(i.preco + i.frete, 0))::NUMERIC, 1),
           round(100.0 * count(*) FILTER (WHERE i.frete / NULLIF(i.preco + i.frete, 0) > 0.3) / count(*), 1),
           NULL::NUMERIC
    FROM dw.fato_item_pedido i
    JOIN dw.dim_produto p USING (produto_key)
    JOIN dw.dim_data d USING (data_key)
    WHERE i.status NOT IN ('canceled', 'unavailable')
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY p.categoria
    HAVING count(*) >= 1000
    ORDER BY 4 DESC
    LIMIT 8
) top_categorias
ORDER BY 1 DESC, 4 DESC;
