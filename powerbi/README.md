# Dashboard Power BI: roteiro de montagem

Este roteiro monta o dashboard a partir dos CSVs do esquema estrela. O arquivo `.pbix` não está no repositório: ele é montado seguindo os passos abaixo (Power BI Desktop, no Windows, ou Power BI online).

Arquivos desta pasta:

| Arquivo | Para que serve |
|---|---|
| [`medidas.dax`](medidas.dax) | Todas as medidas DAX e 2 colunas calculadas, prontas para colar |
| [`tema.json`](tema.json) | Tema de cores e fontes (Exibir > Temas > Procurar temas) |
| `dados/*.csv` | Gerados por `make exportar` (não versionados) |

## 1. Carregar os dados

**Power BI Desktop:** Obter dados > Texto/CSV, para cada arquivo de `powerbi/dados/` (ou Obter dados > Pasta, apontando para `powerbi/dados/`).
Alternativa: Obter dados > Banco de dados PostgreSQL, servidor `localhost:5433`, banco `varejo`, usuário e senha `varejo`, e as tabelas do schema `dw`.

**Power BI online (app.powerbi.com, conta de trabalho ou escola):** suba a pasta `powerbi/dados/` para o OneDrive ou SharePoint e crie o modelo semântico a partir dos arquivos.

Confira os tipos no Power Query:

| Tabela | Coluna | Tipo |
|---|---|---|
| dim_data | data | Data |
| fato_pedido | comprado_em | Data/hora |
| fato_pedido | valor_*, dias_* | Número decimal |
| fato_pedido | atrasado | Verdadeiro/Falso |
| fato_pedido, fato_item_pedido | data_key, cliente_key, produto_key, vendedor_key | Número inteiro |

## 2. Modelo (esquema estrela)

Relacionamentos, todos 1:N e com filtro em direção única, da dimensão para o fato:

| De (1) | Para (N) |
|---|---|
| dim_data[data_key] | fato_pedido[data_key] |
| dim_data[data_key] | fato_item_pedido[data_key] |
| dim_cliente[cliente_key] | fato_pedido[cliente_key] |
| dim_cliente[cliente_key] | fato_item_pedido[cliente_key] |
| dim_produto[produto_key] | fato_item_pedido[produto_key] |
| dim_vendedor[vendedor_key] | fato_item_pedido[vendedor_key] |

- Marque **dim_data** como tabela de datas (coluna `data`), necessário para `DATEADD` e `TOTALYTD`.
- Não relacione fato_pedido com fato_item_pedido diretamente: as duas se cruzam pelas dimensões.
- Classifique `dim_data[ano_mes]` pela coluna `data_key`.

## 3. Medidas

Crie a tabela `_Medidas` e cole as medidas de [`medidas.dax`](medidas.dax). Crie também as colunas calculadas `Faixa de Atraso` (em fato_pedido) e `Cohort` (em dim_cliente).

Formatos: medidas com `%` em Porcentagem (1 casa); `Receita`, `Ticket Médio` e `Valor Perdido` em Moeda (R$, 0 casas nos cartões).

## 4. Páginas

Segmentação comum a todas as páginas: `dim_data[ano]`, `dim_data[ano_mes]` (intervalo) e `dim_cliente[regiao]`. Use o filtro de página `dim_data[data]` entre 01/01/2017 e 31/08/2018 para bater com as consultas SQL.

### Página 1: Visão geral
| Visual | Campos |
|---|---|
| 5 cartões | Receita, Pedidos, Ticket Médio, Nota Média, % Entregas Atrasadas |
| Gráfico de linhas e colunas | Eixo: dim_data[ano_mes]; colunas: Receita; linha: Variação vs Mês Anterior % |
| Gráfico de área | Eixo: dim_data[ano_mes]; valor: Receita Acumulada no Ano; legenda: dim_data[ano] |

### Página 2: Categorias e regiões
| Visual | Campos |
|---|---|
| Linhas e colunas (Pareto) | Eixo: dim_produto[categoria] (ordenado por Receita Itens); colunas: Receita Itens; linha: Receita Itens Acumulada % |
| Mapa coroplético (ou barras) | Local: dim_cliente[uf]; valor: Receita |
| Matriz | Linhas: dim_cliente[regiao] > dim_cliente[uf]; valores: Receita, Pedidos, Ticket Médio, Peso do Frete % |

### Página 3: Entrega x satisfação (a pergunta mais forte do case)
| Visual | Campos |
|---|---|
| Colunas agrupadas | Eixo: fato_pedido[Faixa de Atraso]; valor: Nota Média (rótulos de dados ligados) |
| Colunas | Eixo: Faixa de Atraso; valor: % Notas 1-2 (formatação condicional: vermelho acima de 30%) |
| Cartões | % Entregas Atrasadas, Dias Médios de Entrega |
| Barras | Eixo: dim_cliente[uf]; valor: % Entregas Atrasadas (top 10) |

### Página 4: Frete
| Visual | Campos |
|---|---|
| Barras | Eixo: dim_cliente[regiao]; valor: Peso do Frete % |
| Dispersão | Eixo X: Ticket Médio; eixo Y: Peso do Frete %; detalhes: dim_cliente[uf]; tamanho: Pedidos |

### Página 5: Clientes e recompra
| Visual | Campos |
|---|---|
| Cartões | Clientes, Clientes Recorrentes, % Clientes Recorrentes |
| Matriz (cohort) | Linhas: dim_cliente[Cohort]; colunas: dim_data[ano_mes]; valores: Clientes (formatação condicional em escala de cor) |

### Página 6: Vendedores
| Visual | Campos |
|---|---|
| Tabela | dim_vendedor[vendedor_key], dim_vendedor[uf], Pedidos, % Entregas Atrasadas, Nota Média (filtro: Pedidos >= 50; ordenar por % Entregas Atrasadas) |
| Dispersão | X: % Entregas Atrasadas; Y: Nota Média; detalhes: vendedor_key |

## 5. Conferência com o SQL

Com o filtro de 01/01/2017 a 31/08/2018, os cartões devem bater com as consultas em `docs/resultados/`:

| Medida | Valor esperado | Fonte |
|---|---|---|
| Receita | R$ 15.683.706,74 | `07_receita_recorrente.txt` |
| Pedidos | 97.910 | soma de `01_receita_mensal.txt` |
| % Entregas Atrasadas | 6,8% | consulta de conferência no README principal |
| Nota Média por faixa | 4,31 (7+ dias adiantado) a 1,67 (atraso de 8-14 dias) | `04_atraso_vs_avaliacao.txt` |

## 6. O que você precisa montar manualmente

- [ ] Instalar o Power BI Desktop (Windows) ou usar o Power BI online com conta de trabalho ou escola
- [ ] Rodar `make exportar` e carregar os 6 CSVs
- [ ] Ajustar os tipos das colunas (tabela da seção 1)
- [ ] Criar os 6 relacionamentos e marcar `dim_data` como tabela de datas
- [ ] Colar as medidas e as 2 colunas calculadas de `medidas.dax`
- [ ] Aplicar o tema `tema.json`
- [ ] Montar as 6 páginas da seção 4
- [ ] Conferir os números da seção 5
- [ ] Exportar os prints (PNG) para `docs/img/` e colocar no README principal
- [ ] (Opcional) Publicar no serviço e, se permitido, usar "Publicar na Web" para ter um link público
