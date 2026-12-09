# Gênero e eleições na América do Sul
# 03. Mapas de calor: vocabulário de gênero nos planos de governo
#
# Amanda Simões (PPGCP/UFPE), dezembro de 2026
#
# Entrada: dados/18_contagem_sem_falsos_positivos.csv, gerado em 02_classificar_llm.R.
# A contagem já exclui as ocorrências do sumário dos planos e os falsos
# positivos identificados pelo LLM e conferidos à mão.
#
# Saídas (na pasta figuras/):
#   mapa_1_termos_por10.png        termos do dicionário a cada 10 páginas
#   mapa_2_compromissos_por10.png  só os trechos com compromisso, a cada 10 páginas
#   mapa_3_proporcao_compromisso.png  parte das ocorrências que é compromisso
#   mapa_4_precisao.png            precisão do dicionário (método)
#   mapa_5_paises_por_tema.png     país x tema (as duas candidaturas somadas)
#   mapa_6_america_do_sul.png      o mesmo, no mapa da América do Sul
#
# Rodar a partir da pasta principal do projeto.
# Pacotes: readr, dplyr, ggplot2 e, para o mapa 6, maps
# (install.packages("maps"), só na primeira vez).

library(readr)
library(dplyr)
library(ggplot2)
library(maps)

dir.create("figuras", showWarnings = FALSE)

contagem <- read_delim("dados/18_contagem_sem_falsos_positivos.csv", delim = ";",
                       locale = locale(decimal_mark = ",", encoding = "UTF-8"),
                       show_col_types = FALSE)

# Nomes e ordem para os gráficos
candidaturas <- c("br-lula"      = "Lula",
                  "br-flavio"    = "Flávio Bolsonaro",
                  "co-cepeda"    = "Cepeda",
                  "co-espriella" = "Espriella",
                  "pe-sanchez"   = "Sánchez",
                  "pe-fujimori"  = "Keiko Fujimori")

temas <- c(violencia      = "Violência",
           trabalho       = "Trabalho",
           cuidado        = "Cuidado",
           saude          = "Saúde",
           politica       = "Política",
           lgbt           = "LGBTQIA+",
           escola         = "Escola",
           interseccional = "Interseccional")

contagem <- contagem |>
  mutate(candidatura = factor(candidaturas[candidato_id], levels = rev(candidaturas)),
         tema        = factor(temas[tema_id], levels = temas),
         proporcao_compromisso = if_else(dicionario > 0, compromisso / dicionario, NA_real_))

nota <- paste0("Planos de governo das candidaturas do 2º turno de 2026 (Brasil, Colômbia e Peru).\n",
               "Sem sumário e sem falsos positivos. Keiko: só o plano registrado no JNE.")

# Uma função para os quatro mapas, para todos terem o mesmo visual
mapa <- function(dados, valor, titulo, legenda, arquivo,
                 formato = function(x) format(round(x, 1), decimal.mark = ",", nsmall = 1),
                 limites = NULL, mostrar_n = FALSE) {
  rotulo <- ifelse(is.na(dados[[valor]]), "-", formato(dados[[valor]]))
  if (mostrar_n) rotulo <- ifelse(is.na(dados[[valor]]), rotulo,
                                  paste0(rotulo, "\n(", dados$dicionario, ")"))
  dados$rotulo <- rotulo
  g <- ggplot(dados, aes(tema, candidatura, fill = .data[[valor]])) +
    geom_tile(colour = "white", linewidth = 0.8) +
    geom_text(aes(label = rotulo), size = 3.2, lineheight = 0.9) +
    scale_fill_gradient(low = "#f4f1ee", high = "#7b2d5b", na.value = "white",
                        name = legenda, limits = limites) +
    labs(x = NULL, y = NULL, title = titulo, caption = nota) +
    theme_minimal(base_size = 11) +
    theme(panel.grid = element_blank(),
          axis.text.x = element_text(angle = 30, hjust = 1),
          plot.caption = element_text(size = 8, hjust = 0))
  ggsave(arquivo, g, width = 9, height = 4.2, dpi = 300, bg = "white")
  g
}

# 1. Quanto cada plano fala de cada tema
mapa(contagem, "por10_sem_falsos",
     "Vocabulário de gênero nos planos, por tema",
     "termos a\ncada 10 p.", "figuras/mapa_1_termos_por10.png")

# 2. Só o que é promessa (tira diagnósticos, dados e balanço de governo)
mapa(contagem, "por10_compromissos",
     "Compromissos sobre gênero nos planos, por tema",
     "compromissos\na cada 10 p.", "figuras/mapa_2_compromissos_por10.png")

# 3. Quando o plano fala do tema, fala para prometer ou para descrever?
#    Entre parênteses, o número de ocorrências: com poucas (1 ou 2), o
#    percentual oscila muito e deve ser lido com cuidado.
#    Células com traço: o plano não usa nenhum termo do tema.
mapa(contagem, "proporcao_compromisso",
     "Parte das ocorrências de cada tema que são compromisso",
     "proporção de\ncompromissos", "figuras/mapa_3_proporcao_compromisso.png",
     formato = function(x) paste0(round(100 * x), "%"), limites = c(0, 1),
     mostrar_n = TRUE)

# 4. Precisão do dicionário (para a seção de método)
mapa(contagem, "precisao",
     "Precisão do dicionário por candidatura e tema",
     "precisão", "figuras/mapa_4_precisao.png",
     formato = function(x) format(round(x, 2), decimal.mark = ",", nsmall = 2),
     limites = c(0.8, 1), mostrar_n = TRUE)

# 5. Por país: somo as duas candidaturas de cada país e divido pelo total de
#    páginas dos dois planos, para não favorecer o país com planos maiores.
paises <- c(br = "Brasil", co = "Colômbia", pe = "Peru")
paginas <- c("br-lula" = 84, "br-flavio" = 76, "co-espriella" = 44,
             "co-cepeda" = 118, "pe-fujimori" = 138, "pe-sanchez" = 188)

por_pais <- contagem |>
  mutate(pais = paises[substr(candidato_id, 1, 2)],
         paginas = paginas[candidato_id]) |>
  group_by(pais, tema) |>
  summarise(termos = sum(sem_falsos), compromissos = sum(compromisso),
            paginas = sum(paginas), .groups = "drop") |>
  mutate(por10 = termos / paginas * 10,
         pais = factor(pais, levels = rev(paises)))

g5 <- ggplot(por_pais, aes(tema, pais, fill = por10)) +
  geom_tile(colour = "white", linewidth = 0.8) +
  geom_text(aes(label = format(round(por10, 1), decimal.mark = ",", nsmall = 1)), size = 3.6) +
  scale_fill_gradient(low = "#f4f1ee", high = "#7b2d5b", name = "termos a\ncada 10 p.") +
  labs(x = NULL, y = NULL, title = "Vocabulário de gênero nos planos, por país e tema",
       caption = paste0("Soma das duas candidaturas do 2º turno em cada país, dividida pelo total de páginas.\n",
                        "Sem sumário e sem falsos positivos. Keiko: só o plano registrado no JNE.")) +
  theme_minimal(base_size = 11) +
  theme(panel.grid = element_blank(),
        axis.text.x = element_text(angle = 30, hjust = 1),
        plot.caption = element_text(size = 8, hjust = 0))
ggsave("figuras/mapa_5_paises_por_tema.png", g5, width = 9, height = 3.2, dpi = 300, bg = "white")
g5

# 6. Os mesmos valores no mapa da América do Sul, um painel por tema
america_do_sul <- c("Brazil", "Colombia", "Peru", "Argentina", "Bolivia", "Chile",
                    "Ecuador", "Paraguay", "Uruguay", "Venezuela", "Guyana",
                    "Suriname", "French Guiana")
nomes_mapa <- c(Brasil = "Brazil", "Colômbia" = "Colombia", Peru = "Peru")

base <- map_data("world", region = america_do_sul)
valores <- por_pais |>
  mutate(region = nomes_mapa[as.character(pais)]) |>
  select(region, tema, por10)

# repete o contorno do continente em cada painel e pinta só os três países
# (a ordem dos pontos de cada polígono precisa ser mantida, por isso o arrange)
mapa_temas <- lapply(temas, function(t) mutate(base, tema = t)) |>
  bind_rows() |>
  mutate(tema = factor(tema, levels = temas)) |>
  left_join(valores, by = c("region", "tema")) |>
  arrange(tema, group, order)

g6 <- ggplot(mapa_temas, aes(long, lat, group = group, fill = por10)) +
  geom_polygon(colour = "white", linewidth = 0.15) +
  scale_fill_gradient(low = "#f4f1ee", high = "#7b2d5b", na.value = "grey88",
                      name = "termos a\ncada 10 p.") +
  facet_wrap(~ tema, nrow = 2) +
  coord_quickmap(xlim = c(-82, -34), ylim = c(-56, 13)) +
  labs(title = "Vocabulário de gênero nos planos: Brasil, Colômbia e Peru",
       caption = paste0("Em cinza, países fora do estudo. Soma das duas candidaturas do 2º turno ",
                        "de cada país, a cada 10 páginas.\nSem sumário e sem falsos positivos.")) +
  theme_void(base_size = 11) +
  theme(strip.text = element_text(size = 10, margin = margin(b = 3)),
        plot.title = element_text(margin = margin(b = 8)),
        plot.caption = element_text(size = 8, hjust = 0),
        plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(12, 12, 8, 12))
ggsave("figuras/mapa_6_america_do_sul.png", g6, width = 10, height = 6.5, dpi = 300, bg = "white")
g6
