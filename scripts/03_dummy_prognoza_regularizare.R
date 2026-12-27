# =============================================================================
#  PROIECT ECONOMETRIE – Aplicația 1: Cine cumpără online?
#  Partea 3 din 3: dummy, interacțiuni, prognoză, Ridge / Lasso / Elastic Net
#  Responsabil: Ilie Victor Mihai
#
#  Ce face scriptul:
#     1. întreabă dacă Estul și Vestul au aceeași ecuație (Chow)
#     2. adaugă variabila dummy est și interacțiunea ei cu studiile
#     3. încearcă alte forme funcționale (log-log, termen pătratic)
#     4. alege modelul final (model_5) și îi verifică ipotezele
#     5. face o prognoză pe scenarii pentru regiunea Sud-Est din România
#     6. compară modelul final cu Ridge, Lasso și Elastic Net
#
#  Citește:  data/date_curate.csv (făcut de partea 1)
#  Scrie:    output/03_*
#
#  Structura urmează Seminariile 7 și 8 și scriptul de regularizare de la curs.
#  Claude (Anthropic) a făcut redactarea preliminară a codului R, la cererea
#  echipei; folosirea lui se declară în Anexa 1.
# =============================================================================


# -----------------------------------------------------------------------------
# 0. PREGĂTIRE
# -----------------------------------------------------------------------------
library(dplyr)
library(ggplot2)
library(stargazer)   # tabele de regresie
library(lmtest)      # resettest, bptest, coeftest
library(sandwich)    # vcovHC – erori standard robuste
library(tseries)     # jarque.bera.test
library(caret)       # RMSE, MAE
library(glmnet)      # Ridge, Lasso, Elastic Net

date <- read.csv("data/date_curate.csv")

# Punctul de plecare: modelul din partea 2
model_2 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = date)


# =============================================================================
# 1. AU ESTUL ȘI VESTUL ACEEAȘI ECUAȚIE? (testul Chow, Seminarul 8)
# =============================================================================
# H0: constanta și toate pantele sunt la fel în Est și în Vest
model_chow <- lm(cumparaturi ~ (lpib + studii + somaj + varsta + internet) * est, data = date)
anova(model_2, model_chow)                  # p < 0,05: ecuațiile diferă
summary(model_chow)$coefficients            # cea mai clară diferență: est × studii


# =============================================================================
# 2. DUMMY ȘI INTERACȚIUNE
# =============================================================================
# 2.1 Doar dummy: aceeași pantă, constante diferite
model_3 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet + est, data = date)
summary(model_3)

# 2.2 Dummy și interacțiune: studiile pot avea alt efect în Est
model_4 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet + est + studii:est,
              data = date)
summary(model_4)
anova(model_2, model_4)                     # est și interacțiunea, împreună

# Efectul studiilor în fiecare grup
b <- coef(model_4)
c(panta_vest = b[["studii"]], panta_est = b[["studii"]] + b[["studii:est"]])

# Coeficientul lui est singur se citește la studii = 0, unde nu există nicio regiune.
# Diferența Est - Vest se citește la nivelul mediu al studiilor (Seminarul 8):
medie_studii <- mean(date$studii); medie_studii
b[["est"]] + b[["studii:est"]] * medie_studii

date <- date %>% mutate(grup = factor(est, levels = c(0, 1), labels = c("Vest", "Est")))
ggplot(date, aes(x = studii, y = cumparaturi, colour = grup)) +
  geom_point(alpha = 0.6) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
  labs(title = "Studiile superioare și cumpărăturile online, în Est și în Vest",
       x = "Persoane cu studii superioare (%)", y = "Cumpără online (% din persoane)",
       colour = NULL) +
  theme_bw()
ggsave("output/03_interactiune.png", width = 8, height = 5)


# =============================================================================
# 3. ALTE FORME FUNCȚIONALE
# =============================================================================
# 3.1 Log-log: coeficienții sunt elasticități
model_log <- lm(log(cumparaturi) ~ lpib + log(studii) + log(somaj) + log(varsta) + log(internet),
                data = date)
summary(model_log)
resettest(model_log)
# R² nu se compară cu modelele de mai sus: aici y este log(cumparaturi) (Cursul 7).

# 3.2 Termen pătratic: efectul studiilor scade pe măsură ce nivelul lor crește?
# Este de așteptat: procentul cumpărătorilor nu poate trece de 100.
model_5 <- lm(cumparaturi ~ lpib + studii + I(studii^2) + somaj + varsta + internet +
                est + studii:est, data = date)
summary(model_5)
anova(model_4, model_5)                     # p < 0,05: termenul pătratic contează
resettest(model_5)

# Coeficientul lui studii nu se citește singur. Efectul unui punct procentual în plus
# de studii superioare este b1 + 2·b2·studii, plus interacțiunea, dacă regiunea e în Est.
b <- coef(model_5)
nivel <- c(20, 35, 50)
data.frame(studii = nivel,
           efect_vest = b[["studii"]] + 2 * b[["I(studii^2)"]] * nivel,
           efect_est  = b[["studii"]] + 2 * b[["I(studii^2)"]] * nivel + b[["studii:est"]])


# =============================================================================
# 4. MODELUL FINAL
# =============================================================================
stargazer(model_2, model_3, model_4, model_5, type = "text",
          column.labels = c("+ internet", "+ est", "+ est x studii", "+ studii patrat"),
          keep.stat = c("n", "rsq", "adj.rsq"))
stargazer(model_2, model_3, model_4, model_5, type = "html",
          column.labels = c("+ internet", "+ est", "+ est x studii", "+ studii patrat"),
          keep.stat = c("n", "rsq", "adj.rsq"), out = "output/03_modele.html")

# Alegem model_5. Îi verificăm ipotezele, ca în partea 2:
resettest(model_5)                          # forma funcțională
bptest(model_5)                             # homoscedasticitate
jarque.bera.test(residuals(model_5))        # normalitate
coeftest(model_5, vcov. = vcovHC(model_5, type = "HC1"))     # erori robuste

# Rezistă modelul fără punctele influente și fără Franța (date cu fiabilitate redusă)?
cook <- cooks.distance(model_5)
date$regiune[cook > 4 / nobs(model_5)]
summary(lm(formula(model_5), data = date[cook <= 4 / nobs(model_5), ]))$coefficients
summary(lm(formula(model_5), data = filter(date, tara != "FR")))$coefficients


# =============================================================================
# 5. PROGNOZĂ PE SCENARII: REGIUNEA SUD-EST (RO22)
# =============================================================================
# Este regiunea din România cu cele mai puține cumpărături online. Schimbăm doar
# șomajul, internetul și studiile; restul rămâne ca în 2025.
sud_est <- filter(date, cod == "RO22")
sud_est %>% select(regiune, cumparaturi, pib, studii, somaj, varsta, internet)

scenarii <- data.frame(
  scenariu = c("pesimist", "actual", "optimist"),
  lpib     = sud_est$lpib,
  studii   = sud_est$studii   + c( 0, 0,  5),
  somaj    = sud_est$somaj    + c( 2, 0, -4),
  varsta   = sud_est$varsta,
  internet = sud_est$internet + c(-3, 0,  5),
  est      = 1)
scenarii

predict(model_5, newdata = scenarii, interval = "confidence")    # media regiunilor de acest fel
predict(model_5, newdata = scenarii, interval = "prediction")    # o singură regiune

prognoza <- data.frame(scenariu = scenarii$scenariu,
                       round(predict(model_5, newdata = scenarii, interval = "prediction"), 1))
write.csv(prognoza, "output/03_scenarii.csv", row.names = FALSE)

# Verificăm dacă scenariile rămân în intervalul datelor (altfel ar fi extrapolare)
summary(date[date$est == 1, c("studii", "somaj", "internet")])


# =============================================================================
# 6. RIDGE, LASSO ȘI ELASTIC NET
# =============================================================================
# Aceiași factori ca în model_5. Estimăm pe train, comparăm pe test.
# glmnet nu primește o formulă, deci facem noi coloanele pentru pătrat și interacțiune.
date <- date %>% mutate(studii2 = studii^2, est_studii = est * studii)
train_set <- filter(date, set == "train")
test_set  <- filter(date, set == "test")
factori <- c("lpib", "studii", "studii2", "somaj", "varsta", "internet", "est", "est_studii")

x_train <- data.matrix(train_set[, factori]); y_train <- train_set$cumparaturi
x_test  <- data.matrix(test_set[, factori]);  y_test  <- test_set$cumparaturi

# λ (cât de tare penalizăm coeficienții) se alege prin validare încrucișată
set.seed(123); cv_ridge <- cv.glmnet(x_train, y_train, alpha = 0)      # Ridge
set.seed(123); cv_lasso <- cv.glmnet(x_train, y_train, alpha = 1)      # Lasso
set.seed(123); cv_en    <- cv.glmnet(x_train, y_train, alpha = 0.5)    # Elastic Net
c(ridge = cv_ridge$lambda.min, lasso = cv_lasso$lambda.min, elastic = cv_en$lambda.min)

ridge <- glmnet(x_train, y_train, alpha = 0,   lambda = cv_ridge$lambda.min)
lasso <- glmnet(x_train, y_train, alpha = 1,   lambda = cv_lasso$lambda.min)
en    <- glmnet(x_train, y_train, alpha = 0.5, lambda = cv_en$lambda.min)
ols   <- lm(cumparaturi ~ lpib + studii + studii2 + somaj + varsta + internet + est + est_studii,
            data = train_set)                                          # model_5, pe train

# Coeficienții unul lângă altul
coeficienti <- data.frame(ols   = coef(ols),
                          ridge = as.vector(coef(ridge)),
                          lasso = as.vector(coef(lasso)),
                          en    = as.vector(coef(en)))
round(coeficienti, 3)
write.csv(round(coeficienti, 3), "output/03_coeficienti.csv")

png("output/03_lasso_cv.png", width = 1600, height = 1100, res = 200)
plot(cv_lasso)                                                         # eroarea în funcție de λ
dev.off()

# Previziuni pe test
p_ols   <- predict(ols, newdata = test_set)
p_ridge <- as.vector(predict(ridge, newx = x_test))
p_lasso <- as.vector(predict(lasso, newx = x_test))
p_en    <- as.vector(predict(en, newx = x_test))

# R² pe test, cu formula din scriptul de regularizare
r2 <- function(pred) 1 - sum((y_test - pred)^2) / sum((y_test - mean(y_test))^2)

comparatie <- data.frame(
  model = c("OLS (model_5)", "Ridge", "Lasso", "Elastic Net"),
  RMSE  = c(RMSE(p_ols, y_test), RMSE(p_ridge, y_test), RMSE(p_lasso, y_test), RMSE(p_en, y_test)),
  MAE   = c(MAE(p_ols, y_test), MAE(p_ridge, y_test), MAE(p_lasso, y_test), MAE(p_en, y_test)),
  R2    = c(r2(p_ols), r2(p_ridge), r2(p_lasso), r2(p_en)))
comparatie
write.csv(comparatie, "output/03_comparatie_regularizare.csv", row.names = FALSE)
