-- =====================================================================
-- Exporta as tabelas agregadas que alimentam o dashboard no Looker Studio
-- (looker/dados/*.csv -> Google Sheets). Mesma lógica das consultas em sql/analises/,
-- com percentuais em fração (0.068 = 6,8%) para o Looker formatar como porcentagem.
-- Período: jan/2017 a ago/2018. Pedido válido = status diferente de canceled/unavailable.
-- =====================================================================

-- 1. KPIs gerais
COPY (
    WITH p AS (
        SELECT f.* FROM dw.fato_pedido f
        WHERE f.data_key BETWEEN 20170101 AND 20180831
    ), validos AS (SELECT * FROM p WHERE status NOT IN ('canceled', 'unavailable')),
    clientes AS (SELECT cliente_key, count(*) AS n FROM validos GROUP BY cliente_key)
    SELECT round(sum(valor_total), 2)                                          AS receita,
           count(*)                                                            AS pedidos,
           round(avg(valor_total), 2)                                          AS ticket_medio,
           round(avg(nota), 2)                                                 AS nota_media,
           (SELECT round(avg(atrasado::INT), 4) FROM p WHERE atrasado IS NOT NULL) AS pct_entregas_atrasadas,
           (SELECT round(avg(dias_entrega), 1) FROM p)                         AS dias_medios_entrega,
           (SELECT round(avg((n > 1)::INT), 4) FROM clientes)                  AS pct_clientes_recorrentes
    FROM validos
) TO '/export/kpis.csv' WITH (FORMAT csv, HEADER true);

-- 2. Evolução mensal
COPY (
    SELECT (d.ano_mes || '-01')::DATE                                     AS mes,
           count(*) FILTER (WHERE f.status NOT IN ('canceled','unavailable')) AS pedidos,
           round(sum(f.valor_total) FILTER (WHERE f.status NOT IN ('canceled','unavailable')), 2) AS receita,
           round(avg(f.valor_total) FILTER (WHERE f.status NOT IN ('canceled','unavailable')), 2) AS ticket_medio,
           round(avg(f.nota), 2)                                          AS nota_media,
           round(avg(f.atrasado::INT), 4)                                 AS pct_atraso
    FROM dw.fato_pedido f JOIN dw.dim_data d USING (data_key)
    WHERE d.data BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY d.ano_mes ORDER BY d.ano_mes
) TO '/export/mensal.csv' WITH (FORMAT csv, HEADER true);

-- 3. Estados (UF do cliente)
COPY (
    SELECT c.uf, c.regiao,
           count(*) FILTER (WHERE f.status NOT IN ('canceled','unavailable')) AS pedidos,
           round(sum(f.valor_total) FILTER (WHERE f.status NOT IN ('canceled','unavailable')), 2) AS receita,
           round(avg(f.valor_total) FILTER (WHERE f.status NOT IN ('canceled','unavailable')), 2) AS ticket_medio,
           round(sum(f.valor_frete) FILTER (WHERE f.status NOT IN ('canceled','unavailable'))
                 / NULLIF(sum(f.valor_total) FILTER (WHERE f.status NOT IN ('canceled','unavailable')), 0), 4) AS peso_frete,
           round(avg(f.atrasado::INT), 4)                                 AS pct_atraso,
           round(avg(f.nota), 2)                                          AS nota_media
    FROM dw.fato_pedido f JOIN dw.dim_cliente c USING (cliente_key)
    WHERE f.data_key BETWEEN 20170101 AND 20180831
    GROUP BY c.uf, c.regiao ORDER BY receita DESC
) TO '/export/uf.csv' WITH (FORMAT csv, HEADER true);

-- 4. Categorias (curva ABC)
COPY (
    WITH cat AS (
        SELECT p.categoria, count(DISTINCT i.order_id) AS pedidos, sum(i.preco) AS receita
        FROM dw.fato_item_pedido i JOIN dw.dim_produto p USING (produto_key)
        WHERE i.status NOT IN ('canceled','unavailable') AND i.data_key BETWEEN 20170101 AND 20180831
        GROUP BY p.categoria
    ), r AS (
        SELECT *, receita / SUM(receita) OVER () AS participacao,
               SUM(receita) OVER (ORDER BY receita DESC) / SUM(receita) OVER () AS acumulado
        FROM cat
    )
    SELECT categoria, pedidos, round(receita, 2) AS receita,
           round(participacao, 4) AS participacao, round(acumulado, 4) AS acumulado,
           CASE WHEN acumulado <= 0.80 THEN 'A' WHEN acumulado <= 0.95 THEN 'B' ELSE 'C' END AS classe_abc
    FROM r ORDER BY receita DESC
) TO '/export/categorias.csv' WITH (FORMAT csv, HEADER true);

-- 5. Atraso x nota
COPY (
    WITH e AS (
        SELECT f.nota,
               CASE WHEN f.dias_atraso <= -7 THEN '1. 7+ dias adiantado'
                    WHEN f.dias_atraso <   0 THEN '2. 1-6 dias adiantado'
                    WHEN f.dias_atraso =   0 THEN '3. no dia previsto'
                    WHEN f.dias_atraso <=  3 THEN '4. atraso 1-3 dias'
                    WHEN f.dias_atraso <=  7 THEN '5. atraso 4-7 dias'
                    WHEN f.dias_atraso <= 14 THEN '6. atraso 8-14 dias'
                    ELSE                          '7. atraso 15+ dias' END AS faixa
        FROM dw.fato_pedido f
        WHERE f.dias_atraso IS NOT NULL AND f.nota IS NOT NULL
          AND f.data_key BETWEEN 20170101 AND 20180831
    )
    SELECT faixa, count(*) AS pedidos,
           round(count(*)::NUMERIC / SUM(count(*)) OVER (), 4)             AS pct_pedidos,
           round(avg(nota), 2)                                             AS nota_media,
           round(avg((nota <= 2)::INT), 4)                                 AS pct_notas_1_2,
           round(avg((nota = 5)::INT), 4)                                  AS pct_nota_5
    FROM e GROUP BY faixa ORDER BY faixa
) TO '/export/atraso_nota.csv' WITH (FORMAT csv, HEADER true);

-- 6. Peso do frete por região
COPY (
    SELECT c.regiao, count(*) AS pedidos,
           round(avg(f.valor_frete / f.valor_total), 4)                    AS peso_frete_medio,
           round(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.valor_frete / f.valor_total)::NUMERIC, 4) AS peso_frete_mediana,
           round(avg((f.valor_frete / f.valor_total > 0.3)::INT), 4)       AS pct_frete_acima_30,
           round(avg(f.nota), 2)                                           AS nota_media
    FROM dw.fato_pedido f JOIN dw.dim_cliente c USING (cliente_key)
    WHERE f.status NOT IN ('canceled','unavailable') AND f.valor_total > 0
      AND f.data_key BETWEEN 20170101 AND 20180831
    GROUP BY c.regiao ORDER BY peso_frete_medio DESC
) TO '/export/frete_regiao.csv' WITH (FORMAT csv, HEADER true);

-- 7. Cohort de recompra (safras com 180 dias de observação)
COPY (
    WITH compras AS (
        SELECT cliente_key, comprado_em,
               MIN(comprado_em) OVER (PARTITION BY cliente_key)                AS primeira,
               ROW_NUMBER() OVER (PARTITION BY cliente_key ORDER BY comprado_em) AS n
        FROM dw.fato_pedido
        WHERE status NOT IN ('canceled','unavailable') AND comprado_em < '2018-09-01'
    ), cli AS (
        SELECT date_trunc('month', primeira)::DATE AS cohort,
               bool_or(n > 1 AND comprado_em <= primeira + INTERVAL '90 days')  AS v90,
               bool_or(n > 1 AND comprado_em <= primeira + INTERVAL '180 days') AS v180
        FROM compras GROUP BY cliente_key, primeira
    )
    SELECT cohort, count(*) AS novos_clientes,
           round(avg(v90::INT), 4) AS recompra_90d, round(avg(v180::INT), 4) AS recompra_180d
    FROM cli WHERE cohort BETWEEN '2017-01-01' AND '2018-02-01'
    GROUP BY cohort ORDER BY cohort
) TO '/export/cohort.csv' WITH (FORMAT csv, HEADER true);

-- 8. Vendedores por decil de atraso (>= 50 pedidos entregues)
COPY (
    WITH pv AS (
        SELECT DISTINCT i.vendedor_key, f.order_id, f.atrasado, f.nota
        FROM dw.fato_item_pedido i JOIN dw.fato_pedido f USING (order_id)
        WHERE f.atrasado IS NOT NULL AND f.data_key BETWEEN 20170101 AND 20180831
    ), v AS (
        SELECT vendedor_key, count(*) AS pedidos, count(*) FILTER (WHERE atrasado) AS atrasados,
               avg(atrasado::INT) AS taxa, avg(nota) AS nota, count(nota) AS com_nota
        FROM pv GROUP BY vendedor_key HAVING count(*) >= 50
    ), d AS (SELECT *, NTILE(10) OVER (ORDER BY taxa DESC) AS decil FROM v)
    SELECT decil AS decil_atraso, count(*) AS vendedores, sum(pedidos) AS pedidos,
           round(sum(atrasados)::NUMERIC / sum(pedidos), 4)                AS taxa_atraso,
           round(sum(atrasados)::NUMERIC / SUM(sum(atrasados)) OVER (), 4) AS pct_dos_atrasos,
           round(sum(nota * com_nota) / sum(com_nota), 2)                  AS nota_media
    FROM d GROUP BY decil ORDER BY decil
) TO '/export/vendedores_decil.csv' WITH (FORMAT csv, HEADER true);

-- 9. Formas de pagamento
COPY (
    SELECT forma_pagamento, count(*) AS pedidos,
           round(count(*)::NUMERIC / SUM(count(*)) OVER (), 4) AS pct_pedidos,
           round(avg(valor_pago), 2) AS ticket_medio, round(avg(parcelas), 1) AS parcelas_medias
    FROM dw.fato_pedido
    WHERE status NOT IN ('canceled','unavailable') AND valor_pago IS NOT NULL
      AND data_key BETWEEN 20170101 AND 20180831
    GROUP BY forma_pagamento ORDER BY pedidos DESC
) TO '/export/pagamentos.csv' WITH (FORMAT csv, HEADER true);
