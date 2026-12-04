-- =====================================================================
-- 01 · STAGING: cópia fiel dos CSVs do Olist, tudo como TEXT.
-- A tipagem e a limpeza acontecem em 02_modelo_estrela.sql, onde cada
-- conversão fica explícita (e auditável). Geolocalização não é carregada:
-- 1 milhão de linhas que o case não usa.
-- =====================================================================
CREATE SCHEMA IF NOT EXISTS staging;

CREATE TABLE staging.orders (
    order_id TEXT, customer_id TEXT, order_status TEXT,
    order_purchase_timestamp TEXT, order_approved_at TEXT,
    order_delivered_carrier_date TEXT, order_delivered_customer_date TEXT,
    order_estimated_delivery_date TEXT
);
CREATE TABLE staging.order_items (
    order_id TEXT, order_item_id TEXT, product_id TEXT, seller_id TEXT,
    shipping_limit_date TEXT, price TEXT, freight_value TEXT
);
CREATE TABLE staging.order_payments (
    order_id TEXT, payment_sequential TEXT, payment_type TEXT,
    payment_installments TEXT, payment_value TEXT
);
-- Os comentários das avaliações são texto livre (podem conter nomes):
-- ficam só no staging local e nunca entram no modelo nem nas exportações.
CREATE TABLE staging.order_reviews (
    review_id TEXT, order_id TEXT, review_score TEXT,
    review_comment_title TEXT, review_comment_message TEXT,
    review_creation_date TEXT, review_answer_timestamp TEXT
);
CREATE TABLE staging.customers (
    customer_id TEXT, customer_unique_id TEXT, customer_zip_code_prefix TEXT,
    customer_city TEXT, customer_state TEXT
);
CREATE TABLE staging.products (
    product_id TEXT, product_category_name TEXT, product_name_lenght TEXT,
    product_description_lenght TEXT, product_photos_qty TEXT, product_weight_g TEXT,
    product_length_cm TEXT, product_height_cm TEXT, product_width_cm TEXT
);
CREATE TABLE staging.sellers (
    seller_id TEXT, seller_zip_code_prefix TEXT, seller_city TEXT, seller_state TEXT
);
CREATE TABLE staging.category_translation (
    product_category_name TEXT, product_category_name_english TEXT
);

COPY staging.orders               FROM '/data/raw/olist_orders_dataset.csv'              WITH (FORMAT csv, HEADER true);
COPY staging.order_items          FROM '/data/raw/olist_order_items_dataset.csv'         WITH (FORMAT csv, HEADER true);
COPY staging.order_payments       FROM '/data/raw/olist_order_payments_dataset.csv'      WITH (FORMAT csv, HEADER true);
COPY staging.order_reviews        FROM '/data/raw/olist_order_reviews_dataset.csv'       WITH (FORMAT csv, HEADER true);
COPY staging.customers            FROM '/data/raw/olist_customers_dataset.csv'           WITH (FORMAT csv, HEADER true);
COPY staging.products             FROM '/data/raw/olist_products_dataset.csv'            WITH (FORMAT csv, HEADER true);
COPY staging.sellers              FROM '/data/raw/olist_sellers_dataset.csv'             WITH (FORMAT csv, HEADER true);
COPY staging.category_translation FROM '/data/raw/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true);
