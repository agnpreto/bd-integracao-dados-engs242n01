# Parte 4 — Roteiro de Validação com o Cliente (Dados de Fevereiro/2025)

## 1. Pontos a validar na reunião com o cliente

1. **Fechamento de vendas de fevereiro/2025**:
   - Confirmar se o total de **14 registros de venda** e o faturamento de **R$ 14.093,17** em fevereiro/2025 batem com o relatório oficial do ERP/PDV.
   - Validar os produtos **P22 a P27** (vendidos em fev/2025, somando R$ 3.241,24) e as **filiais 2 e 3**, que aparecem na tabela `venda` mas não existem em `produtos_filial`.
2. **Regras de negócio de vendas e unidades de medida**:
   - Confirmar se vendas com quantidades decimais (`37,11` para P16 e `3,11` para P26 em fev/2025; além de P4, P8 e P12 em jan/2025) devem ter unidade `KG`/`L` em vez de `UN`, ou se houve erro de digitação.
   - Validar por que 100% das vendas possuem `horariomov = '08:00:00'` (possível valor padrão de exportação sem hora real).
3. **Fluxo de compras e recebimentos**:
   - Confirmar o status dos **11 pedidos com `ordem_compra = 0`** (pedidos 19 a 29), especialmente os pedidos 19 (P19) e 20 (P20), já que existem entradas órfãs (`NFE19` com `ordem_compra = 19` e `NFE20` com `ordem_compra = 20`) que provavelmente deveriam estar vinculadas a eles.
   - Esclarecer a divergência entre `qtde_entregue` em `pedido_compra` e `qtde_recebida` em `entradas_mercadoria` (diverge em todos os 18 pedidos vinculados), incluindo 7 casos em que o recebido supera o pedido.
   - Verificar as **datas invertidas**: 20 pedidos com `data_entrega < data_pedido` e 9 notas fiscais com `data_entrada < data_pedido`.
   - Confirmar o significado das **11 colunas sem cabeçalho (`Unnamed: 12` a `Unnamed: 22`)** presentes a partir da linha 21 da aba `pedido_compra` na planilha original.
4. **Política de preços, custos e fornecedores**:
   - Validar os 4 produtos com margem negativa (`preco_venda < preco_compra`: P1, P8, P15 e P18).
   - Confirmar por que `valor_unitario` em `venda` nunca coincide com `preco_venda` de `produtos_filial`, e por que `custo_unitario` na NF diverge de `preco_compra` no pedido.
   - Alinhar a padronização da chave de fornecedor: `fornecedor` e `produtos_filial` usam código alfanumérico (`F1`..`F20`), enquanto `pedido_compra.fornecedor_id` usa inteiro (`1`..`20`) e aponta para fornecedores diferentes do cadastro do produto em 22 dos 29 pedidos.

---

## 2. Técnicas para garantir a exatidão dos dados

- **Batimento de volumetria e totais (Reconciliação)**: comparar `COUNT(*)` e `SUM()` de quantidades e valores (R$) entre a planilha/ERP de origem e o banco de destino, por mês e por filial.
- **Integridade referencial no banco (`FOREIGN KEY`)**: após saneamento dos dados órfãos (produtos P21–P28, filiais 2 e 3, ordens de compra e padronização de `fornecedor_id`), ativar FKs entre `venda -> produtos_filial`, `entradas_mercadoria -> pedido_compra` e `pedido_compra -> fornecedor`.
- **Regras de domínio (`CHECK` constraints)**:
  - `data_entrega >= data_pedido` e `data_entrada >= data_pedido`;
  - `qtde_vendida > 0`, `qtde_pedida > 0`, `valor_unitario >= 0`;
  - bloqueio de quantidades fracionárias quando `unidade_medida = 'UN'`.
- **Validação amostral ponta a ponta**: selecionar 3 a 5 notas fiscais e cupons de fevereiro/2025 e conferir linha a linha com o documento original do cliente.
- **Carga idempotente com log de rejeições**: manter o script ETL com `ON CONFLICT`, validação prévia de tipos/datas e tabela/arquivo de quarentena para linhas rejeitadas, evitando falhas silenciosas.
- **Termo de aceite (Sign-off)**: registrar formalmente as correções acordadas na reunião antes de liberar o banco em produção.

---

## 3. Lista de erros encontrados nos dados e consultas correspondentes (`sql/04_validacao.sql`)

| # | Erro encontrado nos dados | Quantidade afetada | Consulta em `sql/04_validacao.sql` |
| :-: | --- | --- | --- |
| 1 | Vendas de produtos sem cadastro em `produtos_filial` (`P21` a `P28`) e filiais `2` e `3` inexistentes no cadastro | 13 vendas (6 em fev/2025) | Consulta **2** |
| 2 | Quantidade vendida fracionária com `unidade_medida = 'UN'` (ex.: `37.11`, `3.11`, `38.60`) | 5 vendas (2 em fev/2025) | Consulta **3** |
| 3 | Horário de venda fixo em `'08:00:00'` para todas as movimentações | 33 de 33 vendas | Consulta **4** |
| 4 | `data_entrega` anterior à `data_pedido` em `pedido_compra` | 20 de 29 pedidos | Consulta **5** |
| 5 | `data_entrada` da NF anterior à `data_pedido` | 9 de 18 pedidos vinculados | Consulta **6** |
| 6 | Divergência entre `qtde_entregue` (`pedido_compra`) e `qtde_recebida` (`entradas_mercadoria`) | 18 de 18 pedidos vinculados | Consulta **7** |
| 7 | `qtde_recebida` maior que `qtde_pedida` | 7 pedidos | Consulta **8** |
| 8 | Entradas órfãs (`NFE19` / OC `19` e `NFE20` / OC `20`) sem pedido correspondente | 2 entradas | Consulta **9** |
| 9 | Pedidos de compra sem número de ordem de compra (`ordem_compra = 0`) | 11 pedidos (19 a 29) | Consulta **10** |
| 10 | Margem negativa no cadastro (`preco_venda < preco_compra`: P1, P8, P15, P18) | 4 de 20 produtos | Consulta **11** |
| 11 | `valor_unitario` na venda diferente do `preco_venda` de `produtos_filial` | 20 de 20 vendas cadastradas | Consulta **12** |
| 12 | `custo_unitario` na entrada diferente do `preco_compra` no pedido | 18 de 18 pedidos vinculados | Consulta **13** |
| 13 | Tipo incompatível (`int` vs `varchar`) e divergência de fornecedor entre `pedido_compra` e `produtos_filial` | 22 de 29 pedidos | Consulta **14** |
| 14 | Colunas residuais sem cabeçalho (`Unnamed: 12` a `Unnamed: 22`) com dados duplicados/deslocados na aba `pedido_compra` da planilha | 9 linhas (pedidos 21 a 29) | Identificado na planilha (`docs/parte1_importacao.md`) |