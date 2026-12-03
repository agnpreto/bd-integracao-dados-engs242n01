# Parte 1 — Implantação e Importação dos Dados

## 1. Erros encontrados no DDL original (`sql/01_ddl_enunciado.sql`)

| Tabela | Erro encontrado | Correção aplicada |
| --- | --- | --- |
| `entradas_mercadoria` | A chave primária referencia a coluna `ordem_compra`, mas a coluna não foi declarada na tabela. | Adicionada a coluna `ordem_compra float8 DEFAULT 0 NOT NULL`. |
| `produtos_filial` | Falta vírgula entre `idfonecedor int4 NULL` e `CONSTRAINT produtos_filial_pkey`. | Adicionada a vírgula. |
| `produtos_filial` | Erros de digitação nos nomes das colunas: `decricao` e `idfonecedor`. | Renomeadas para `descricao` e `idfornecedor`. |
| `produtos_filial` | A coluna `idfornecedor` foi definida como `int4`, mas os valores na planilha são códigos alfanuméricos (`F1` a `F20`). | Alterado o tipo para `varchar(25)` e adicionada FK para `fornecedor(idfornecedor)`. |
| `produtos_filial` | A PK referencia `idproduto`, porém a coluna na tabela chama-se `produto_id`, e `filial_id` estava como `NULL`. | Ajustada a PK para `(filial_id, produto_id)` e `filial_id` alterado para `NOT NULL`. |
| `produtos_filial` | Valores `DEFAULT '0'` (texto) atribuídos a colunas `float8`. | Ajustados para `DEFAULT 0`. |
| `fornecedor` | Erro de digitação na coluna `idforncedor`. | Renomeada para `idfornecedor`. |
| `fornecedor` | A PK inclui `idproduto`, coluna inexistente na tabela `fornecedor`. | Ajustada a PK para `(idfornecedor)`. |

---

## 2. Erros encontrados no script de importação (`scripts/importar.py`)

1. **Conversão de datas quebrada (`excel_para_data`)**:
   - O `pandas.read_excel()` já importa as datas do Excel como objetos `pd.Timestamp`, e não como inteiros seriais.
   - A função tentava executar `int(valor)`, lançando exceção silenciosa e retornando `None` para **todas as datas**.
   - **Impacto**:
     - `venda`: `data_emissao` é `NOT NULL`, logo **0 de 33 linhas** eram inseridas.
     - `pedido_compra` e `entradas_mercadoria`: todas as linhas entravam com `data_pedido`, `data_entrega` e `data_entrada` iguais a `NULL`.
   - **Correção**: A função foi reescrita para tratar `pd.Timestamp`, `datetime`, `date`, strings e seriais numéricos.

2. **Contagem falsa de registros inseridos**:
   - O script imprimia `len(df)` mesmo quando os `INSERT`s falhavam e sofriam `conn.rollback()`.
   - **Correção**: Passou a somar `cur.rowcount` e executar um `SELECT COUNT(*)` final por tabela.

3. **Senha exposta no código**:
   - A senha do banco estava hardcoded (`"1234"`).
   - **Correção**: Substituída por leitura via variáveis de ambiente (`os.getenv`).

4. **Colunas residuais na aba `pedido_compra`**:
   - A planilha possui 11 colunas extras sem cabeçalho (`Unnamed: 12` a `Unnamed: 22`) com dados duplicados/deslocados a partir da linha 21. O slice `df.iloc[:, :12]` foi mantido e documentado para validação com o cliente na Parte 4.

---

## 3. Conferência da carga (Planilha vs. Banco)

| Tabela | Linhas na planilha | Antes da correção (script original) | Depois da correção |
| --- | :---: | :---: | :---: |
| `fornecedor` | 20 | 20 | 20 |
| `produtos_filial` | 20 | 20 | 20 |
| `pedido_compra` | 29 | 29 *(todas as datas `NULL`)* | 29 *(datas válidas)* |
| `entradas_mercadoria` | 20 | 20 *(todas as datas `NULL`)* | 20 *(datas válidas)* |
| `venda` | 33 | 0 *(falha `NOT NULL` em `data_emissao`)* | 33 *(datas válidas)* |