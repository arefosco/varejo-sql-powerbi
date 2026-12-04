-- PERGUNTA 4a: Os clientes voltam a comprar? Qual a taxa de recompra por safra (cohort)
-- do mês da primeira compra, em até 90 e 180 dias?
-- Técnicas: CTE em cadeia, MIN OVER PARTITION (primeira compra), ROW_NUMBER, cohort por mês.
-- Clientes = pessoas (customer_unique_id). Cohorts de jan/2017 a fev/2018 para que
-- todas tenham pelo menos 180 dias de observação até ago/2018.
WITH compras AS (
    SELECT f.cliente_key, f.comprado_em,
           MIN(f.comprado_em) OVER (PARTITION BY f.cliente_key)                  AS primeira_compra,
           ROW_NUMBER() OVER (PARTITION BY f.cliente_key ORDER BY f.comprado_em)  AS n_compra
    FROM dw.fato_pedido f
    WHERE f.status NOT IN ('canceled', 'unavailable')
      AND f.comprado_em < '2018-09-01'
), por_cliente AS (
    SELECT cliente_key,
           date_trunc('month', primeira_compra)::DATE AS cohort,
           bool_or(n_compra > 1 AND comprado_em <= primeira_compra + INTERVAL '90 days')  AS voltou_90d,
           bool_or(n_compra > 1 AND comprado_em <= primeira_compra + INTERVAL '180 days') AS voltou_180d
    FROM compras
    GROUP BY cliente_key, primeira_compra
)
SELECT to_char(cohort, 'YYYY-MM')                                       AS cohort,
       count(*)                                                         AS novos_clientes,
       round(100.0 * count(*) FILTER (WHERE voltou_90d)  / count(*), 2) AS recompra_90d_pct,
       round(100.0 * count(*) FILTER (WHERE voltou_180d) / count(*), 2) AS recompra_180d_pct
FROM por_cliente
WHERE cohort BETWEEN '2017-01-01' AND '2018-02-01'
GROUP BY cohort
UNION ALL
SELECT 'TOTAL', count(*),
       round(100.0 * count(*) FILTER (WHERE voltou_90d)  / count(*), 2),
       round(100.0 * count(*) FILTER (WHERE voltou_180d) / count(*), 2)
FROM por_cliente
WHERE cohort BETWEEN '2017-01-01' AND '2018-02-01'
ORDER BY cohort;
