# Auditoria de qualidade dos campos

Contagens consultadas no Databricks diretamente na origem antes da reorganização. As verificações de conversão usam TRY_CAST apenas para diagnóstico. A comparação numérica usa a coerção do Databricks entre a origem e o tipo Bronze.

| Entidade | Linhas | Ocorrências com contagem positiva | Verificações com resultado zero |
|---|---:|---|---|
| person_address | 19614 | — | addressid nulo<br>addressid conversão falhou<br>addressid alterado numericamente<br>city nulo<br>city vazio<br>city espaços<br>stateprovinceid nulo<br>stateprovinceid conversão falhou<br>stateprovinceid alterado numericamente<br>stateprovinceid órfão |
| person_countryregion | 238 | countryregioncode nulo = 1 | countryregioncode vazio<br>countryregioncode espaços<br>name nulo<br>name vazio<br>name espaços |
| person_person | 19972 | middlename nulo = 8499 | businessentityid nulo<br>businessentityid conversão falhou<br>businessentityid alterado numericamente<br>firstname nulo<br>firstname vazio<br>firstname espaços<br>middlename vazio<br>middlename espaços<br>lastname nulo<br>lastname vazio<br>lastname espaços |
| person_stateprovince | 181 | — | stateprovinceid nulo<br>stateprovinceid conversão falhou<br>stateprovinceid alterado numericamente<br>name nulo<br>name vazio<br>name espaços<br>countryregioncode nulo<br>countryregioncode vazio<br>countryregioncode espaços<br>countryregioncode órfão |
| production_product | 504 | productsubcategoryid nulo = 209 | productid nulo<br>productid conversão falhou<br>productid alterado numericamente<br>name nulo<br>name vazio<br>name espaços<br>productnumber nulo<br>productnumber vazio<br>productnumber espaços<br>productsubcategoryid conversão falhou<br>productsubcategoryid alterado numericamente<br>productsubcategoryid órfão |
| production_productcategory | 4 | — | productcategoryid nulo<br>productcategoryid conversão falhou<br>productcategoryid alterado numericamente<br>name nulo<br>name vazio<br>name espaços |
| production_productsubcategory | 37 | — | productsubcategoryid nulo<br>productsubcategoryid conversão falhou<br>productsubcategoryid alterado numericamente<br>productcategoryid nulo<br>productcategoryid conversão falhou<br>productcategoryid alterado numericamente<br>name nulo<br>name vazio<br>name espaços<br>productcategoryid órfão |
| sales_creditcard | 19118 | — | creditcardid nulo<br>creditcardid conversão falhou<br>creditcardid alterado numericamente<br>cardtype nulo<br>cardtype vazio<br>cardtype espaços |
| sales_customer | 19820 | personid nulo = 701<br>storeid nulo = 18484 | customerid nulo<br>customerid conversão falhou<br>customerid alterado numericamente<br>personid conversão falhou<br>personid alterado numericamente<br>storeid conversão falhou<br>storeid alterado numericamente<br>cliente sem pessoa e loja<br>personid órfão<br>storeid órfão |
| sales_salesorderheadersalesreason | 27647 | — | salesorderid nulo<br>salesorderid conversão falhou<br>salesorderid alterado numericamente<br>salesreasonid nulo<br>salesreasonid conversão falhou<br>salesreasonid alterado numericamente<br>salesorderid órfão<br>salesreasonid órfão |
| sales_salesorderdetail | 121317 | — | salesorderid nulo<br>salesorderid conversão falhou<br>salesorderid alterado numericamente<br>salesorderdetailid nulo<br>salesorderdetailid conversão falhou<br>salesorderdetailid alterado numericamente<br>productid nulo<br>productid conversão falhou<br>productid alterado numericamente<br>orderqty nulo<br>orderqty conversão falhou<br>orderqty alterado numericamente<br>unitprice nulo<br>unitprice conversão falhou<br>unitprice alterado numericamente<br>unitpricediscount nulo<br>unitpricediscount conversão falhou<br>unitpricediscount alterado numericamente<br>quantidade <= 0<br>preço <= 0<br>desconto fora de 0..1<br>salesorderid órfão<br>productid órfão |
| sales_salesorderheader | 31465 | creditcardid nulo = 1131 | salesorderid nulo<br>salesorderid conversão falhou<br>salesorderid alterado numericamente<br>orderdate nulo<br>orderdate conversão falhou<br>customerid nulo<br>customerid conversão falhou<br>customerid alterado numericamente<br>shiptoaddressid nulo<br>shiptoaddressid conversão falhou<br>shiptoaddressid alterado numericamente<br>creditcardid conversão falhou<br>creditcardid alterado numericamente<br>status nulo<br>status conversão falhou<br>status alterado numericamente<br>onlineorderflag nulo<br>onlineorderflag conversão falhou<br>onlineorderflag alterado numericamente<br>status inválido<br>data fora ISO<br>customerid órfão<br>shiptoaddressid órfão<br>creditcardid órfão |
| sales_salesreason | 10 | — | salesreasonid nulo<br>salesreasonid conversão falhou<br>salesreasonid alterado numericamente<br>name nulo<br>name vazio<br>name espaços<br>reasontype nulo<br>reasontype vazio<br>reasontype espaços |
| sales_store | 701 | name espaços = 4 | businessentityid nulo<br>businessentityid conversão falhou<br>businessentityid alterado numericamente<br>name nulo<br>name vazio |

Schemas de destino visíveis — analytics.

A inspeção de concessões do catálogo não confirmou criação de schema.

## Tratamentos e impacto

| Entidade | Decisão |
|---|---|
| País | A Bronze preserva as 238 linhas. A Silver mantém 237 códigos válidos e exclui apenas Namibia. As 181 linhas de estados possuem país correspondente. |
| Pessoa | Os 8.499 nomes do meio nulos são opcionais. A Silver concatena apenas os componentes presentes. |
| Produto | Os 209 produtos sem subcategoria permanecem no cadastro. A hierarquia opcional permanece nula. |
| Cliente | Mantive 701 clientes sem pessoa e 18.484 sem loja. Nenhum cliente carece de ambos os vínculos. A presença de loja define a classificação corporativa. |
| Loja | A Bronze aplica TRIM aos nomes. Quatro nomes da origem tinham espaços nas extremidades. |
| Cabeçalho | Os 1.131 pedidos sem cartão mantêm seus itens. A Silver usa a chave -1 e a Gold apresenta “Não informado”. |
| Itens | Nenhuma quantidade ou preço não positivo, taxa fora de 0 a 1 ou perda numérica foi detectada. O cálculo financeiro permanece em DECIMAL. |
| Motivos | O par pedido e motivo permanece no grão original. A Silver prepara um membro sintético só para pedidos sem associação. |

As chaves naturais e compostas são verificadas nos testes dbt de origem. As contagens de órfãos usam somente relacionamentos com chave estrangeira preenchida. Os testes de não nulidade da Bronze distinguem os campos obrigatórios dos campos opcionais.

Mantive um único schema de materialização para preservar os contratos existentes. A criação de três schemas separados depende da confirmação da interpretação do enunciado e de permissões adequadas.
