-- PERGUNTA 4b: Quanto da receita vem de clientes que voltam a comprar, e quanto tempo
-- eles levam entre uma compra e outra?
-- Técnicas: ROW_NUMBER (ordem da compra do cliente), LAG (intervalo entre compras),
-- PERCENTILE_CONT (mediana), agregação condicional.
WITH compras AS (
    SELECT f.cliente_key, f.comprado_em, f.valor_total,
           ROW_NUMBER() OVER (PARTITION BY f.cliente_key ORDER BY f.comprado_em)   AS n_compra,
           f.comprado_em - LAG(f.comprado_em) OVER (PARTITION BY f.cliente_key
                                                    ORDER BY f.comprado_em)        AS intervalo
    FROM dw.fato_pedido f
    WHERE f.status NOT IN ('canceled', 'unavailable')
      AND f.comprado_em BETWEEN '2017-01-01' AND '2018-08-31 23:59:59'
)
SELECT count(DISTINCT cliente_key)                                           AS clientes,
       count(DISTINCT cliente_key) FILTER (WHERE n_compra > 1)               AS clientes_que_voltaram,
       round(100.0 * count(DISTINCT cliente_key) FILTER (WHERE n_compra > 1)
                   / count(DISTINCT cliente_key), 2)                         AS pct_clientes_que_voltaram,
       round(sum(valor_total), 2)                                            AS receita_total,
       round(100.0 * sum(valor_total) FILTER (WHERE n_compra > 1) / sum(valor_total), 2) AS pct_receita_de_recompra,
       round(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM intervalo) / 86400)
             FILTER (WHERE intervalo > INTERVAL '1 day')::NUMERIC, 0)        AS mediana_dias_entre_compras,
       count(*) FILTER (WHERE intervalo <= INTERVAL '1 day')                 AS recompras_em_menos_de_1_dia
FROM compras;
