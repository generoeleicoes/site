# Gênero e eleições na América do Sul: método e resultados

Amanda Simões e Vitória Santos (PPGCP/UFPE), dezembro de 2026

Esta pasta reúne a parte de *text as data* do site (https://generoeleicoes.github.io/site/): a contagem por dicionário, o filtro de falsos positivos com LLM, as validações e os mapas.

## Como está organizada

| Pasta | Conteúdo |
| --- | --- |
| `scripts/` | Os três scripts em R, na ordem em que devem ser rodados |
| `dados/` | Dicionário, contagens, classificações e validações (CSV com `;`, UTF-8) |
| `figuras/` | Os seis mapas de calor |
| `textos/` | Texto de método e legendas dos mapas para o site |

Os PDFs dos planos (`fontes/`) e o texto extraído (`texto/`) estão na pasta da Vitória no Drive. Para rodar o script 01, copie `fontes/` para dentro desta pasta.

## Scripts

Rodar sempre a partir desta pasta (no RStudio: Session > Set Working Directory > Choose Directory).

1. **`01_dicionario.R`**: extrai o texto dos PDFs, conta os termos de cada tema e compara com a codificação manual. Precisa do `pdftotext` (Poppler).
2. **`02_classificar_llm.R`**: classifica cada ocorrência do dicionário com um LLM (pacote acR, modelo gpt-oss-120b pelo Groq), valida e gera a contagem final. A classificação já foi feita; o resultado está em `dados/15_classificacao_llm.csv`, e as partes 5 a 8 rodam a partir dele, sem chave de API.
3. **`03_mapas_de_calor.R`**: gera os seis mapas a partir de `dados/18_contagem_sem_falsos_positivos.csv`.

## Dados

| Arquivo | O que é |
| --- | --- |
| `06_dicionario.csv` | Termos de cada tema (expressões regulares), versões 1 e 2 |
| `09_validacao_trechos.csv` | As 101 propostas codificadas à mão pela Vitória |
| `10` a `13` | Contagem por documento e por candidatura e validação do dicionário (script 01) |
| `14_auditoria_falsos_positivos.csv` | As 365 ocorrências do dicionário, com contexto |
| `14b_ocorrencias_em_indice.csv` | As 13 ocorrências no sumário dos planos, retiradas da contagem |
| `15_padrao_ouro_vitoria.csv` | As 127 ocorrências que caem dentro das propostas codificadas à mão |
| `15_classificacao_llm.csv` | Classificação do LLM das 352 ocorrências |
| `16_revisao_amanda_binaria.xlsx` | Revisão às cegas de 30 ocorrências |
| `17_validacao_llm_vs_vitoria.csv` | Comparação do LLM com a codificação da Vitória |
| `17b_validacao_falsos_positivos.csv` | Comparação do LLM com a revisão às cegas |
| `17c_adjudicacao.csv` | As duas decisões corrigidas na adjudicação, com justificativa |
| `18_contagem_sem_falsos_positivos.csv` | Contagem final por candidatura e tema |

## Resultados principais

- **Dicionário, falsos negativos:** a versão 1 acerta a presença do tema em 46 de 48 cruzamentos candidatura × tema (kappa = 0,87), mas encontra termos em 58 das 101 propostas codificadas. A versão 2 chega a 85 de 101, mas foi ajustada sobre os mesmos trechos.
- **Sumário:** 13 ocorrências estavam no sumário (12 no plano de Flávio Bolsonaro) e repetiam propostas do corpo do plano.
- **LLM contra a codificação da Vitória:** 91,3% de concordância nas 127 ocorrências. Em 8 das 11 discordâncias, o termo estava numa frase descritiva da mesma página, e não na proposta.
- **Revisão às cegas:** 80% de concordância (kappa = 0,50) em 30 ocorrências. Na adjudicação, o LLM estava certo em 4 das 6 discordâncias.
- **Precisão do dicionário:** 11 falsos positivos em 352 ocorrências (0,97). Por tema: violência 0,97, trabalho 0,92, cuidado 0,96, política 0,91; saúde, LGBTQIA+, escola e interseccional, 1,00.

## Decisões de método

- No caso de Keiko Fujimori, entra só o plano registrado no JNE; a versão "reforzada" repete o mesmo texto.
- No tema cuidado, contam políticas de cuidado em geral, inclusive de idosos. "Primeira infância" como etapa de ensino ("da primeira infância ao ensino superior") é falso positivo.
- "Página" é sempre a página do arquivo PDF, não o número impresso.
- O LLM foi usado para filtrar a contagem do dicionário, não para substituir a codificação manual das propostas, que continua sendo a base do site.

## Referências

GENTZKOW, Matthew; KELLY, Bryan; TADDY, Matt. Text as data. *Journal of Economic Literature*, v. 57, n. 3, p. 535-574, 2019.

HENRIQUE, Anderson. *acR: análise de conteúdo em R*. Versão 0.6.1. 2026. Disponível em: https://github.com/andersonheri/acR.
