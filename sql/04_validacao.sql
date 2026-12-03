-- ----------------------------------------------------------------------------
-- 0. Conferência de volumetria (quantidade de registros por tabela)
-- ----------------------------------------------------------------------------
SELECT 'fornecedor'          AS tabela, COUNT(*) AS total_registros FROM public.fornecedor
UNION ALL
SELECT 'produtos_filial'     AS tabela, COUNT(*) AS total_registros FROM public.produtos_filial
UNION ALL
SELECT 'pedido_compra'       AS tabela, COUNT(*) AS total_registros FROM public.pedido_compra
UNION ALL
SELECT 'entradas_mercadoria' AS tabela, COUNT(*) AS total_registros FROM public.entradas_mercadoria
UNION ALL
SELECT 'venda'               AS tabela, COUNT(*) AS total_registros FROM public.venda;


-- ----------------------------------------------------------------------------
-- 1. Resumo executivo de fevereiro/2025 para batimento com o ERP do cliente
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS qtde_linhas_venda_fev,
    COUNT(DISTINCT produto_id) AS qtde_produtos_distintos,
    ROUND(SUM(qtde_vendida)::numeric, 2) AS total_unidades_vendidas,
    ROUND(SUM(qtde_vendida * valor_unitario)::numeric, 2) AS faturamento_total_fev
FROM public.venda
WHERE data_emissao >= DATE '2025-02-01'
  AND data_emissao <  DATE '2025-03-01';


-- ----------------------------------------------------------------------------
-- 2. [ERRO] Vendas de produtos sem cadastro em produtos_filial (13 registros;
--    6 deles em fev/2025: P22 a P27) e filiais 2 e 3 inexistentes no cadastro
-- ----------------------------------------------------------------------------
SELECT
    v.venda_id,
    v.data_emissao,
    v.filial_id,
    v.produto_id,
    v.qtde_vendida,
    v.valor_unitario,
    ROUND((v.qtde_vendida * v.valor_unitario)::numeric, 2) AS valor_total
FROM public.venda v
LEFT JOIN public.produtos_filial pf
    ON pf.filial_id  = v.filial_id
   AND pf.produto_id = v.produto_id
WHERE pf.produto_id IS NULL
ORDER BY v.data_emissao, v.venda_id;


-- ----------------------------------------------------------------------------
-- 3. [ERRO] Quantidade vendida fracionária para unidade_medida = 'UN' (5 linhas)
-- ----------------------------------------------------------------------------
SELECT
    venda_id,
    data_emissao,
    produto_id,
    qtde_vendida,
    unidade_medida
FROM public.venda
WHERE unidade_medida = 'UN'
  AND qtde_vendida <> FLOOR(qtde_vendida)
ORDER BY data_emissao, venda_id;


-- ----------------------------------------------------------------------------
-- 4. [ERRO] Horário de movimentação fixo ('08:00:00') em 100% das vendas
-- ----------------------------------------------------------------------------
SELECT
    horariomov,
    COUNT(*) AS qtde_vendas
FROM public.venda
GROUP BY horariomov;


-- ----------------------------------------------------------------------------
-- 5. [ERRO] Data de entrega anterior à data do pedido em pedido_compra (20 linhas)
-- ----------------------------------------------------------------------------
SELECT
    pedido_id,
    produto_id,
    data_pedido,
    data_entrega,
    (data_entrega - data_pedido) AS diferenca_dias
FROM public.pedido_compra
WHERE data_entrega < data_pedido
ORDER BY pedido_id;


-- ----------------------------------------------------------------------------
-- 6. [ERRO] Data de entrada da NF anterior à data do pedido (9 linhas)
-- ----------------------------------------------------------------------------
SELECT
    pc.pedido_id,
    pc.ordem_compra,
    pc.produto_id,
    pc.data_pedido,
    em.data_entrada,
    em.nro_nfe,
    (em.data_entrada - pc.data_pedido) AS diferenca_dias
FROM public.pedido_compra pc
JOIN public.entradas_mercadoria em
    ON em.ordem_compra = pc.ordem_compra
WHERE em.data_entrada < pc.data_pedido
ORDER BY pc.pedido_id;


-- ----------------------------------------------------------------------------
-- 7. [ERRO] Divergência entre qtde_entregue (pedido_compra) e qtde_recebida
--    (entradas_mercadoria) — ocorre em 100% dos 18 pedidos vinculados
-- ----------------------------------------------------------------------------
SELECT
    pc.pedido_id,
    pc.ordem_compra,
    pc.produto_id,
    pc.qtde_pedida,
    pc.qtde_entregue,
    em.qtde_recebida,
    (em.qtde_recebida - pc.qtde_entregue) AS diferenca_recebida_vs_entregue
FROM public.pedido_compra pc
JOIN public.entradas_mercadoria em
    ON em.ordem_compra = pc.ordem_compra
WHERE pc.qtde_entregue <> em.qtde_recebida
ORDER BY pc.ordem_compra;


-- ----------------------------------------------------------------------------
-- 8. [ERRO] Quantidade recebida na NF maior do que a quantidade pedida (7 linhas)
-- ----------------------------------------------------------------------------
SELECT
    pc.pedido_id,
    pc.ordem_compra,
    pc.produto_id,
    pc.qtde_pedida,
    em.qtde_recebida,
    (em.qtde_recebida - pc.qtde_pedida) AS excesso_recebido
FROM public.pedido_compra pc
JOIN public.entradas_mercadoria em
    ON em.ordem_compra = pc.ordem_compra
WHERE em.qtde_recebida > pc.qtde_pedida
ORDER BY pc.ordem_compra;


-- ----------------------------------------------------------------------------
-- 9. [ERRO] Entradas de mercadoria órfãs (ordem_compra 19 e 20 sem pedido
--    vinculado, enquanto pedidos 19 e 20 estão com ordem_compra = 0)
-- ----------------------------------------------------------------------------
SELECT
    em.nro_nfe,
    em.ordem_compra,
    em.produto_id,
    em.data_entrada,
    em.qtde_recebida
FROM public.entradas_mercadoria em
LEFT JOIN public.pedido_compra pc
    ON pc.ordem_compra = em.ordem_compra
WHERE pc.ordem_compra IS NULL
ORDER BY em.ordem_compra;


-- ----------------------------------------------------------------------------
-- 10. [ERRO] Pedidos sem ordem de compra (ordem_compra = 0) — 11 registros
-- ----------------------------------------------------------------------------
SELECT
    pedido_id,
    produto_id,
    data_pedido,
    ordem_compra,
    qtde_pedida,
    qtde_entregue
FROM public.pedido_compra
WHERE ordem_compra = 0
ORDER BY pedido_id;


-- ----------------------------------------------------------------------------
-- 11. [ERRO] Margem negativa em produtos_filial (preco_venda < preco_compra)
--     — 4 produtos (P1, P8, P15, P18)
-- ----------------------------------------------------------------------------
SELECT
    filial_id,
    produto_id,
    descricao,
    preco_compra,
    preco_venda,
    ROUND((preco_venda - preco_compra)::numeric, 2) AS margem_unitaria
FROM public.produtos_filial
WHERE preco_venda < preco_compra
ORDER BY produto_id;


-- ----------------------------------------------------------------------------
-- 12. [ERRO] Preço unitário na venda divergente do preco_venda cadastrado
--     em produtos_filial (20 de 20 vendas de produtos cadastrados)
-- ----------------------------------------------------------------------------
SELECT
    v.venda_id,
    v.data_emissao,
    v.produto_id,
    v.valor_unitario AS preco_na_venda,
    pf.preco_venda   AS preco_no_cadastro,
    ROUND((v.valor_unitario - pf.preco_venda)::numeric, 2) AS diferenca
FROM public.venda v
JOIN public.produtos_filial pf
    ON pf.filial_id  = v.filial_id
   AND pf.produto_id = v.produto_id
WHERE v.valor_unitario <> pf.preco_venda
ORDER BY v.venda_id;


-- ----------------------------------------------------------------------------
-- 13. [ERRO] Custo unitário da entrada divergente do preco_compra do pedido
--     (18 de 18 pedidos vinculados)
-- ----------------------------------------------------------------------------
SELECT
    pc.ordem_compra,
    pc.produto_id,
    pc.preco_compra    AS preco_no_pedido,
    em.custo_unitario  AS custo_na_nfe,
    ROUND((em.custo_unitario - pc.preco_compra)::numeric, 2) AS diferenca
FROM public.pedido_compra pc
JOIN public.entradas_mercadoria em
    ON em.ordem_compra = pc.ordem_compra
WHERE pc.preco_compra <> em.custo_unitario
ORDER BY pc.ordem_compra;


-- ----------------------------------------------------------------------------
-- 14. [ERRO] Formato incompatível e divergência de fornecedor entre
--     pedido_compra (int: 1..20) e produtos_filial/fornecedor (varchar: F1..F20)
-- ----------------------------------------------------------------------------
SELECT
    pc.pedido_id,
    pc.produto_id,
    pc.fornecedor_id                 AS fornecedor_no_pedido_int,
    'F' || pc.fornecedor_id::text    AS fornecedor_pedido_convertido,
    pf.idfornecedor                  AS fornecedor_no_produto
FROM public.pedido_compra pc
JOIN public.produtos_filial pf
    ON pf.produto_id = pc.produto_id
WHERE ('F' || pc.fornecedor_id::text) <> pf.idfornecedor
ORDER BY pc.pedido_id;