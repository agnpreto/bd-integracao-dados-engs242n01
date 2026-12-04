-- ----------------------------------------------------------------------------
-- 2.1 Total vendido em quantidade e em R$ por produto, em fevereiro de 2025
-- ----------------------------------------------------------------------------
-- Usa LEFT JOIN com produtos_filial porque há vendas em fev/2025 de produtos
-- (P22 a P27) que não constam na tabela produtos_filial; um INNER JOIN
-- ocultaria R$ 3.241,24 em vendas do período.
-- Total esperado na base: 14 produtos, somando R$ 14.093,17.

SELECT
    v.produto_id,
    COALESCE(pf.descricao, '(Sem cadastro em produtos_filial)') AS descricao_produto,
    ROUND(SUM(v.qtde_vendida)::numeric, 2) AS qtde_total_vendida,
    ROUND(SUM(v.qtde_vendida * v.valor_unitario)::numeric, 2) AS valor_total_vendido
FROM public.venda v
LEFT JOIN (
    SELECT DISTINCT produto_id, descricao
    FROM public.produtos_filial
) pf
    ON pf.produto_id = v.produto_id
WHERE v.data_emissao >= DATE '2025-02-01'
  AND v.data_emissao <  DATE '2025-03-01'
GROUP BY v.produto_id, pf.descricao
ORDER BY valor_total_vendido DESC;


-- ----------------------------------------------------------------------------
-- 2.2 Produtos requisitados e não recebidos
-- ----------------------------------------------------------------------------
-- Conforme o enunciado, uma entrada de mercadoria liga-se ao pedido de compra
-- pelo campo ordem_compra.
-- Um pedido não foi recebido quando não possui entrada correspondente em
-- entradas_mercadoria (em.ordem_compra IS NULL) ou tem ordem_compra = 0.
-- Na base atual, retorna 11 pedidos (pedido_id 19 a 29, todos com ordem_compra = 0
-- e qtde_entregue = 0).

SELECT
    pc.pedido_id,
    pc.produto_id,
    pc.descricao_produto,
    pc.ordem_compra,
    pc.data_pedido,
    pc.qtde_pedida,
    pc.qtde_entregue,
    pc.qtde_pendente
FROM public.pedido_compra pc
LEFT JOIN public.entradas_mercadoria em
    ON em.ordem_compra = pc.ordem_compra
   AND em.produto_id   = pc.produto_id
WHERE em.ordem_compra IS NULL
ORDER BY pc.data_pedido, pc.pedido_id;