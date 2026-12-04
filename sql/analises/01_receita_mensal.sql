-- PERGUNTA 1a: Como a receita evolui mês a mês? Qual o crescimento sobre o mês anterior
-- e o acumulado no ano?
-- Técnicas: CTE, agregação por período, LAG (variação mensal), SUM OVER PARTITION (acumulado anual).
-- Receita = produtos + frete dos pedidos não cancelados/indisponíveis.
-- Período: jan/2017 a ago/2018 (meses completos do dataset).
WITH mensal AS (
    SELECT d.ano, d.ano_mes,
           count(*)                    AS pedidos,
           sum(f.valor_total)          AS receita,
           avg(f.valor_total)          AS ticket_medio
    FROM dw.fato_pedido f
    JOIN dw.dim_data d USING (data_key)
    WHERE f.status NOT IN ('canceled', 'unavailable')
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY d.ano, d.ano_mes
)
SELECT ano_mes,
       pedidos,
       round(receita, 2)                                                   AS receita,
       round(ticket_medio, 2)                                              AS ticket_medio,
       round(100.0 * (receita / LAG(receita) OVER (ORDER BY ano_mes) - 1), 1) AS variacao_mes_pct,
       round(SUM(receita) OVER (PARTITION BY ano ORDER BY ano_mes), 2)     AS receita_acumulada_ano
FROM mensal
ORDER BY ano_mes;
