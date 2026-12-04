-- DDL corrigido para PostgreSQL
-- 1. entradas_mercadoria: adicionada a coluna ordem_compra (usada na PK e no vínculo com pedido_compra).
-- 2. produtos_filial:
--    - adicionada vírgula ausente antes da CONSTRAINT;
--    - corrigidos typos: decricao -> descricao, idfonecedor -> idfornecedor;
--    - corrigido tipo de idfornecedor: int4 -> varchar(25) (os dados são 'F1'..'F20');
--    - corrigida referência na PK: idproduto -> produto_id;
--    - alterado filial_id para NOT NULL (obrigatório por compor a PK);
--    - ajustados defaults numéricos ('0' -> 0).
-- 3. fornecedor:
--    - corrigido typo: idforncedor -> idfornecedor;
--    - removida coluna inexistente idproduto da PK.

DROP TABLE IF EXISTS public.venda;
DROP TABLE IF EXISTS public.entradas_mercadoria;
DROP TABLE IF EXISTS public.pedido_compra;
DROP TABLE IF EXISTS public.produtos_filial;
DROP TABLE IF EXISTS public.fornecedor;

CREATE TABLE public.fornecedor (
    idfornecedor varchar(25) NOT NULL,
    razao_social varchar(255) NOT NULL,
    CONSTRAINT fornecedor_pkey PRIMARY KEY (idfornecedor)
);

CREATE TABLE public.produtos_filial (
    filial_id int4 NOT NULL,
    produto_id varchar(255) NOT NULL,
    descricao varchar(255) NOT NULL,
    estoque float8 DEFAULT 0 NOT NULL,
    preco_unitario float8 DEFAULT 0 NOT NULL,
    preco_compra float8 DEFAULT 0 NOT NULL,
    preco_venda float8 DEFAULT 0 NOT NULL,
    idfornecedor varchar(25) NULL,
    CONSTRAINT produtos_filial_pkey PRIMARY KEY (filial_id, produto_id),
    CONSTRAINT fk_produtos_fornecedor FOREIGN KEY (idfornecedor)
        REFERENCES public.fornecedor (idfornecedor)
);

CREATE TABLE public.pedido_compra (
    pedido_id float8 DEFAULT 0 NOT NULL,
    data_pedido date NULL,
    item float8 DEFAULT 0 NOT NULL,
    produto_id varchar(25) DEFAULT '0' NOT NULL,
    descricao_produto varchar(255) NULL,
    ordem_compra float8 DEFAULT 0 NOT NULL,
    qtde_pedida float8 NULL,
    filial_id int4 NULL,
    data_entrega date NULL,
    qtde_entregue float8 DEFAULT 0 NOT NULL,
    qtde_pendente float8 DEFAULT 0 NOT NULL,
    preco_compra float8 DEFAULT 0 NULL,
    fornecedor_id int4 DEFAULT 0 NULL,
    CONSTRAINT pedido_compra_pkey PRIMARY KEY (pedido_id, produto_id, item)
);

CREATE TABLE public.entradas_mercadoria (
    data_entrada date NULL,
    nro_nfe varchar(255) NOT NULL,
    item float8 DEFAULT 0 NOT NULL,
    produto_id varchar(25) DEFAULT '0' NOT NULL,
    descricao_produto varchar(255) NULL,
    ordem_compra float8 DEFAULT 0 NOT NULL,
    qtde_recebida float8 NULL,
    filial_id int4 NULL,
    custo_unitario numeric(12, 4) DEFAULT 0 NOT NULL,
    CONSTRAINT entradas_mercadoria_pkey PRIMARY KEY (ordem_compra, item, produto_id, nro_nfe)
);

CREATE TABLE public.venda (
    venda_id int8 NOT NULL,
    data_emissao date NOT NULL,
    horariomov varchar(8) DEFAULT '00:00:00' NOT NULL,
    produto_id varchar(25) DEFAULT '' NOT NULL,
    qtde_vendida float8 NULL,
    valor_unitario numeric(12, 4) DEFAULT 0 NOT NULL,
    filial_id int8 DEFAULT 1 NOT NULL,
    item int4 DEFAULT 0 NOT NULL,
    unidade_medida varchar(3) NULL,
    CONSTRAINT pk_consumo PRIMARY KEY (filial_id, venda_id, data_emissao, produto_id, item, horariomov)
);