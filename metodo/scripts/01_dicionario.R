# Gênero e eleições na América do Sul
# 01. Contagem por dicionário (text as data)
#
# Amanda Simões (PPGCP/UFPE), dezembro de 2026
# Referência: GENTZKOW, M.; KELLY, B.; TADDY, M. Text as data.
# Journal of Economic Literature, v. 57, n. 3, p. 535-574, 2019.
#
# Rodar a partir da pasta principal do projeto (a que contém scripts/, dados/
# e fontes/). No RStudio: Session > Set Working Directory > Choose Directory.
#
# Entradas
#   fontes/                    os 10 PDFs dos planos (pasta da Vitória no Drive)
#   dados/06_dicionario.csv    termos de cada tema, em português e espanhol
#   dados/09_validacao_trechos.csv  as 101 propostas codificadas à mão
# Saídas
#   texto/*.txt                texto extraído de cada PDF, página a página
#   dados/10_contagem_por_documento.csv
#   dados/11_contagem_por_candidatura.csv
#   dados/12_validacao_resumo.csv
#   dados/13_validacao_trechos_R.csv
#
# Precisa do pdftotext (Poppler), o mesmo programa usado na extração original.
# No Mac: brew install poppler.

library(readr)
library(dplyr)
library(tidyr)
library(stringr)

le_csv    <- function(f) read_delim(f, delim = ";", locale = locale(encoding = "UTF-8"),
                                    show_col_types = FALSE)
salva_csv <- function(x, f) write_excel_csv2(x, f)

temas <- c("violencia", "trabalho", "cuidado", "saude",
           "politica", "lgbt", "escola", "interseccional")

# 1. Corpus ---------------------------------------------------------------------
# Extraio o texto dos PDFs com pdftotext -raw. Cada página termina com \f,
# o que permite contar as páginas e normalizar a contagem por tamanho do plano.
dir.create("texto", showWarnings = FALSE)
for (p in list.files("fontes", pattern = "\\.pdf$", full.names = TRUE)) {
  saida <- file.path("texto", sub("\\.pdf$", ".txt", basename(p)))
  if (!file.exists(saida)) {
    system2("pdftotext", c("-raw", "-enc", "UTF-8", shQuote(p), shQuote(saida)))
  }
}

arquivos <- list.files("texto", pattern = "\\.txt$", full.names = TRUE)
corpus <- tibble(
  documento = sub("\\.txt$", "", basename(arquivos)),
  texto     = vapply(arquivos, function(f) paste(read_lines(f), collapse = "\n"), character(1))
) |>
  mutate(paginas      = str_count(texto, "\f"),
         candidato_id = str_extract(documento, "^[a-z]{2}-[a-z]+"))

# 2. Dicionário -----------------------------------------------------------------
# Os termos são expressões regulares (06_dicionario.csv). Junto os termos de
# cada tema numa expressão só, para que um mesmo trecho não seja contado duas
# vezes. A versão 1 é a lista inicial; a versão 2 acrescenta os termos que
# faltavam, identificados na comparação com a codificação manual.
dic <- le_csv("dados/06_dicionario.csv")
monta  <- function(termos) paste0("(?<![^\\W\\d_])(?:", paste0("(?:", termos, ")", collapse = "|"), ")")
padrao <- function(versao) {
  d <- if (versao == "v1") filter(dic, versao == "v1") else dic
  sapply(temas, function(t) monta(d$termo_regex[d$tema_id == t]))
}
pad_v1 <- padrao("v1")
pad_v2 <- padrao("v2")
conta  <- function(x, p) str_count(x, regex(p, ignore_case = TRUE))

# 3. Contagem -------------------------------------------------------------------
por_doc <- corpus
for (t in temas) por_doc[[t]] <- conta(corpus$texto, pad_v2[[t]])
por_doc <- select(por_doc, documento, candidato_id, paginas, all_of(temas))
salva_csv(por_doc, "dados/10_contagem_por_documento.csv")

# A versão "reforzada" do plano de Keiko Fujimori repete o texto do plano
# registrado no JNE; fica de fora para não contar o mesmo conteúdo duas vezes.
por_cand <- por_doc |>
  filter(documento != "pe-fujimori-plan_reforzado") |>
  group_by(candidato_id) |>
  summarise(paginas = sum(paginas), across(all_of(temas), sum), .groups = "drop") |>
  pivot_longer(all_of(temas), names_to = "tema_id", values_to = "n") |>
  mutate(por10 = round(n / paginas * 10, 1))
salva_csv(pivot_wider(por_cand, names_from = tema_id, values_from = c(n, por10)),
          "dados/11_contagem_por_candidatura.csv")

# 4. Validação contra a codificação manual -----------------------------------------
# Duas perguntas: (a) o dicionário encontra o tema nas candidaturas em que a
# leitura manual encontrou? (b) cada trecho codificado à mão contém algum termo
# do dicionário? As duas medem o que o dicionário deixa de captar (falsos
# negativos). Os falsos positivos são tratados em 02_classificar_llm.R.
gold <- le_csv("dados/09_validacao_trechos.csv")
gold$v1 <- mapply(function(c, t) str_detect(c, regex(pad_v1[[t]], ignore_case = TRUE)),
                  gold$citacao, gold$tema_id)
gold$v2 <- mapply(function(c, t) str_detect(c, regex(pad_v2[[t]], ignore_case = TRUE)),
                  gold$citacao, gold$tema_id)
salva_csv(select(gold, candidato_id, tema_id, titulo_curto, pagina, v1, v2, citacao),
          "dados/13_validacao_trechos_R.csv")

manual <- count(gold, candidato_id, tema_id, name = "propostas")
kappa <- function(a, b) {
  po <- mean(a == b)
  pe <- mean(a) * mean(b) + mean(!a) * mean(!b)
  (po - pe) / (1 - pe)
}
resumo <- lapply(c("v1", "v2"), function(v) {
  p  <- if (v == "v1") pad_v1 else pad_v2
  dd <- filter(corpus, documento != "pe-fujimori-plan_reforzado")
  cel <- expand_grid(candidato_id = unique(dd$candidato_id), tema_id = temas) |>
    rowwise() |>
    mutate(dic = sum(conta(dd$texto[dd$candidato_id == candidato_id], p[[tema_id]])) > 0) |>
    ungroup() |>
    left_join(manual, by = c("candidato_id", "tema_id")) |>
    mutate(man = coalesce(propostas, 0L) > 0)
  tibble(versao = v,
         cruzamentos_concordantes = sum(cel$dic == cel$man),
         cruzamentos = nrow(cel),
         kappa = round(kappa(cel$dic, cel$man), 2),
         trechos_encontrados = sum(gold[[v]]),
         trechos = nrow(gold))
}) |> bind_rows()
salva_csv(resumo, "dados/12_validacao_resumo.csv")
resumo
# Resultado: v1 = 46 de 48 cruzamentos (kappa 0,87) e 58 de 101 trechos;
#            v2 = 48 de 48 e 85 de 101 (ajustada sobre os mesmos trechos,
#            portanto não é um teste independente).
