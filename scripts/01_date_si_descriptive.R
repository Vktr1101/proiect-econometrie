# Proiect Econometrie - Aplicatia 1: Cine cumpara online?
# Partea 1: citirea datelor, curatare si analiza exploratorie
# Responsabil: Stoica Andrei Vlad
#
# Intrebarea: ce explica diferentele dintre regiunile Uniunii Europene la
# procentul de persoane care cumpara online?
#
# Ce face scriptul:
#   1. citeste datele Eurostat si le uneste intr-un singur tabel
#   2. curata datele (fiecare pas este numerotat)
#   3. creeaza variabilele noi: log(PIB) si dummy pentru Est
#   4. statistici descriptive, grafice, corelatii
#   5. imparte datele in set de antrenare si set de testare
#
# Citeste: data/date_eurostat.xlsx
# Scrie: data/date_curate.csv (folosit de partile 2 si 3) si output/01_*
#
# Structura urmeaza seminarul 7
# Claude a verificat si ajutat la corectarea preliminara a codului R,
# la cererea echipei; folosirea lui este declarata in Anexa 1

library(readxl) # read_excel - citirea fisierului Excel
library(dplyr) # filter, select, mutate, group_by, summarise
library(tidyr) # pivot_longer
library(ggplot2) # grafice
library(stargazer) # tabelul cu statistici descriptive
library(moments) # skewness (asimetrie), kurtosis (boltire)
library(corrplot) # matricea de corelatii
library(caret) # createDataPartition


# 1. Citirea datelor din Excel (sursa: Eurostat)
cumparaturi <- read_excel("data/date_eurostat.xlsx", sheet = "cumparaturi")
pib <- read_excel("data/date_eurostat.xlsx", sheet = "pib")
studii <- read_excel("data/date_eurostat.xlsx", sheet = "studii")
somaj <- read_excel("data/date_eurostat.xlsx", sheet = "somaj")
varsta <- read_excel("data/date_eurostat.xlsx", sheet = "varsta")
internet <- read_excel("data/date_eurostat.xlsx", sheet = "internet")
str(cumparaturi)

# Unim cele 6 tabele dupa codul regiunii
# merge() pastreaza doar codurile care apar in ambele tabele
date <- merge(cumparaturi[, c("cod", "regiune", "cumparaturi")], pib[, c("cod", "pib")], by = "cod")
date <- merge(date, studii[, c("cod", "studii")], by = "cod")
date <- merge(date, somaj[, c("cod", "somaj")], by = "cod")
date <- merge(date, varsta[, c("cod", "varsta")], by = "cod")
date <- merge(date, internet[, c("cod", "internet")], by = "cod")


# 2. Curatarea datelor
# Pastram doar tarile din UE si doar regiunile de nivel NUTS 2 (cod de 4 caractere)
tari_ue <- c("AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "EL", "ES", "FI", "FR",
             "HR", "HU", "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PL", "PT", "RO",
             "SE", "SI", "SK")

date <- date %>%
  mutate(tara = substr(cod, 1, 2)) %>% # primele 2 litere din cod = tara
  filter(nchar(cod) == 4) %>% # (1) doar regiuni NUTS 2 (cod de 4 caractere)
  filter(tara %in% tari_ue) # (2) doar Uniunea Europeana
nrow(date) # 190 de regiuni

date %>% filter(is.na(somaj)) %>% select(cod, regiune) # PL43 nu are rata somajului
date <- date %>%
  filter(!is.na(cumparaturi), !is.na(pib), !is.na(studii),
         !is.na(somaj), !is.na(varsta), !is.na(internet))  # (3) fara valori lipsa
nrow(date) # 189 de regiuni
table(date$tara) # 25 de state: lipsesc Germania si Grecia, care nu au date la acest nivel


# 3. Variabile noi
# Logaritmam PIB-ul ca sa fie distributia mai simetrica si facem un dummy pentru Est
date <- date %>%
  mutate(lpib = log(pib), # PIB-ul se logaritmeaza conform cursului 7
         est  = as.integer(tara %in% c("BG", "CZ", "EE", "HR", "HU", "LT",
                                       "LV", "PL", "RO", "SI", "SK")))
table(date$est) # 1 = stat fost comunist, 0 = restul

# De ce log(PIB)? PIB-ul are o coada lunga la dreapta (Luxemburg, Dublin)
skewness(date$pib)
skewness(date$lpib) # mai aproape de 0, deci mai simetric

# Dictionarul variabilelor:
#   cumparaturi --> % persoane care au cumparat online in ultimele 12 luni, 2025  (y)
#   pib         --> PIB pe locuitor la paritatea puterii de cumparare (PPS), 2024
#   lpib        --> logaritmul natural al PIB-ului pe locuitor
#   studii      --> % persoane de 25-64 de ani cu studii superioare, 2025
#   somaj       --> rata somajului, 15-74 de ani, %, 2025
#   varsta      --> varsta mediana a populatiei, ani, 2025
#   internet    --> % persoane care folosesc internetul zilnic, 2025
#   est         --> 1 daca regiunea este intr-un stat fost comunist, 0 altfel


# 4. Analiza exploratorie
# 4.1 Statistici descriptive
numerice <- date %>% select(cumparaturi, pib, lpib, studii, somaj, varsta, internet)
stargazer(numerice, type = "text")
stargazer(numerice, type = "html", out = "output/01_descriptive.html")

# Mediana, asimetria si boltirea, care nu apar in tabelul stargazer
numerice %>%
  pivot_longer(c(cumparaturi, pib, lpib, studii, somaj, varsta, internet),
               names_to = "variabila", values_to = "valoare") %>%
  group_by(variabila) %>%
  summarise(medie = mean(valoare), mediana = median(valoare), abatere = sd(valoare),
            asimetrie = skewness(valoare), boltire = kurtosis(valoare)) %>%
  as.data.frame()

# Primele 5 cele mai mici si cele mai mari regiuni la cumparaturi online
date %>% arrange(cumparaturi) %>% select(cod, regiune, cumparaturi) %>% head(5)
date %>% arrange(-cumparaturi) %>% select(cod, regiune, cumparaturi) %>% head(5)

# 4.2 Histograme
numerice %>%
  pivot_longer(c(cumparaturi, lpib, studii, somaj, varsta, internet),
               names_to = "variabila", values_to = "valoare") %>%
  ggplot(aes(x = valoare)) +
  geom_histogram(bins = 20, fill = "#257de0", colour = "white") +
  facet_wrap(~ variabila, scales = "free") +
  labs(title = "Distributia variabilelor, 189 de regiuni UE", x = NULL, y = "Numar de regiuni") +
  theme_bw()
ggsave("output/01_histograme.png", width = 8, height = 5)

# 4.3 Comparatie intre Est si Vest
date <- date %>% mutate(grup = factor(est, levels = c(0, 1), labels = c("Vest", "Est")))
date %>% group_by(grup) %>%
  summarise(n = n(), medie = mean(cumparaturi), minim = min(cumparaturi), maxim = max(cumparaturi))

ggplot(date, aes(x = grup, y = cumparaturi)) +
  geom_boxplot(fill = "#cce3fd") +
  labs(title = "Cumparaturile online in Est si in Vest", x = NULL,
       y = "Cumpara online (% din persoane)") +
  theme_bw()
ggsave("output/01_boxplot_est_vest.png", width = 6, height = 5)

# 4.4 Doar regiunile din Romania
romania <- date %>% filter(tara == "RO") %>% arrange(cumparaturi)
romania <- romania %>% mutate(regiune = factor(regiune, levels = regiune)) # ordinea pe grafic
romania %>% select(regiune, cumparaturi, studii, somaj, varsta, internet)

ggplot(romania, aes(x = cumparaturi, y = regiune)) +
  geom_col(fill = "#257de0", width = 0.6) +
  geom_vline(xintercept = mean(date$cumparaturi), colour = "#666666") +
  labs(title = "Regiunile Romaniei fata de media celor 189 de regiuni (linia gri)",
       x = "Cumpara online (% din persoane)", y = NULL) +
  theme_bw()
ggsave("output/01_romania.png", width = 8, height = 4)

# 4.5 Scatterplot pentru fiecare variabila fata de y
date %>%
  pivot_longer(c(lpib, studii, somaj, varsta, internet),
               names_to = "factor", values_to = "valoare") %>%
  ggplot(aes(x = valoare, y = cumparaturi)) +
  geom_point(colour = "#257de0", alpha = 0.5) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "#191919") +
  facet_wrap(~ factor, scales = "free_x") +
  labs(title = "Fiecare factor fata de cumparaturile online", x = NULL,
       y = "Cumpara online (% din persoane)") +
  theme_bw()
ggsave("output/01_factori_vs_y.png", width = 8, height = 5)

# 4.6 Matricea de corelatii
M <- cor(date[, c("cumparaturi", "lpib", "studii", "somaj", "varsta", "internet")])
round(M, 2)
png("output/01_corelatii.png", width = 1600, height = 1600, res = 220)
corrplot.mixed(M, lower = "number", upper = "circle",
               lower.col = "black", tl.col = "black", tl.cex = 0.7)
dev.off()


# 5. Impartirea datelor in train (80%) si test (20%)
# 80% din regiuni pentru estimare, 20% pentru verificarea previziunilor, conform cursului 8
# Impartirea se face o singura data, aici, ca toate modelele sa fie comparate pe aceleasi regiuni
# Folosim set.seed ca sa iasa aceeasi impartire de fiecare data
set.seed(123)
idx <- createDataPartition(date$cumparaturi, p = 0.8, list = FALSE)
date$set <- "test"
date$set[idx] <- "train"
table(date$set)

write.csv(date, "data/date_curate.csv", row.names = FALSE)