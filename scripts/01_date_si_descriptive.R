# =============================================================================
#  PROIECT ECONOMETRIE – Aplicația 1: Cine cumpără online?
#  Partea 1 din 3: datele și analiza exploratorie
#  Responsabil: Stoica Andrei
#
#  Întrebarea: ce explică diferențele dintre regiunile Uniunii Europene la
#  procentul de persoane care cumpără online?
#
#  Ce face scriptul:
#     1. citește datele Eurostat și le unește într-un singur tabel
#     2. curăță datele (fiecare pas este numerotat)
#     3. creează variabilele noi: log(PIB) și dummy pentru Est
#     4. statistici descriptive, grafice, corelații
#     5. împarte datele în set de antrenare și set de testare
#
#  Citește:  data/date_eurostat.xlsx
#  Scrie:    data/date_curate.csv (folosit de părțile 2 și 3) și output/01_*
#
#  Structura urmează Seminarul 7. Claude (Anthropic) a făcut redactarea
#  preliminară a codului R, la cererea echipei; folosirea lui se declară în Anexa 1.
# =============================================================================


# -----------------------------------------------------------------------------
# 0. PREGĂTIRE
# -----------------------------------------------------------------------------
# Deschideți proiectul din proiect-econometrie.Rproj. Prima dată: renv::restore()
library(readxl)      # read_excel – citirea fișierului Excel
library(dplyr)       # filter, select, mutate, group_by, summarise
library(tidyr)       # pivot_longer
library(ggplot2)     # grafice
library(stargazer)   # tabelul cu statistici descriptive
library(moments)     # skewness (asimetrie), kurtosis (boltire)
library(corrplot)    # matricea de corelații
library(caret)       # createDataPartition


# =============================================================================
# 1. CITIREA DATELOR
# =============================================================================
# Sursa: Eurostat. Fiecare foaie din Excel este un indicator, așa cum a fost
# descărcat. Foaia „surse” are codul setului, filtrele și linkul.
cumparaturi <- read_excel("data/date_eurostat.xlsx", sheet = "cumparaturi")
pib         <- read_excel("data/date_eurostat.xlsx", sheet = "pib")
studii      <- read_excel("data/date_eurostat.xlsx", sheet = "studii")
somaj       <- read_excel("data/date_eurostat.xlsx", sheet = "somaj")
varsta      <- read_excel("data/date_eurostat.xlsx", sheet = "varsta")
internet    <- read_excel("data/date_eurostat.xlsx", sheet = "internet")
str(cumparaturi)

# Unim cele 6 tabele după codul regiunii. merge() păstrează doar codurile care
# apar în ambele tabele.
date <- merge(cumparaturi[, c("cod", "regiune", "cumparaturi")],
              pib[, c("cod", "pib")], by = "cod")
date <- merge(date, studii[, c("cod", "studii")], by = "cod")
date <- merge(date, somaj[, c("cod", "somaj")], by = "cod")
date <- merge(date, varsta[, c("cod", "varsta")], by = "cod")
date <- merge(date, internet[, c("cod", "internet")], by = "cod")


# =============================================================================
# 2. CURĂȚAREA DATELOR
# =============================================================================
# Fișierul conține și țări (RO), și grupuri de regiuni (RO1), și țări din afara UE.
tari_ue <- c("AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "EL", "ES", "FI", "FR",
             "HR", "HU", "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PL", "PT", "RO",
             "SE", "SI", "SK")

date <- date %>%
  mutate(tara = substr(cod, 1, 2)) %>%      # primele 2 litere din cod = țara
  filter(nchar(cod) == 4) %>%               # (1) doar regiuni NUTS 2 (cod de 4 caractere)
  filter(tara %in% tari_ue)                 # (2) doar Uniunea Europeană
nrow(date)                                  # 190 de regiuni

date %>% filter(is.na(somaj)) %>% select(cod, regiune)    # PL43 nu are rata șomajului
date <- date %>%
  filter(!is.na(cumparaturi), !is.na(pib), !is.na(studii),
         !is.na(somaj), !is.na(varsta), !is.na(internet))  # (3) fără valori lipsă
nrow(date)                                  # 189 de regiuni
table(date$tara)                            # 25 de state: lipsesc Germania și Grecia,
                                            # care nu au date la acest nivel


# =============================================================================
# 3. VARIABILE NOI
# =============================================================================
date <- date %>%
  mutate(lpib = log(pib),                   # PIB-ul se logaritmează (Cursul 7)
         est  = as.integer(tara %in% c("BG", "CZ", "EE", "HR", "HU", "LT",
                                       "LV", "PL", "RO", "SI", "SK")))
table(date$est)                             # 1 = stat fost comunist, 0 = restul

# De ce log(PIB)? PIB-ul are o coadă lungă la dreapta (Luxemburg, Dublin).
skewness(date$pib)
skewness(date$lpib)                         # mai aproape de 0, deci mai simetric

# Dicționarul variabilelor:
#   cumparaturi – % persoane care au cumpărat online în ultimele 12 luni, 2025  (y)
#   pib         – PIB pe locuitor la paritatea puterii de cumpărare (PPS), 2024
#   lpib        – logaritmul natural al PIB-ului pe locuitor
#   studii      – % persoane de 25-64 de ani cu studii superioare, 2025
#   somaj       – rata șomajului, 15-74 de ani, %, 2025
#   varsta      – vârsta mediană a populației, ani, 2025
#   internet    – % persoane care folosesc internetul zilnic, 2025
#   est         – 1 dacă regiunea este într-un stat fost comunist, 0 altfel


# =============================================================================
# 4. ANALIZA EXPLORATORIE
# =============================================================================
# 4.1 Statistici descriptive -------------------------------------------------
numerice <- date %>% select(cumparaturi, pib, lpib, studii, somaj, varsta, internet)
stargazer(numerice, type = "text")
stargazer(numerice, type = "html", out = "output/01_descriptive.html")

# Mediana, asimetria și boltirea, care nu apar în tabelul stargazer
numerice %>%
  pivot_longer(c(cumparaturi, pib, lpib, studii, somaj, varsta, internet),
               names_to = "variabila", values_to = "valoare") %>%
  group_by(variabila) %>%
  summarise(medie = mean(valoare), mediana = median(valoare), abatere = sd(valoare),
            asimetrie = skewness(valoare), boltire = kurtosis(valoare)) %>%
  as.data.frame()

# Cine cumpără cel mai puțin și cel mai mult?
date %>% arrange(cumparaturi) %>% select(cod, regiune, cumparaturi) %>% head(5)
date %>% arrange(-cumparaturi) %>% select(cod, regiune, cumparaturi) %>% head(5)

# 4.2 Distribuțiile ----------------------------------------------------------
numerice %>%
  pivot_longer(c(cumparaturi, lpib, studii, somaj, varsta, internet),
               names_to = "variabila", values_to = "valoare") %>%
  ggplot(aes(x = valoare)) +
  geom_histogram(bins = 20, fill = "#257de0", colour = "white") +
  facet_wrap(~ variabila, scales = "free") +
  labs(title = "Distribuția variabilelor, 189 de regiuni UE", x = NULL, y = "Număr de regiuni") +
  theme_bw()
ggsave("output/01_histograme.png", width = 8, height = 5)

# 4.3 Est și Vest ------------------------------------------------------------
date <- date %>% mutate(grup = factor(est, levels = c(0, 1), labels = c("Vest", "Est")))
date %>% group_by(grup) %>%
  summarise(n = n(), medie = mean(cumparaturi), minim = min(cumparaturi), maxim = max(cumparaturi))

ggplot(date, aes(x = grup, y = cumparaturi)) +
  geom_boxplot(fill = "#cce3fd") +
  labs(title = "Cumpărăturile online în Est și în Vest", x = NULL,
       y = "Cumpără online (% din persoane)") +
  theme_bw()
ggsave("output/01_boxplot_est_vest.png", width = 6, height = 5)

# 4.4 România ----------------------------------------------------------------
romania <- date %>% filter(tara == "RO") %>% arrange(cumparaturi)
romania <- romania %>% mutate(regiune = factor(regiune, levels = regiune))   # ordinea pe grafic
romania %>% select(regiune, cumparaturi, studii, somaj, varsta, internet)

ggplot(romania, aes(x = cumparaturi, y = regiune)) +
  geom_col(fill = "#257de0", width = 0.6) +
  geom_vline(xintercept = mean(date$cumparaturi), colour = "#666666") +
  labs(title = "Regiunile României față de media celor 189 de regiuni (linia gri)",
       x = "Cumpără online (% din persoane)", y = NULL) +
  theme_bw()
ggsave("output/01_romania.png", width = 8, height = 4)

# 4.5 Fiecare factor față de y -----------------------------------------------
date %>%
  pivot_longer(c(lpib, studii, somaj, varsta, internet),
               names_to = "factor", values_to = "valoare") %>%
  ggplot(aes(x = valoare, y = cumparaturi)) +
  geom_point(colour = "#257de0", alpha = 0.5) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "#191919") +
  facet_wrap(~ factor, scales = "free_x") +
  labs(title = "Fiecare factor față de cumpărăturile online", x = NULL,
       y = "Cumpără online (% din persoane)") +
  theme_bw()
ggsave("output/01_factori_vs_y.png", width = 8, height = 5)

# 4.6 Corelații --------------------------------------------------------------
M <- cor(date[, c("cumparaturi", "lpib", "studii", "somaj", "varsta", "internet")])
round(M, 2)
png("output/01_corelatii.png", width = 1600, height = 1600, res = 220)
corrplot.mixed(M, lower = "number", upper = "circle",
               lower.col = "black", tl.col = "black", tl.cex = 0.7)
dev.off()


# =============================================================================
# 5. SETUL DE ANTRENARE ȘI SETUL DE TESTARE
# =============================================================================
# 80% din regiuni pentru estimare, 20% pentru verificarea previziunilor (Cursul 8).
# Împărțirea se face o singură dată, aici, ca toate modelele să fie comparate pe
# aceleași regiuni. set.seed(123) face ca împărțirea să iasă la fel la fiecare rulare.
set.seed(123)
idx <- createDataPartition(date$cumparaturi, p = 0.8, list = FALSE)
date$set <- "test"
date$set[idx] <- "train"
table(date$set)

write.csv(date, "data/date_curate.csv", row.names = FALSE)
