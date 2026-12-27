# Instalare pachete uzuale de econometrie (rulezi o singură dată)
# install.packages(c("tidyverse", "lmtest", "sandwich"))

library(tidyverse)

# Verifică directorul curent (ar trebui să fie folderul repo-ului)
getwd()


# -----------------------------------------------------------------------------
# Aplicația 1: Cine cumpără online?
# Rulează cele trei părți, în ordine. echo = TRUE afișează și codul, și rezultatele.
# -----------------------------------------------------------------------------
source("scripts/01_date_si_descriptive.R", echo = TRUE, encoding = "UTF-8")
source("scripts/02_regresie_teste_corectii.R", echo = TRUE, encoding = "UTF-8")
source("scripts/03_dummy_prognoza_regularizare.R", echo = TRUE, encoding = "UTF-8")
