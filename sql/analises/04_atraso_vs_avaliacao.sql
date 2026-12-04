-- PERGUNTA 2: Qual o impacto do atraso na entrega na avaliação do cliente?
-- Técnicas: CASE para faixas, agregação condicional (FILTER), participação via window.
-- Base: pedidos entregues, com data de entrega e nota, jan/2017 a ago/2018.
-- dias_atraso = data de entrega - data prevista (negativo = chegou antes do prometido).
WITH entregues AS (
    SELECT f.nota, f.dias_atraso,
           CASE WHEN f.dias_atraso <= -7 THEN '1. 7+ dias adiantado'
                WHEN f.dias_atraso <   0 THEN '2. 1-6 dias adiantado'
                WHEN f.dias_atraso =   0 THEN '3. no dia previsto'
                WHEN f.dias_atraso <=  3 THEN '4. atraso de 1-3 dias'
                WHEN f.dias_atraso <=  7 THEN '5. atraso de 4-7 dias'
                WHEN f.dias_atraso <= 14 THEN '6. atraso de 8-14 dias'
                ELSE                          '7. atraso de 15+ dias' END AS faixa
    FROM dw.fato_pedido f
    JOIN dw.dim_data d USING (data_key)
    WHERE f.dias_atraso IS NOT NULL AND f.nota IS NOT NULL
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
)
SELECT faixa,
       count(*)                                                       AS pedidos,
       round(100.0 * count(*) / SUM(count(*)) OVER (), 1)             AS pct_pedidos,
       round(avg(nota), 2)                                            AS nota_media,
       round(100.0 * count(*) FILTER (WHERE nota <= 2) / count(*), 1) AS pct_notas_1_2,
       round(100.0 * count(*) FILTER (WHERE nota = 5) / count(*), 1)  AS pct_nota_5
FROM entregues
GROUP BY faixa
UNION ALL
SELECT 'TOTAL', count(*), 100.0, round(avg(nota), 2),
       round(100.0 * count(*) FILTER (WHERE nota <= 2) / count(*), 1),
       round(100.0 * count(*) FILTER (WHERE nota = 5) / count(*), 1)
FROM entregues
ORDER BY faixa;
