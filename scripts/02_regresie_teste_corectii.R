# =============================================================================
#  PROIECT ECONOMETRIE – Aplicația 1: Cine cumpără online?
#  Partea 2 din 3: regresia multiplă, testele și corecțiile
#  Responsabil: Matei Sandu
#
#  Ce face scriptul:
#     1. scrie modelul și semnele așteptate
#     2. estimează modelul de bază și testează coeficienții
#     3. verifică forma funcțională (RESET) și repară modelul
#     4. verifică celelalte ipoteze, în ordinea din Seminarul 7
#     5. corectează erorile standard (erori robuste)
#     6. compară mai multe variante ale modelului (robustețe)
#     7. verifică previziunile pe setul de testare
#
#  Citește:  data/date_curate.csv (făcut de partea 1)
#  Scrie:    output/02_*
#
#  Structura urmează Seminarul 7. Claude (Anthropic) a făcut redactarea
#  preliminară a codului R, la cererea echipei; folosirea lui se declară în Anexa 1.
# =============================================================================


# -----------------------------------------------------------------------------
# 0. PREGĂTIRE
# -----------------------------------------------------------------------------
library(dplyr)
library(ggplot2)
library(stargazer)   # tabele de regresie
library(lmtest)      # resettest, bptest, coeftest
library(sandwich)    # vcovHC – erori standard robuste
library(car)         # vif
library(tseries)     # jarque.bera.test
library(caret)       # RMSE, MAE, train

date <- read.csv("data/date_curate.csv")
nrow(date)                                  # 189 de regiuni


# =============================================================================
# 1. MODELUL ȘI SEMNELE AȘTEPTATE
# =============================================================================
#   cumparaturi = β0 + β1·lpib + β2·studii + β3·somaj + β4·varsta + u
#
#   lpib   (+)  venituri mai mari, deci mai mulți bani de cheltuit
#   studii (+)  competențe digitale mai bune și mai multă încredere în plata online
#   somaj  (−)  mai puțini oameni cu venituri stabile
#   varsta (−)  populația mai în vârstă folosește mai puțin magazinele online


# =============================================================================
# 2. MODELUL DE BAZĂ
# =============================================================================
model_1 <- lm(cumparaturi ~ lpib + studii + somaj + varsta, data = date)
summary(model_1)
confint(model_1)                            # intervale de încredere 95%

# Contează PIB-ul și studiile împreună? Testul F pe grup (Seminarul 4)
anova(lm(cumparaturi ~ somaj + varsta, data = date), model_1)


# =============================================================================
# 3. FORMA FUNCȚIONALĂ: TESTUL RESET
# =============================================================================
# H0: modelul este corect specificat
resettest(model_1)                          # p < 0,05: respingem H0, modelului îi lipsește ceva

# Ce am omis? Cine nu folosește internetul nu poate cumpăra online. Adăugăm
# procentul celor care folosesc internetul zilnic, cu semn așteptat (+).
model_2 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = date)
summary(model_2)
confint(model_2)
anova(model_1, model_2)                     # p < 0,05: internetul aduce informație nouă
resettest(model_2)                          # p > 0,05: nu mai respingem H0


# =============================================================================
# 4. CELELALTE IPOTEZE, PENTRU model_2
# =============================================================================
date <- date %>% mutate(e = residuals(model_2), yhat = fitted(model_2))
n <- nobs(model_2)

# 4.1 Puncte influente: distanța Cook ------------------------------------------
cook <- cooks.distance(model_2)
date %>% mutate(cook = cook) %>% filter(cook > 4 / n) %>%
  select(cod, regiune, cumparaturi, yhat, cook) %>% arrange(-cook)
# Nu le eliminăm automat. Le verificăm la robustețe (secțiunea 6).

# 4.2 Multicoliniaritate: VIF --------------------------------------------------
vif(model_2)                                # toate sub 5: nicio problemă

# 4.3 Homoscedasticitate -------------------------------------------------------
ggplot(date, aes(x = yhat, y = e)) +
  geom_point(colour = "#257de0", alpha = 0.6) +
  geom_hline(yintercept = 0, colour = "#191919") +
  labs(title = "Reziduuri și valori ajustate, model_2", x = "Valori ajustate", y = "Reziduuri") +
  theme_bw()
ggsave("output/02_reziduuri.png", width = 7, height = 4.5)

# H0: varianța erorilor este constantă
bptest(model_2)                                       # Breusch-Pagan
bptest(model_2, ~ yhat + I(yhat^2), data = date)      # White, varianta cu ŷ și ŷ² (Seminarul 5)

# 4.4 Autocorelare -------------------------------------------------------------
# Nu testăm: sunt date transversale, iar ordinea regiunilor nu înseamnă nimic.
# Durbin-Watson se folosește la serii de timp (Seminarul 6, Cursul 13).

# 4.5 Normalitatea erorilor ----------------------------------------------------
# H0: erorile sunt distribuite normal
jarque.bera.test(date$e)
shapiro.test(date$e)
ggplot(date, aes(sample = e)) +
  stat_qq(colour = "#257de0", alpha = 0.6) + stat_qq_line(colour = "#191919") +
  labs(title = "Graficul Q-Q al reziduurilor, model_2",
       x = "Cuantile teoretice", y = "Cuantilele reziduurilor") +
  theme_bw()
ggsave("output/02_qq.png", width = 6, height = 4.5)

# 4.6 Sinteza ipotezelor -------------------------------------------------------
sinteza <- data.frame(
  test    = c("RESET", "Breusch-Pagan", "White", "Jarque-Bera", "Shapiro-Wilk"),
  H0      = c("forma este corecta", "varianta constanta", "varianta constanta",
              "erori normale", "erori normale"),
  model_1 = c(resettest(model_1)$p.value, bptest(model_1)$p.value,
              bptest(model_1, ~ fitted(model_1) + I(fitted(model_1)^2))$p.value,
              jarque.bera.test(residuals(model_1))$p.value,
              shapiro.test(residuals(model_1))$p.value),
  model_2 = c(resettest(model_2)$p.value, bptest(model_2)$p.value,
              bptest(model_2, ~ fitted(model_2) + I(fitted(model_2)^2))$p.value,
              jarque.bera.test(residuals(model_2))$p.value,
              shapiro.test(residuals(model_2))$p.value))
sinteza$model_1 <- round(sinteza$model_1, 4)
sinteza$model_2 <- round(sinteza$model_2, 4)
sinteza                                     # valorile sunt p-value; sub 0,05 respingem H0
write.csv(sinteza, "output/02_ipoteze.csv", row.names = FALSE)


# =============================================================================
# 5. CORECȚIA: ERORI STANDARD ROBUSTE
# =============================================================================
# Breusch-Pagan respinge H0, White nu. Mergem pe varianta prudentă: erori robuste.
# Coeficienții rămân aceiași; se recalculează erorile standard, t și p.
coeftest(model_2, vcov. = vcovHC(model_2, type = "HC1"))


# =============================================================================
# 6. ROBUSTEȚE: REZISTĂ REZULTATELE?
# =============================================================================
# fără punctele influente (Cook)
model_2_cook <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet,
                   data = date[cook <= 4 / n, ])
# fără Franța: Eurostat marchează toate regiunile ei cu „fiabilitate redusă”
model_2_fr <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet,
                 data = filter(date, tara != "FR"))

stargazer(model_1, model_2, model_2_cook, model_2_fr, type = "text",
          column.labels = c("de baza", "+ internet", "fara influente", "fara Franta"),
          keep.stat = c("n", "rsq", "adj.rsq"))
stargazer(model_1, model_2, model_2_cook, model_2_fr, type = "html",
          column.labels = c("de baza", "+ internet", "fara influente", "fara Franta"),
          keep.stat = c("n", "rsq", "adj.rsq"), out = "output/02_robustete.html")


# =============================================================================
# 7. CÂT DE BINE PREVEDE MODELUL?
# =============================================================================
# Estimăm pe setul de antrenare și verificăm pe regiuni pe care modelul nu le-a văzut.
train_set <- filter(date, set == "train")
test_set  <- filter(date, set == "test")
c(train = nrow(train_set), test = nrow(test_set))

m1_train <- lm(cumparaturi ~ lpib + studii + somaj + varsta, data = train_set)
m2_train <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = train_set)
pred_1     <- predict(m1_train, newdata = test_set)
pred_2     <- predict(m2_train, newdata = test_set)
pred_naiv  <- rep(mean(train_set$cumparaturi), nrow(test_set))   # modelul naiv: media

evaluare <- data.frame(
  model = c("naiv (media)", "model_1", "model_2"),
  RMSE  = c(RMSE(pred_naiv, test_set$cumparaturi), RMSE(pred_1, test_set$cumparaturi),
            RMSE(pred_2, test_set$cumparaturi)),
  MAE   = c(MAE(pred_naiv, test_set$cumparaturi), MAE(pred_1, test_set$cumparaturi),
            MAE(pred_2, test_set$cumparaturi)))
evaluare
sd(date$cumparaturi)                        # reperul: abaterea standard a lui y
write.csv(evaluare, "output/02_evaluare_test.csv", row.names = FALSE)

# Validare încrucișată cu 5 grupe (Seminarul 7): rezultatul depinde mai puțin de împărțire
set.seed(123)
cv <- train(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = date,
            method = "lm", trControl = trainControl(method = "cv", number = 5))
cv$results[, c("RMSE", "Rsquared", "MAE")]
