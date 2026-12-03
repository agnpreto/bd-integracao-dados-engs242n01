
-- ----------------------------------------------------------------------------
-- 3.1 Vendas de fevereiro de 2025 com produto concatenado e data DD/MM/YYYY
-- ----------------------------------------------------------------------------
SELECT
    CASE
        WHEN pf.descricao IS NOT NULL AND TRIM(pf.descricao) <> ''
            THEN v.produto_id || ' - ' || pf.descricao
        ELSE v.produto_id
    END AS "Produto",
    ROUND(v.qtde_vendida::numeric, 2) AS "Qtde Vendida",
    ROUND((v.qtde_vendida * v.valor_unitario)::numeric, 2) AS "Valor Total (R$)",
    TO_CHAR(v.data_emissao, 'DD/MM/YYYY') AS "Data Emissão"
FROM public.venda v
LEFT JOIN (
    SELECT DISTINCT produto_id, descricao
    FROM public.produtos_filial
) pf
    ON pf.produto_id = v.produto_id
WHERE v.data_emissao >= DATE '2025-02-01'
  AND v.data_emissao <  DATE '2025-03-01'
ORDER BY v.data_emissao, v.venda_id;


-- ----------------------------------------------------------------------------
-- 3.2 Produtos requisitados e não recebidos — mais de 10 vezes no período
-- ----------------------------------------------------------------------------
/*
INTERPRETAÇÃO DE "MAIS DE 10 VEZES NO PERÍODO":
Há duas interpretações possíveis para "requisitados mais de 10 vezes":
  1) Frequência de pedidos distintos (COUNT(*) > 10 por produto):
     Na base fornecida (pedido_compra), cada produto aparece no máximo 2 vezes
     ao todo (P12 a P20 têm 2 pedidos; P1 a P11 têm 1 pedido). Logo, filtrar
     por COUNT(*) > 10 retornaria 0 linhas.
  2) Quantidade de unidades requisitadas (qtde_pedida > 10):
     Alinha-se diretamente ao exemplo do enunciado:
       Produto            | Qtde Requisitada | Data Solicitação
       12345 - Detergente | 15               | 01/01/2025
     Além disso, entre os 11 pedidos não recebidos (pedidos 19 a 29), apenas
     os pedidos 19 (20 un), 20 (25 un) e 21 (12 un) possuem qtde_pedida > 10,
     enquanto os pedidos 22 a 29 têm entre 2 e 9 unidades — padrão claramente
     construído para esse filtro.

Portanto, adotamos qtde_pedida > 10 (e mantemos também a alternativa comentada
para todos os pedidos do período de fev/2025, independente de recebimento).
*/

-- Versão A: Produtos requisitados e não recebidos com qtde_pedida > 10
SELECT
    CASE
        WHEN pc.descricao_produto IS NOT NULL AND TRIM(pc.descricao_produto) <> ''
            THEN pc.produto_id || ' - ' || pc.descricao_produto
        ELSE pc.produto_id
    END AS "Produto",
    pc.qtde_pedida AS "Qtde Requisitada",
    TO_CHAR(pc.data_pedido, 'DD/MM/YYYY') AS "Data Solicitação"
FROM public.pedido_compra pc
LEFT JOIN public.entradas_mercadoria em
    ON em.ordem_compra = pc.ordem_compra
   AND em.produto_id   = pc.produto_id
WHERE em.ordem_compra IS NULL
  AND pc.qtde_pedida > 10
ORDER BY pc.data_pedido, pc.produto_id;

-- Versão B (referência): Todos os produtos requisitados em fev/2025 com qtde_pedida > 10
/*
SELECT
    CASE
        WHEN pc.descricao_produto IS NOT NULL AND TRIM(pc.descricao_produto) <> ''
            THEN pc.produto_id || ' - ' || pc.descricao_produto
        ELSE pc.produto_id
    END AS "Produto",
    pc.qtde_pedida AS "Qtde Requisitada",
    TO_CHAR(pc.data_pedido, 'DD/MM/YYYY') AS "Data Solicitação"
FROM public.pedido_compra pc
WHERE pc.data_pedido >= DATE '2025-02-01'
  AND pc.data_pedido <  DATE '2025-03-01'
  AND pc.qtde_pedida > 10
ORDER BY pc.data_pedido, pc.produto_id;
*/


-- ----------------------------------------------------------------------------
-- 3.3 Trigger: gerar automaticamente novo idfornecedor em produtos_filial
--     relacionado à tabela fornecedor
-- ----------------------------------------------------------------------------
-- Comportamento:
--   - Ao inserir um produto em public.produtos_filial com idfornecedor NULL
--     ou vazio, a função calcula o próximo código sequencial no padrão 'F<n>'
--     com base na tabela public.fornecedor (ex.: F20 -> F21), cadastra esse
--     novo fornecedor em public.fornecedor (garantindo a integridade da FK)
--     e atribui o novo idfornecedor ao registro inserido em produtos_filial.
--   - Caso um idfornecedor seja informado manualmente e ainda não exista em
--     public.fornecedor, também o registra para evitar violação de FK.

CREATE OR REPLACE FUNCTION public.fn_gerar_idfornecedor_produto()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_proximo_num INTEGER;
    v_novo_id     VARCHAR(25);
BEGIN
    IF NEW.idfornecedor IS NULL OR TRIM(NEW.idfornecedor) = '' THEN
        SELECT COALESCE(
            MAX(CAST(SUBSTRING(idfornecedor FROM '[0-9]+$') AS INTEGER)),
            0
        ) + 1
        INTO v_proximo_num
        FROM public.fornecedor
        WHERE idfornecedor ~ '^F[0-9]+$';

        v_novo_id := 'F' || v_proximo_num;

        INSERT INTO public.fornecedor (idfornecedor, razao_social)
        VALUES (v_novo_id, 'Fornecedor ' || v_proximo_num || ' LTDA')
        ON CONFLICT (idfornecedor) DO NOTHING;

        NEW.idfornecedor := v_novo_id;
    ELSE
        INSERT INTO public.fornecedor (idfornecedor, razao_social)
        VALUES (NEW.idfornecedor, 'Fornecedor ' || NEW.idfornecedor || ' (Auto)')
        ON CONFLICT (idfornecedor) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_gerar_idfornecedor_produto ON public.produtos_filial;

CREATE TRIGGER trg_gerar_idfornecedor_produto
BEFORE INSERT ON public.produtos_filial
FOR EACH ROW
EXECUTE FUNCTION public.fn_gerar_idfornecedor_produto();

-- Teste manual (descomentar para validar no PostgreSQL):
/*
INSERT INTO public.produtos_filial
    (filial_id, produto_id, descricao, estoque, preco_unitario, preco_compra, preco_venda, idfornecedor)
VALUES
    (1, 'P99', 'Produto Teste Trigger', 10, 50.00, 30.00, 75.00, NULL);

SELECT * FROM public.produtos_filial WHERE produto_id = 'P99';
SELECT * FROM public.fornecedor WHERE idfornecedor = 'F21';
*/