-- PERGUNTA 1e: Quanto se perde em pedidos cancelados ou indisponíveis, e isso piorou ao longo do tempo?
-- Técnicas: agregação condicional (FILTER), taxa por trimestre, LAG (variação entre trimestres).
-- Valor perdido = produtos + frete dos pedidos com status canceled/unavailable
-- (pedidos indisponíveis costumam não ter itens: o valor deles aparece como 0).
WITH trimestral AS (
    SELECT d.ano, d.trimestre,
           count(*)                                                                  AS pedidos,
           count(*) FILTER (WHERE f.status IN ('canceled', 'unavailable'))           AS perdidos,
           sum(f.valor_total) FILTER (WHERE f.status IN ('canceled', 'unavailable')) AS valor_perdido
    FROM dw.fato_pedido f
    JOIN dw.dim_data d USING (data_key)
    WHERE d.data BETWEEN '2017-01-01' AND '2018-08-31'
    GROUP BY d.ano, d.trimestre
)
SELECT ano || '-T' || trimestre                                               AS trimestre,
       pedidos, perdidos,
       round(100.0 * perdidos / pedidos, 2)                                   AS taxa_perda_pct,
       round(COALESCE(valor_perdido, 0), 2)                                   AS valor_perdido,
       round(100.0 * perdidos / pedidos
             - LAG(100.0 * perdidos / pedidos) OVER (ORDER BY ano, trimestre), 2) AS variacao_pp
FROM trimestral
ORDER BY ano, trimestre;
