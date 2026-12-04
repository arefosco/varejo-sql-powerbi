-- Exporta o esquema estrela em CSV (UTF-8, separador vírgula, com cabeçalho) para powerbi/dados/,
-- pronto para o Power BI Desktop (Obter dados > Texto/CSV) ou para subir no OneDrive (Power BI online).
-- Sem texto livre e sem IDs de pessoas: o modelo usa chaves numéricas.
COPY dw.dim_data TO '/export/dim_data.csv' WITH (FORMAT csv, HEADER true);
COPY (SELECT cliente_key, cidade, uf, regiao FROM dw.dim_cliente)
    TO '/export/dim_cliente.csv' WITH (FORMAT csv, HEADER true);
COPY (SELECT produto_key, categoria, categoria_en, peso_g, qtd_fotos FROM dw.dim_produto)
    TO '/export/dim_produto.csv' WITH (FORMAT csv, HEADER true);
COPY (SELECT vendedor_key, cidade, uf, regiao FROM dw.dim_vendedor)
    TO '/export/dim_vendedor.csv' WITH (FORMAT csv, HEADER true);
COPY (SELECT order_id, data_key, cliente_key, status, comprado_em, qtd_itens, valor_produtos,
             valor_frete, valor_total, valor_pago, parcelas, forma_pagamento, nota,
             dias_entrega, dias_atraso, atrasado
      FROM dw.fato_pedido)
    TO '/export/fato_pedido.csv' WITH (FORMAT csv, HEADER true);
COPY (SELECT order_id, item_seq, data_key, cliente_key, produto_key, vendedor_key, status, preco, frete
      FROM dw.fato_item_pedido)
    TO '/export/fato_item_pedido.csv' WITH (FORMAT csv, HEADER true);
