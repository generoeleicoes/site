# Gênero e eleições na América do Sul
# 02. Filtro de falsos positivos do dicionário com um LLM
#
# Amanda Simões (PPGCP/UFPE), dezembro de 2026
#
# O dicionário (01_dicionario.R) conta palavras. Uma palavra de gênero pode
# aparecer em outro sentido ("Paridad de Poder Adquisitivo", "acoso contra los
# migrantes"). Aqui cada ocorrência do dicionário é lida por um LLM, que decide
# se o termo está sendo usado no sentido do tema. A classificação é validada
# contra a codificação manual da Vitória e contra uma revisão minha, às cegas.
#
# Pacote acR (Anderson Henrique, versão 0.6.1): https://github.com/andersonheri/acR
# Modelo: openai/gpt-oss-120b, pelo Groq. Classificação feita entre 4 e 7/12/2026.
#
# A classificação já foi feita e o resultado está em dados/15_classificacao_llm.csv.
# Não é preciso rodar as Partes 3 e 4 de novo para ver os resultados; elas
# exigem uma chave de API do Groq no .Renviron (GROQ_API_KEY=...).
#
# Rodar a partir da pasta principal do projeto.

# ============================================================================
# PARTE 0. Pacotes
# ============================================================================
# install.packages(c("remotes", "ellmer", "openxlsx", "readr", "dplyr", "tidyr", "stringr"))
# remotes::install_github("andersonheri/acR")

library(acR)
library(ellmer)
library(readr)
library(dplyr)
library(tidyr)
library(stringr)

# ============================================================================
# PARTE 1. Corpus: cada ocorrência do dicionário é um documento
# ============================================================================
# 14_auditoria_falsos_positivos.csv tem as 365 ocorrências encontradas pelo
# dicionário (versão 2), com 300 caracteres de contexto de cada lado.
temas <- c(
  violencia      = "Violência contra mulheres",
  trabalho       = "Trabalho e renda das mulheres",
  cuidado        = "Cuidado, maternidade e primeira infância",
  saude          = "Saúde e direitos sexuais e reprodutivos",
  politica       = "Mulheres na política e no poder",
  lgbt           = "Diversidade sexual e de gênero (LGBTQIA+)",
  escola         = "Gênero na educação",
  interseccional = "Mulheres negras, indígenas, rurais e com deficiência"
)

ocorrencias <- read_delim("dados/14_auditoria_falsos_positivos.csv", delim = ";",
                          locale = locale(encoding = "UTF-8"), show_col_types = FALSE) |>
  mutate(texto = paste0(
    "TEMA: ", temas[tema_id], "\n",
    "TERMO ENCONTRADO: ", termo_encontrado, "\n",
    "TRECHO DO PLANO DE GOVERNO (o termo está entre colchetes): ", contexto
  ))

# Ocorrências no sumário (termo seguido de pontilhado e número de página)
# repetem propostas que aparecem de novo no corpo do plano. Saem antes da
# classificação: 13 casos, 12 no plano de Flávio Bolsonaro (pp. 3-7) e 1 no
# de Sánchez (p. 9). Ficam 352.
ocorrencias <- ocorrencias |>
  mutate(indice = str_detect(contexto, "\\][^\\[\\]]{0,60}?\\.{6,}"))
count(ocorrencias, indice)
write_excel_csv2(filter(ocorrencias, indice) |> select(-texto),
                 "dados/14b_ocorrencias_em_indice.csv")
ocorrencias <- filter(ocorrencias, !indice)

corpus <- ac_corpus(ocorrencias, text = texto, docid = id_ocorrencia,
                    meta = c(candidato_id, documento, pagina_pdf, tema_id, termo_encontrado))

# ============================================================================
# PARTE 2. Livro de códigos
# ============================================================================
# Os exemplos são inventados, para não coincidirem com trechos do corpus.
cb <- ac_qual_codebook(
  name = "falsos_positivos_genero_v3",
  instructions = paste(
    "Cada texto traz um TEMA, um TERMO encontrado por um dicionário e o TRECHO",
    "de um plano de governo (Brasil, Colômbia ou Peru, 2026) em que o termo aparece",
    "entre colchetes. Decida se, NESSE trecho, o termo está sendo usado para falar",
    "do TEMA indicado. Julgue só o uso do termo entre colchetes.",
    "O trecho pode estar em português ou espanhol.",
    "Atenção: planos de governo costumam listar propostas em tópicos, sem verbo.",
    "Um tópico ou título que nomeia um programa, medida ou política a ser adotada",
    "É um compromisso, mesmo sem 'vamos' ou 'propomos'.",
    "No TEMA Cuidado, contam políticas de cuidado (creches, licenças, cuidadoras e",
    "cuidadores, sistemas de cuidado, inclusive de idosos e pessoas com deficiência).",
    "'Primeira infância' só conta quando se refere a cuidado ou atenção à criança",
    "pequena; quando só marca o início de uma etapa de ensino ('da primeira infância",
    "ao ensino superior'), é falso positivo."
  ),
  categories = list(
    compromisso = list(
      label = "Compromisso sobre o tema",
      definition = paste(
        "O termo é usado no sentido do TEMA e o trecho propõe uma ação, programa ou",
        "medida futura, seja em frase completa ('vamos criar'), seja como tópico ou",
        "título de uma lista de propostas ('Bolsa-cuidadora', 'Delegacias 24h')."
      ),
      examples_pos = c(
        "TEMA: Violência contra mulheres. Abriremos [delegacias da mulher] 24 horas em todas as capitais.",
        "TEMA: Cuidado. • Auxílio-[creche] para mães estudantes • Cuidado domiciliar para idosos"
      ),
      examples_neg = c(
        "TEMA: Violência contra mulheres. Em 2025 foram registrados 1.200 casos de [violência doméstica] no estado."
      )
    ),
    mencao = list(
      label = "Menção ao tema, sem compromisso",
      definition = paste(
        "O termo é usado no sentido do TEMA, mas o trecho só descreve, diagnostica,",
        "cita dados, conta o que já foi feito, cita lei ou decisão existente ou opina,",
        "sem propor ação futura."
      ),
      examples_pos = c(
        "TEMA: Violência contra mulheres. Em 2025 foram registrados 1.200 casos de [violência doméstica] no estado.",
        "TEMA: Saúde. Nosso governo anterior reduziu a [mortalidade materna] em 10%."
      ),
      examples_neg = c(
        "TEMA: Mulheres na política. • [Paridade] nas listas de candidaturas ao legislativo"
      )
    ),
    falso_positivo = list(
      label = "Falso positivo",
      definition = paste(
        "O termo NÃO está sendo usado no sentido do TEMA: tem outro significado",
        "(econômico, técnico, jurídico geral) ou fala de outro grupo ou de outra",
        "política, sem relação com mulheres, gênero ou com a definição do TEMA."
      ),
      examples_pos = c(
        "TEMA: Mulheres na política. Manteremos a [paridade] cambial para proteger as exportações.",
        "TEMA: Violência contra mulheres. Programa contra o [assédio] escolar entre estudantes do ensino médio.",
        "TEMA: Cuidado. Ensino público de qualidade da [primeira infância] à pós-graduação."
      ),
      examples_neg = c(
        "TEMA: Cuidado. Ampliaremos as [creches] para que as mães possam trabalhar."
      )
    )
  )
)
cb

# ============================================================================
# PARTE 3. Parâmetros e retomada
# ============================================================================
# Cada ocorrência é classificada três vezes (self-consistency): uma rodada
# principal com temperatura 0 e duas extras com 0,3. A concordância entre as
# três dá o grau de confiança de cada decisão.
chat      <- chat_groq(model = "openai/gpt-oss-120b")
K         <- 3L
TEMP      <- 0.3
MAIN_TEMP <- 0

# O plano gratuito do Groq tem cota diária, então a classificação foi feita em
# várias sessões, com checkpoint. O acR só reaproveita o checkpoint se a
# "assinatura" dos parâmetros for igual; como o livro de códigos guarda a hora
# em que foi criado, ela muda a cada sessão. Esta função faz uma cópia de
# segurança, apaga as classificações que falharam (para serem refeitas) e
# atualiza a assinatura. "anthropic/claude-sonnet-4-5" é o valor padrão do
# argumento model do acR, que entra na assinatura mesmo quando se usa chat.
MODELO_HASH <- "anthropic/claude-sonnet-4-5"

preparar_checkpoint <- function(dir = "checkpoint_llm") {
  if (!dir.exists(dir)) {
    message("Sem checkpoint: a classificação começa do zero.")
    return(invisible(NULL))
  }
  backup <- paste0(dir, "_backup_", format(Sys.time(), "%Y%m%d_%H%M%S"))
  dir.create(backup)
  file.copy(list.files(dir, full.names = TRUE), backup)
  ck <- list.files(dir, pattern = "^oc_.*\\.rds$", full.names = TRUE)
  st <- vapply(ck, function(f) { s <- readRDS(f)$status; if (is.null(s)) "ok" else s },
               character(1))
  file.remove(ck[st != "ok"])
  assinatura <- rlang::hash(list(codebook = cb, model = MODELO_HASH,
                                 k_consistency = K, temperature = TEMP,
                                 main_temperature = MAIN_TEMP))
  saveRDS(list(hash = assinatura), file.path(dir, "_meta.rds"))
  message(sum(st == "ok"), " classificações aproveitadas; ",
          sum(st != "ok"), " serão refeitas.")
}

# ============================================================================
# PARTE 4. Classificação
# ============================================================================
preparar_checkpoint()
codificado <- ac_qual_code(corpus, cb, chat = chat,
                           k_consistency = K, temperature = TEMP,
                           main_temperature = MAIN_TEMP,
                           live = "progress", max_retries = 6,
                           checkpoint_dir = "checkpoint_llm")

count(codificado, status)      # 352 "ok"
count(codificado, categoria)   # compromisso 257, mencao 84, falso_positivo 11
write_excel_csv2(select(codificado, -any_of("text")), "dados/15_classificacao_llm.csv")

# Para trabalhar a partir do resultado salvo, sem rodar o LLM:
# codificado <- read_delim("dados/15_classificacao_llm.csv", delim = ";",
#                          locale = locale(decimal_mark = ",", encoding = "UTF-8"),
#                          show_col_types = FALSE)

# ============================================================================
# PARTE 5. Validação com a codificação manual da Vitória
# ============================================================================
# 15_padrao_ouro_vitoria.csv: as 127 ocorrências que caem dentro das propostas
# codificadas à mão (mesmo documento, mesma página, mesmo tema, termo presente
# na citação). Todas são compromissos.
ouro <- read_delim("dados/15_padrao_ouro_vitoria.csv", delim = ";",
                   locale = locale(encoding = "UTF-8"), show_col_types = FALSE)

validacao <- ouro |>
  inner_join(select(codificado, doc_id, categoria_llm = categoria, confidence_score,
                    termo_encontrado, raciocinio), by = "doc_id")
count(validacao, categoria_llm)
summarise(validacao, n = n(), acerto = round(mean(categoria_llm == "compromisso"), 3))
validacao |> filter(categoria_llm != "compromisso") |>
  select(doc_id, termo_encontrado, categoria_llm, raciocinio) |> print(n = Inf)
write_excel_csv2(validacao, "dados/17_validacao_llm_vs_vitoria.csv")

# Resultado: 116 de 127 (91,3%). Relidas as 11 discordâncias, em 8 o termo
# estava numa frase descritiva da mesma página, e não na proposta codificada
# (o cruzamento é por página). O padrão-ouro só tem compromissos: mede se o LLM
# reconhece propostas verdadeiras, não se acerta os falsos positivos.

# ============================================================================
# PARTE 6. Revisão às cegas dos falsos positivos
# ============================================================================
# Todas as ocorrências que o LLM marcou como falso positivo (fora do padrão-
# ouro) e mais 20 sorteadas entre as demais. A planilha não mostra a resposta
# do LLM. Registrei em duas categorias, relevante e falso_positivo, porque a
# pergunta é se o filtro acerta os falsos positivos (compromisso e menção
# contam igual na contagem).
fora_do_ouro <- filter(codificado, !doc_id %in% ouro$doc_id)
set.seed(2026)
revisar <- bind_rows(
  filter(fora_do_ouro, categoria == "falso_positivo"),
  slice_sample(filter(fora_do_ouro, categoria != "falso_positivo"), n = 20)
) |> slice_sample(prop = 1) |>
  select(doc_id, candidato_id, tema_id, termo_encontrado)
# ac_qual_export_for_review(revisar, path = "dados/16_revisao_falsos_positivos.xlsx", corpus = corpus)

humano <- openxlsx::read.xlsx("dados/16_revisao_amanda_binaria.xlsx")

comparacao <- codificado |>
  transmute(doc_id, llm = if_else(categoria == "falso_positivo", "falso_positivo", "relevante")) |>
  inner_join(select(humano, doc_id, amanda = categoria_humano, nota_amanda), by = "doc_id")

table(amanda = comparacao$amanda, llm = comparacao$llm)

po <- mean(comparacao$amanda == comparacao$llm)
pa <- mean(comparacao$amanda == "falso_positivo")
pl <- mean(comparacao$llm == "falso_positivo")
pe <- pa * pl + (1 - pa) * (1 - pl)
c(concordancia = round(po, 3), kappa = round((po - pe) / (1 - pe), 2))   # 0,80 e 0,50

comparacao |> filter(amanda != llm) |> print(n = Inf)
write_excel_csv2(comparacao, "dados/17b_validacao_falsos_positivos.csv")

# ============================================================================
# PARTE 7. Adjudicação
# ============================================================================
# As 6 discordâncias foram relidas e decididas pelo livro de códigos. O LLM
# estava certo em 4 (oc_146, oc_173, oc_260, oc_268: termo de gênero usado em
# outro sentido) e a revisão humana em 2, corrigidas abaixo.
ajustes <- read_delim("dados/17c_adjudicacao.csv", delim = ";",
                      locale = locale(encoding = "UTF-8"), show_col_types = FALSE)

codificado_final <- codificado |>
  left_join(ajustes, by = "doc_id") |>
  mutate(categoria_llm = categoria,
         categoria = coalesce(categoria_final, categoria),
         ajustado_na_adjudicacao = !is.na(categoria_final)) |>
  select(-categoria_final, -justificativa)

# As duas correções se compensam nos totais (257 / 84 / 11)
count(codificado_final, categoria)
codificado_final |> filter(ajustado_na_adjudicacao) |> select(doc_id, categoria_llm, categoria)

# ============================================================================
# PARTE 8. Contagem final, sem falsos positivos
# ============================================================================
paginas <- c("br-lula" = 84, "br-flavio" = 76, "co-espriella" = 44,
             "co-cepeda" = 118, "pe-fujimori" = 138, "pe-sanchez" = 188)

recontagem <- codificado_final |>
  filter(status == "ok") |>
  mutate(tema_id   = factor(tema_id, levels = names(temas)),
         categoria = factor(categoria, levels = c("compromisso", "mencao", "falso_positivo"))) |>
  count(candidato_id, tema_id, categoria, .drop = FALSE) |>
  pivot_wider(names_from = categoria, values_from = n, values_fill = 0) |>
  mutate(
    dicionario         = compromisso + mencao + falso_positivo,
    sem_falsos         = compromisso + mencao,
    precisao           = round(sem_falsos / dicionario, 2),
    por10_dicionario   = round(dicionario / paginas[candidato_id] * 10, 1),
    por10_sem_falsos   = round(sem_falsos / paginas[candidato_id] * 10, 1),
    por10_compromissos = round(compromisso / paginas[candidato_id] * 10, 1)
  )
write_excel_csv2(recontagem, "dados/18_contagem_sem_falsos_positivos.csv")

# Precisão do dicionário por tema
recontagem |>
  group_by(tema_id) |>
  summarise(encontradas = sum(dicionario), falsos_positivos = sum(falso_positivo),
            precisao = round(1 - falsos_positivos / encontradas, 2))
# Total: 352 ocorrências, 11 falsos positivos, precisão de 0,97.
