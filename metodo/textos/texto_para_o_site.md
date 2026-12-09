# Textos para o site

## Seção Fontes: Como as promessas foram lidas

Usamos análise de conteúdo quantitativa na linha conhecida como *text as data* (GENTZKOW; KELLY; TADDY, 2019), combinada com leitura e codificação manual. O corpus reúne 10 documentos das 6 candidaturas que disputaram o segundo turno em 2026 no Brasil, na Colômbia e no Peru, num total de 792 páginas. O texto de cada página foi extraído e transformado em contagens de termos. Como a versão “reforzada” do plano de Keiko Fujimori repete o plano registrado no JNE, ela fica fora das contagens: os números vêm de 9 documentos, com 648 páginas.

O site traz duas medidas automáticas. A primeira é a saliência: quantas vezes "mulher" ou "mujer" aparece a cada 10 páginas. A segunda é um dicionário de termos em português e espanhol para cada um dos 8 temas, também contado a cada 10 páginas. Em paralelo, lemos os planos e registramos até três compromissos por tema e candidatura, com citação e página, num total de 101 propostas.

Um dicionário conta palavras, e uma palavra de gênero pode aparecer em outro sentido, como "paridad de poder adquisitivo" ou "acoso contra los migrantes". Por isso, cada uma das 352 ocorrências encontradas no corpo dos planos (concentradas em 128 das 648 páginas) foi lida por um modelo de linguagem (gpt-oss-120b, com o pacote acR, em R), que decidiu se o termo estava sendo usado no sentido do tema. As ocorrências no sumário dos planos foram retiradas antes, porque repetiam propostas do corpo do texto.

A classificação do modelo foi conferida de duas formas. Nas 127 ocorrências que caem dentro das propostas codificadas à mão, o modelo concordou em 91,3% dos casos. Numa revisão às cegas de 30 ocorrências, a concordância foi de 80% (kappa = 0,50); relidas as discordâncias, o modelo estava certo em 4 de 6. Ao final, 11 das 352 ocorrências eram falsos positivos: o dicionário acerta 97% das vezes. Os números do site já estão sem esses casos.

Limites: a contagem mede quanto cada plano fala de cada tema, não a qualidade das propostas. Os planos têm tamanhos e formatos diferentes (de 44 a 188 páginas por candidatura), e por isso as contagens são sempre divididas pelo número de páginas.

GENTZKOW, Matthew; KELLY, Bryan; TADDY, Matt. Text as data. *Journal of Economic Literature*, v. 57, n. 3, p. 535-574, 2019.

## Legendas dos mapas

**Mapa de calor por candidatura** (mapa_1_termos_por10.png)

Quanto cada plano fala de cada tema: número de termos do dicionário a cada 10 páginas. Quanto mais escura a célula, mais o plano usa o vocabulário daquele tema. Valores sem as ocorrências do sumário e sem os falsos positivos. No caso de Keiko Fujimori, conta só o plano registrado no JNE.

**Mapa de calor por país** (mapa_5_paises_por_tema.png) e **mapa da América do Sul** (mapa_6_america_do_sul.png)

Para cada país, somamos os termos das duas candidaturas que chegaram ao segundo turno e dividimos pelo total de páginas dos dois planos, para que planos mais longos não pesem mais. Em cinza, os países fora do estudo.

Atenção na leitura: com duas candidaturas por país, o mapa compara os planos dessas candidaturas, e não o país como um todo. A cor do Brasil em violência, por exemplo, mistura o plano de Lula (1,4 termo a cada 10 páginas) e o de Flávio Bolsonaro (1,8). Para ver cada candidatura separada, use o mapa de calor por candidatura.
