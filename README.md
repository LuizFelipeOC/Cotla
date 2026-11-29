<p align="center">
  <img src="docs/banner.png" alt="Cotla: sua carteira de investimentos organizada e sob controle">
</p>

App iOS para acompanhar a carteira de investimentos em um só lugar: ações, FIIs, ETFs, cripto, Tesouro Direto e renda fixa, com as contas que o investidor brasileiro precisa, de preço médio e proventos até IOF e imposto de renda.

## Telas

<p align="center">
  <img src="docs/screenshots/01-boas-vindas.png" width="190" alt="Boas-vindas">
  <img src="docs/screenshots/04-carteira.png" width="190" alt="Carteira">
  <img src="docs/screenshots/06-desempenho.png" width="190" alt="Desempenho: carteira x CDI, Ibovespa e IFIX">
  <img src="docs/screenshots/07-metas.png" width="190" alt="Metas e onde aportar">
</p>
<p align="center">
  <img src="docs/screenshots/02-ativos.png" width="190" alt="Ativos">
  <img src="docs/screenshots/03-detalhe-do-ativo.png" width="190" alt="Detalhe do ativo">
  <img src="docs/screenshots/05-renda-fixa.png" width="190" alt="Renda fixa com IOF e IR">
</p>

<sub>Telas com uma carteira de demonstração.</sub>

## O que o Cotla faz

### Cotações
- Busca de ações, FIIs e ETFs da B3, cripto e títulos do Tesouro.
- Tela de cada ativo com gráfico de preço por período e histórico de proventos.

### Carteira
- Patrimônio, valor investido, variação e rentabilidade, com a divisão da carteira por categoria num gráfico de rosca.
- Compras com data, quantidade e custos de corretagem, que entram no preço médio.
- Vendas com lucro ou prejuízo pela regra do preço médio, histórico de operações por ativo e posições encerradas guardadas com o lucro realizado.

### Proventos
- Proventos recebidos calculados pelas cotas que você tinha em cada data com, inclusive depois de vendas.
- Lista dos proventos anunciados que ainda vão cair na conta, com data com e data de pagamento.

### Renda fixa
- CDB, LC, LCI, LCA, debênture e debênture incentivada.
- Pós-fixado (% do CDI ou CDI + taxa) e prefixado, rendendo por dia útil com o CDI diário do Banco Central.
- Valor líquido de verdade: IOF regressivo nos primeiros 30 dias, IR pela tabela regressiva e as isenções de cada produto.
- Vencimento (o título para de render e é pago), estimativa do valor no vencimento e resgate parcial para títulos com liquidez diária.

### Desempenho
- Gráfico da carteira lado a lado com CDI, Ibovespa e IFIX desde a primeira compra.
- Comparação de cada compra com o mesmo valor aplicado no CDI, com a rentabilidade em "% do CDI".

### Metas e aporte
- Metas de alocação por categoria e quanto colocar em cada uma no aporte do mês, sem precisar vender nada para rebalancear.

### Conta e nuvem
- Conta com e-mail e senha. A carteira fica salva na nuvem e aparece em qualquer aparelho.
- Funciona sem internet: as alterações sobem quando a conexão voltar.

## De onde vêm os dados

- Cotações, histórico de preços e proventos: [brapi](https://brapi.dev).
- CDI diário: Banco Central do Brasil.

Os valores são estimativas para acompanhamento e não são recomendação de investimento.

## Próximos passos

- Imposto de renda sobre vendas de ações e FIIs, com o DARF do mês.
- Renda fixa IPCA+.
- Notificações de data com, pagamento de proventos e vencimentos.
- Widget com o patrimônio na tela inicial.

## Licença

Todos os direitos reservados. Veja [LICENSE](LICENSE).
