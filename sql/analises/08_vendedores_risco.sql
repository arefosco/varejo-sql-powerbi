-- PERGUNTA 5: Quais vendedores concentram atrasos e avaliações ruins?
-- Técnicas: JOIN item x pedido x vendedor, NTILE (decis de taxa de atraso),
-- SUM OVER (concentração dos atrasos).
-- Base: pedidos entregues com data, jan/2017 a ago/2018; vendedores com >= 50 pedidos.
WITH pedido_vendedor AS (
    -- um pedido conta uma vez por vendedor, mesmo com vários itens
    SELECT DISTINCT i.vendedor_key, f.order_id, f.atrasado, f.nota
    FROM dw.fato_item_pedido i
    JOIN dw.fato_pedido f USING (order_id)
    JOIN dw.dim_data d ON d.data_key = f.data_key
    WHERE f.atrasado IS NOT NULL
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
), por_vendedor AS (
    SELECT vendedor_key,
           count(*)                         AS pedidos,
           count(*) FILTER (WHERE atrasado) AS atrasados,
           avg(atrasado::INT)               AS taxa_atraso,
           avg(nota)                        AS nota_media,
           count(nota)                      AS pedidos_com_nota
    FROM pedido_vendedor
    GROUP BY vendedor_key
    HAVING count(*) >= 50
), decis AS (
    SELECT *, NTILE(10) OVER (ORDER BY taxa_atraso DESC) AS decil_atraso
    FROM por_vendedor
)
-- 1º decil = 10% dos vendedores com maior taxa de atraso
SELECT decil_atraso,
       count(*)                                                       AS vendedores,
       sum(pedidos)                                                   AS pedidos,
       round(100.0 * sum(atrasados) / sum(pedidos), 1)                AS taxa_atraso_pct,
       round(100.0 * sum(atrasados) / SUM(sum(atrasados)) OVER (), 1) AS pct_dos_atrasos,
       round(sum(nota_media * pedidos_com_nota) / sum(pedidos_com_nota), 2) AS nota_media
FROM decis
GROUP BY decil_atraso
ORDER BY decil_atraso;
