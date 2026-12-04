-- =====================================================================
-- 02 · LIMPEZA + ESQUEMA ESTRELA (schema dw)
-- Dimensões: dim_data, dim_cliente, dim_produto, dim_vendedor
-- Fatos:     fato_pedido (1 linha por pedido) e fato_item_pedido (1 linha por item)
-- Regras de limpeza (cada uma comentada no ponto em que é aplicada):
--   1. Datas TEXT -> TIMESTAMP; vazios viram NULL.
--   2. Cidades com espaços/caixa inconsistentes -> lower(trim()).
--   3. Produto sem categoria -> 'sem_categoria'; categoria sem tradução -> nome em português.
--   4. Avaliações duplicadas por pedido -> fica a mais recente (ROW_NUMBER).
--   5. Cliente: o Olist gera um customer_id por pedido; a pessoa é customer_unique_id.
--      A dimensão usa a pessoa, com cidade/UF do pedido mais recente.
--   6. Métricas de entrega só para pedidos entregues com data de entrega preenchida.
-- =====================================================================
CREATE SCHEMA IF NOT EXISTS dw;

-- Região a partir da UF (usada por cliente e vendedor)
CREATE FUNCTION dw.regiao(uf TEXT) RETURNS TEXT LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
        WHEN uf IN ('AC','AM','AP','PA','RO','RR','TO') THEN 'Norte'
        WHEN uf IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'Nordeste'
        WHEN uf IN ('DF','GO','MS','MT') THEN 'Centro-Oeste'
        WHEN uf IN ('ES','MG','RJ','SP') THEN 'Sudeste'
        WHEN uf IN ('PR','RS','SC') THEN 'Sul'
    END
$$;

-- ---------------------------------------------------------------- dim_data
-- Calendário contínuo da primeira compra até a última data prevista/entregue
CREATE TABLE dw.dim_data AS
SELECT to_char(d, 'YYYYMMDD')::INT              AS data_key,
       d::DATE                                  AS data,
       EXTRACT(YEAR FROM d)::INT                AS ano,
       EXTRACT(QUARTER FROM d)::INT             AS trimestre,
       EXTRACT(MONTH FROM d)::INT               AS mes,
       to_char(d, 'YYYY-MM')                    AS ano_mes,
       EXTRACT(ISODOW FROM d)::INT              AS dia_semana,   -- 1 = segunda
       (EXTRACT(ISODOW FROM d) IN (6, 7))       AS fim_de_semana
FROM generate_series(
        (SELECT min(order_purchase_timestamp::TIMESTAMP)::DATE FROM staging.orders),
        (SELECT max(GREATEST(order_purchase_timestamp::TIMESTAMP,
                             NULLIF(order_estimated_delivery_date, '')::TIMESTAMP,
                             NULLIF(order_delivered_customer_date, '')::TIMESTAMP))::DATE
         FROM staging.orders),
        INTERVAL '1 day') AS d;
ALTER TABLE dw.dim_data ADD PRIMARY KEY (data_key);

-- ------------------------------------------------------------- dim_cliente
CREATE TABLE dw.dim_cliente AS
WITH pedidos_cliente AS (
    SELECT c.customer_unique_id,
           lower(trim(c.customer_city)) AS cidade,           -- regra 2
           c.customer_state             AS uf,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                              ORDER BY o.order_purchase_timestamp::TIMESTAMP DESC) AS rn  -- regra 5
    FROM staging.customers c
    JOIN staging.orders o ON o.customer_id = c.customer_id
)
SELECT ROW_NUMBER() OVER (ORDER BY customer_unique_id)::INT AS cliente_key,
       customer_unique_id, cidade, uf, dw.regiao(uf) AS regiao
FROM pedidos_cliente
WHERE rn = 1;
ALTER TABLE dw.dim_cliente ADD PRIMARY KEY (cliente_key);
CREATE UNIQUE INDEX ON dw.dim_cliente (customer_unique_id);

-- ------------------------------------------------------------- dim_produto
CREATE TABLE dw.dim_produto AS
SELECT ROW_NUMBER() OVER (ORDER BY p.product_id)::INT                           AS produto_key,
       p.product_id,
       COALESCE(NULLIF(p.product_category_name, ''), 'sem_categoria')            AS categoria,     -- regra 3
       COALESCE(t.product_category_name_english,
                NULLIF(p.product_category_name, ''), 'no_category')              AS categoria_en,
       NULLIF(p.product_weight_g, '')::NUMERIC                                   AS peso_g,
       NULLIF(p.product_photos_qty, '')::INT                                     AS qtd_fotos
FROM staging.products p
LEFT JOIN staging.category_translation t USING (product_category_name);
ALTER TABLE dw.dim_produto ADD PRIMARY KEY (produto_key);
CREATE UNIQUE INDEX ON dw.dim_produto (product_id);

-- ------------------------------------------------------------ dim_vendedor
CREATE TABLE dw.dim_vendedor AS
SELECT ROW_NUMBER() OVER (ORDER BY seller_id)::INT AS vendedor_key,
       seller_id,
       lower(trim(seller_city)) AS cidade,                    -- regra 2
       seller_state             AS uf,
       dw.regiao(seller_state)  AS regiao
FROM staging.sellers;
ALTER TABLE dw.dim_vendedor ADD PRIMARY KEY (vendedor_key);
CREATE UNIQUE INDEX ON dw.dim_vendedor (seller_id);

-- -------------------------------------------------------------- fato_pedido
CREATE TABLE dw.fato_pedido AS
WITH itens AS (
    SELECT order_id,
           count(*)                       AS qtd_itens,
           sum(price::NUMERIC)            AS valor_produtos,
           sum(freight_value::NUMERIC)    AS valor_frete
    FROM staging.order_items GROUP BY order_id
), pagamentos AS (
    SELECT order_id,
           sum(payment_value::NUMERIC)    AS valor_pago,
           max(payment_installments::INT) AS parcelas,
           -- forma principal = a de maior valor no pedido
           (array_agg(payment_type ORDER BY payment_value::NUMERIC DESC))[1] AS forma_pagamento
    FROM staging.order_payments GROUP BY order_id
), avaliacao AS (
    -- regra 4: pedidos com mais de uma avaliação ficam com a mais recente
    SELECT order_id, review_score::INT AS nota,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_timestamp::TIMESTAMP DESC, review_id) AS rn
    FROM staging.order_reviews
), base AS (
    -- regra 1: datas tipadas, vazios -> NULL
    SELECT o.order_id,
           o.order_status,
           o.order_purchase_timestamp::TIMESTAMP                        AS comprado_em,
           NULLIF(o.order_delivered_customer_date, '')::TIMESTAMP        AS entregue_em,
           NULLIF(o.order_estimated_delivery_date, '')::TIMESTAMP        AS previsto_em,
           c.customer_unique_id
    FROM staging.orders o
    JOIN staging.customers c ON c.customer_id = o.customer_id
)
SELECT b.order_id,
       to_char(b.comprado_em, 'YYYYMMDD')::INT                 AS data_key,
       dc.cliente_key,
       b.order_status                                          AS status,
       b.comprado_em,
       COALESCE(i.qtd_itens, 0)                                AS qtd_itens,
       COALESCE(i.valor_produtos, 0)                           AS valor_produtos,
       COALESCE(i.valor_frete, 0)                              AS valor_frete,
       COALESCE(i.valor_produtos, 0) + COALESCE(i.valor_frete, 0) AS valor_total,
       p.valor_pago,
       p.parcelas,
       p.forma_pagamento,
       a.nota,
       -- regra 6: métricas de entrega só com pedido entregue e data preenchida
       CASE WHEN b.order_status = 'delivered' AND b.entregue_em IS NOT NULL
            THEN round(EXTRACT(EPOCH FROM b.entregue_em - b.comprado_em) / 86400.0, 1) END AS dias_entrega,
       CASE WHEN b.order_status = 'delivered' AND b.entregue_em IS NOT NULL
            THEN b.entregue_em::DATE - b.previsto_em::DATE END    AS dias_atraso,  -- negativo = adiantado
       CASE WHEN b.order_status = 'delivered' AND b.entregue_em IS NOT NULL
            THEN b.entregue_em::DATE > b.previsto_em::DATE END    AS atrasado
FROM base b
JOIN dw.dim_cliente dc USING (customer_unique_id)
LEFT JOIN itens i      USING (order_id)
LEFT JOIN pagamentos p USING (order_id)
LEFT JOIN avaliacao a  ON a.order_id = b.order_id AND a.rn = 1;
ALTER TABLE dw.fato_pedido ADD PRIMARY KEY (order_id);
ALTER TABLE dw.fato_pedido ADD FOREIGN KEY (data_key)    REFERENCES dw.dim_data;
ALTER TABLE dw.fato_pedido ADD FOREIGN KEY (cliente_key) REFERENCES dw.dim_cliente;

-- --------------------------------------------------------- fato_item_pedido
CREATE TABLE dw.fato_item_pedido AS
SELECT i.order_id,
       i.order_item_id::INT              AS item_seq,
       fp.data_key,
       fp.cliente_key,
       dp.produto_key,
       dv.vendedor_key,
       fp.status,
       i.price::NUMERIC                  AS preco,
       i.freight_value::NUMERIC          AS frete
FROM staging.order_items i
JOIN dw.fato_pedido  fp ON fp.order_id = i.order_id
JOIN dw.dim_produto  dp ON dp.product_id = i.product_id
JOIN dw.dim_vendedor dv ON dv.seller_id = i.seller_id;
ALTER TABLE dw.fato_item_pedido ADD PRIMARY KEY (order_id, item_seq);
ALTER TABLE dw.fato_item_pedido ADD FOREIGN KEY (order_id)     REFERENCES dw.fato_pedido;
ALTER TABLE dw.fato_item_pedido ADD FOREIGN KEY (data_key)     REFERENCES dw.dim_data;
ALTER TABLE dw.fato_item_pedido ADD FOREIGN KEY (cliente_key)  REFERENCES dw.dim_cliente;
ALTER TABLE dw.fato_item_pedido ADD FOREIGN KEY (produto_key)  REFERENCES dw.dim_produto;
ALTER TABLE dw.fato_item_pedido ADD FOREIGN KEY (vendedor_key) REFERENCES dw.dim_vendedor;

CREATE INDEX ON dw.fato_pedido (data_key);
CREATE INDEX ON dw.fato_pedido (cliente_key);
CREATE INDEX ON dw.fato_item_pedido (produto_key);
CREATE INDEX ON dw.fato_item_pedido (vendedor_key);
ANALYZE;
