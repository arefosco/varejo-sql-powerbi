-- PERGUNTA 1d: Como os clientes pagam, e o parcelamento acompanha o ticket?
-- Técnicas: agregação por forma de pagamento e por faixa de parcelas, SUM OVER (participação).
WITH pedidos AS (
    SELECT f.forma_pagamento, f.parcelas, f.valor_pago
    FROM dw.fato_pedido f
    JOIN dw.dim_data d USING (data_key)
    WHERE f.status NOT IN ('canceled', 'unavailable') AND f.valor_pago IS NOT NULL
      AND d.data BETWEEN '2017-01-01' AND '2018-08-31'
)
SELECT 'forma' AS recorte, forma_pagamento AS grupo,
       count(*)                                           AS pedidos,
       round(100.0 * count(*) / SUM(count(*)) OVER (), 1) AS pct_pedidos,
       round(avg(valor_pago), 2)                          AS ticket_medio,
       round(avg(parcelas), 1)                            AS parcelas_medias
FROM pedidos
GROUP BY forma_pagamento
UNION ALL
SELECT 'parcelas (cartão)',
       CASE WHEN parcelas <= 1 THEN '1. à vista (1x)'
            WHEN parcelas <= 3 THEN '2. 2-3x'
            WHEN parcelas <= 6 THEN '3. 4-6x'
            ELSE '4. 7x ou mais' END,
       count(*),
       round(100.0 * count(*) / SUM(count(*)) OVER (), 1),
       round(avg(valor_pago), 2),
       round(avg(parcelas), 1)
FROM pedidos
WHERE forma_pagamento = 'credit_card'
GROUP BY 2
ORDER BY 1, 2;
