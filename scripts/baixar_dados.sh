#!/usr/bin/env bash
# Baixa o "Brazilian E-Commerce Public Dataset by Olist" (Kaggle, CC BY-NC-SA 4.0) para data/raw/.
# Não precisa de conta no Kaggle: o endpoint público redireciona para o arquivo.
set -euo pipefail

DESTINO="$(cd "$(dirname "$0")/.." && pwd)/data/raw"
URL="https://www.kaggle.com/api/v1/datasets/download/olistbr/brazilian-ecommerce"

mkdir -p "$DESTINO"
if ls "$DESTINO"/olist_orders_dataset.csv >/dev/null 2>&1; then
  echo "Dados já estão em $DESTINO"
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "Baixando dataset Olist..."
curl -fsSL -A "Mozilla/5.0" -o "$TMP/olist.zip" "$URL"
unzip -q -o "$TMP/olist.zip" -d "$DESTINO"
echo "Arquivos em $DESTINO:"
ls -1 "$DESTINO"
