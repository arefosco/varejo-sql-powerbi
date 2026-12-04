-- =====================================================================
-- Testes de carga: falha (ERROR, código de saída != 0) se alguma regra quebrar.
-- Contagens esperadas = linhas dos CSVs originais do Olist (contadas com um
-- leitor CSV, pois as avaliações têm comentários com quebra de linha).
-- =====================================================================
DO $$
DECLARE
    esperado CONSTANT JSONB := '{
        "staging.orders": 99441, "staging.order_items": 112650,
        "staging.order_payments": 103886, "staging.order_reviews": 99224,
        "staging.customers": 99441, "staging.products": 32951,
        "staging.sellers": 3095, "staging.category_translation": 71}';
    tabela TEXT; n BIGINT; m BIGINT;
BEGIN
    -- 1. Staging carregou todas as linhas dos CSVs
    FOR tabela IN SELECT jsonb_object_keys(esperado) LOOP
        EXECUTE format('SELECT count(*) FROM %s', tabela) INTO n;
        IF n <> (esperado ->> tabela)::BIGINT THEN
            RAISE EXCEPTION 'Contagem errada em %: % (esperado %)', tabela, n, esperado ->> tabela;
        END IF;
    END LOOP;

    -- 2. Modelo não perdeu nem duplicou linhas
    SELECT count(*) INTO n FROM dw.fato_pedido;
    IF n <> 99441 THEN RAISE EXCEPTION 'fato_pedido: % linhas (esperado 99441)', n; END IF;
    SELECT count(*) INTO n FROM dw.fato_item_pedido;
    IF n <> 112650 THEN RAISE EXCEPTION 'fato_item_pedido: % linhas (esperado 112650)', n; END IF;
    SELECT count(DISTINCT customer_unique_id) INTO m FROM staging.customers;
    SELECT count(*) INTO n FROM dw.dim_cliente;
    IF n <> m THEN RAISE EXCEPTION 'dim_cliente: % linhas, % clientes únicos', n, m; END IF;
    SELECT count(*) INTO n FROM dw.dim_produto;
    IF n <> 32951 THEN RAISE EXCEPTION 'dim_produto: % linhas', n; END IF;
    SELECT count(*) INTO n FROM dw.dim_vendedor;
    IF n <> 3095 THEN RAISE EXCEPTION 'dim_vendedor: % linhas', n; END IF;

    -- 3. Chaves de negócio únicas
    SELECT count(*) - count(DISTINCT order_id) INTO n FROM dw.fato_pedido;
    IF n > 0 THEN RAISE EXCEPTION 'order_id duplicado em fato_pedido: %', n; END IF;
    SELECT count(*) - count(DISTINCT (order_id, item_seq)) INTO n FROM dw.fato_item_pedido;
    IF n > 0 THEN RAISE EXCEPTION 'item duplicado em fato_item_pedido: %', n; END IF;
    SELECT count(*) - count(DISTINCT customer_unique_id) INTO n FROM dw.dim_cliente;
    IF n > 0 THEN RAISE EXCEPTION 'cliente duplicado em dim_cliente: %', n; END IF;

    -- 4. Integridade de valores
    SELECT count(*) INTO n FROM dw.fato_item_pedido WHERE preco <= 0 OR frete < 0;
    IF n > 0 THEN RAISE EXCEPTION 'itens com preço <= 0 ou frete negativo: %', n; END IF;
    SELECT count(*) INTO n FROM dw.fato_pedido WHERE nota NOT BETWEEN 1 AND 5;
    IF n > 0 THEN RAISE EXCEPTION 'notas fora de 1-5: %', n; END IF;
    SELECT count(*) INTO n FROM dw.fato_pedido WHERE data_key IS NULL OR cliente_key IS NULL;
    IF n > 0 THEN RAISE EXCEPTION 'pedidos sem data ou cliente: %', n; END IF;

    RAISE NOTICE 'OK: todos os testes de carga passaram';
END $$;
