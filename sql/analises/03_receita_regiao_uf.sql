-- PERGUNTA 1c: Quais regiões e estados puxam a receita? Qual o líder de cada região?
-- Técnicas: JOIN com dim_cliente, agregação, ROW_NUMBER PARTITION BY (ranking dentro da região),
-- SUM OVER (participação no total).
WITH por_uf AS (
    SELECT c.regiao, c.uf,
           count(*)               AS pedidos,
           sum(f.valor_total)     AS receita,
           avg(f.valor_total)     AS ticket_medio,
           sum(f.valor_frete) / NULLIF(sum(f.valor_total), 0) AS peso_frete
    FROM dw.fato_pedido f
    JOIN dw.dim_cliente c USING (cliente_key)
    JOIN dw.dim_data d USING (data_key)
    WHERE f.status NOT IN ('canceled', 'unavailable')
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY c.regiao, c.uf
)
SELECT regiao, uf, pedidos,
       round(receita, 2)                                               AS receita,
       round(100.0 * receita / SUM(receita) OVER (), 2)                AS participacao_pct,
       round(100.0 * SUM(receita) OVER (PARTITION BY regiao) / SUM(receita) OVER (), 1) AS participacao_regiao_pct,
       round(ticket_medio, 2)                                          AS ticket_medio,
       round(100.0 * peso_frete, 1)                                    AS frete_sobre_valor_pct,
       ROW_NUMBER() OVER (PARTITION BY regiao ORDER BY receita DESC)   AS posicao_na_regiao
FROM por_uf
ORDER BY receita DESC;
