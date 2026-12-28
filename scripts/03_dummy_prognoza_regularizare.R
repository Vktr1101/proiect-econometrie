# Proiect Econometrie - Aplicatia 1: Cine cumpara online?
# Partea 3: dummy, interactiuni, prognoza, Ridge / Lasso / Elastic Net
# Responsabil: Ilie Victor Mihai
#
# Ce face scriptul:
#   1. intreaba daca Estul si Vestul au aceeasi ecuatie (Chow)
#   2. adauga variabila dummy est si interactiunea ei cu studiile
#   3. incearca alte forme functionale (log-log, termen patratic)
#   4. alege modelul final (model_5) si ii verifica ipotezele
#   5. face o prognoza pe scenarii pentru regiunea Sud-Est din Romania
#   6. compara modelul final cu Ridge, Lasso si Elastic Net
#
# Citeste: data/date_curate.csv (facut de partea 1)
# Scrie: output/03_*
#
# Structura urmeaza seminariile 7 si 8 si scriptul de regularizare de la curs
# Claude a verificat si ajutat la corectarea preliminara a codului R,
# la cererea echipei; folosirea lui este declarata in Anexa 1


library(dplyr)
library(ggplot2)
library(stargazer) # tabele de regresie
library(lmtest) # resettest, bptest, coeftest
library(sandwich) # vcovHC - erori standard robuste
library(tseries) # jarque.bera.test
library(caret) # RMSE, MAE
library(glmnet) # Ridge, Lasso, Elastic Net

date <- read.csv("data/date_curate.csv")

# Punctul de plecare: modelul din partea 2
model_2 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = date)


# 1. Au Estul si Vestul aceeasi ecuatie? (testul Chow, seminarul 8)
# H0: constanta si toate pantele sunt la fel in Est si in Vest
model_chow <- lm(cumparaturi ~ (lpib + studii + somaj + varsta + internet) * est, data = date)
anova(model_2, model_chow) # p < 0.05: ecuatiile difera
summary(model_chow)$coefficients # cea mai clara diferenta: est x studii


# 2. Dummy si interactiune
# 2.1 Doar dummy: aceeasi panta, constante diferite
model_3 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet + est, data = date)
summary(model_3)

# 2.2 Dummy si interactiune: studiile pot avea alt efect in Est
model_4 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet + est + studii:est,
              data = date)
summary(model_4)
anova(model_2, model_4) # est si interactiunea, impreuna

# Efectul studiilor in fiecare grup
b <- coef(model_4)
c(panta_vest = b[["studii"]], panta_est = b[["studii"]] + b[["studii:est"]])

# Coeficientul lui est singur se citeste la studii = 0, unde nu exista nicio regiune.
# Diferenta Est - Vest se citeste la nivelul mediu al studiilor (seminarul 8):
medie_studii <- mean(date$studii); medie_studii
b[["est"]] + b[["studii:est"]] * medie_studii

date <- date %>% mutate(grup = factor(est, levels = c(0, 1), labels = c("Vest", "Est")))
ggplot(date, aes(x = studii, y = cumparaturi, colour = grup)) +
  geom_point(alpha = 0.6) +
  geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
  labs(title = "Studiile superioare si cumparaturile online, in Est si in Vest",
       x = "Persoane cu studii superioare (%)", y = "Cumpara online (% din persoane)",
       colour = NULL) +
  theme_bw()
ggsave("output/03_interactiune.png", width = 8, height = 5)


# 3. Alte forme functionale
# 3.1 Log-log: coeficientii sunt elasticitati
model_log <- lm(log(cumparaturi) ~ lpib + log(studii) + log(somaj) + log(varsta) + log(internet),
                data = date)
summary(model_log)
resettest(model_log)
# R^2 nu se compara cu modelele de mai sus: aici y este log(cumparaturi) conform cursului 7

# 3.2 Termen patratic: efectul studiilor scade pe masura ce nivelul lor creste?
# Este de asteptat: procentul cumparatorilor nu poate trece de 100.
model_5 <- lm(cumparaturi ~ lpib + studii + I(studii^2) + somaj + varsta + internet +
                est + studii:est, data = date)
summary(model_5)
anova(model_4, model_5) # p < 0.05: termenul patratic conteaza
resettest(model_5)

b <- coef(model_5)
nivel <- c(20, 35, 50)
data.frame(studii = nivel,
           efect_vest = b[["studii"]] + 2 * b[["I(studii^2)"]] * nivel,
           efect_est  = b[["studii"]] + 2 * b[["I(studii^2)"]] * nivel + b[["studii:est"]])


# 4. Modelul final
stargazer(model_2, model_3, model_4, model_5, type = "text",
          column.labels = c("+ internet", "+ est", "+ est x studii", "+ studii patrat"),
          keep.stat = c("n", "rsq", "adj.rsq"))
stargazer(model_2, model_3, model_4, model_5, type = "html",
          column.labels = c("+ internet", "+ est", "+ est x studii", "+ studii patrat"),
          keep.stat = c("n", "rsq", "adj.rsq"), out = "output/03_modele.html")

# Alegem model_5. Ii verificam ipotezele, ca in partea 2:
resettest(model_5) # forma functionala
bptest(model_5) # homoscedasticitate
jarque.bera.test(residuals(model_5)) # normalitate
coeftest(model_5, vcov. = vcovHC(model_5, type = "HC1")) # erori robuste

# Rezista modelul fara punctele influente si fara Franta (date cu fiabilitate redusa)?
cook <- cooks.distance(model_5)
date$regiune[cook > 4 / nobs(model_5)]
summary(lm(formula(model_5), data = date[cook <= 4 / nobs(model_5), ]))$coefficients
summary(lm(formula(model_5), data = filter(date, tara != "FR")))$coefficients


# 5. Prognoza pe scenarii: regiunea Sud-Est (RO22)
# Este regiunea din Romania cu cele mai putine cumparaturi online
# Schimbam doar somajul, internetul si studiile; restul ramane ca in 2025
sud_est <- filter(date, cod == "RO22")
sud_est %>% select(regiune, cumparaturi, pib, studii, somaj, varsta, internet)

scenarii <- data.frame(
  scenariu = c("pesimist", "actual", "optimist"),
  lpib = sud_est$lpib,
  studii = sud_est$studii   + c( 0, 0,  5),
  somaj = sud_est$somaj    + c( 2, 0, -4),
  varsta = sud_est$varsta,
  internet = sud_est$internet + c(-3, 0,  5),
  est = 1)
scenarii

predict(model_5, newdata = scenarii, interval = "confidence") # media regiunilor de acest fel
predict(model_5, newdata = scenarii, interval = "prediction") # o singura regiune

prognoza <- data.frame(scenariu = scenarii$scenariu,
                       round(predict(model_5, newdata = scenarii, interval = "prediction"), 1))
write.csv(prognoza, "output/03_scenarii.csv", row.names = FALSE)

# Verificam daca scenariile raman in intervalul datelor (altfel ar fi extrapolare)
summary(date[date$est == 1, c("studii", "somaj", "internet")])


# 6. Ridge, Lasso si Elastic Net
# Aceiasi factori ca in model_5, deci estimam pe train, comparam pe test
# glmnet nu primeste o formula, deci facem noi coloanele pentru patrat si interactiune
date <- date %>% mutate(studii2 = studii^2, est_studii = est * studii)
train_set <- filter(date, set == "train")
test_set  <- filter(date, set == "test")
factori <- c("lpib", "studii", "studii2", "somaj", "varsta", "internet", "est", "est_studii")

x_train <- data.matrix(train_set[, factori]); y_train <- train_set$cumparaturi
x_test  <- data.matrix(test_set[, factori]);  y_test  <- test_set$cumparaturi

# lambda (cat de tare penalizam coeficientii) se alege prin validare incrucisata
set.seed(123); cv_ridge <- cv.glmnet(x_train, y_train, alpha = 0) # Ridge
set.seed(123); cv_lasso <- cv.glmnet(x_train, y_train, alpha = 1) # Lasso
set.seed(123); cv_en    <- cv.glmnet(x_train, y_train, alpha = 0.5) # Elastic Net
c(ridge = cv_ridge$lambda.min, lasso = cv_lasso$lambda.min, elastic = cv_en$lambda.min)

ridge <- glmnet(x_train, y_train, alpha = 0,   lambda = cv_ridge$lambda.min)
lasso <- glmnet(x_train, y_train, alpha = 1,   lambda = cv_lasso$lambda.min)
en <- glmnet(x_train, y_train, alpha = 0.5, lambda = cv_en$lambda.min)
ols <- lm(cumparaturi ~ lpib + studii + studii2 + somaj + varsta + internet + est + est_studii,
            data = train_set) # model_5, pe train

# Coeficientii unul langa altul
coeficienti <- data.frame(ols   = coef(ols),
                          ridge = as.vector(coef(ridge)),
                          lasso = as.vector(coef(lasso)),
                          en    = as.vector(coef(en)))
round(coeficienti, 3)
write.csv(round(coeficienti, 3), "output/03_coeficienti.csv")

png("output/03_lasso_cv.png", width = 1600, height = 1100, res = 200)
plot(cv_lasso) # eroarea in functie de lambda
dev.off()

# Previziuni pe test
p_ols <- predict(ols, newdata = test_set)
p_ridge <- as.vector(predict(ridge, newx = x_test))
p_lasso <- as.vector(predict(lasso, newx = x_test))
p_en <- as.vector(predict(en, newx = x_test))

# R^2 pe test, cu formula din scriptul de regularizare
r2 <- function(pred) 1 - sum((y_test - pred)^2) / sum((y_test - mean(y_test))^2)

comparatie <- data.frame(
  model = c("OLS (model_5)", "Ridge", "Lasso", "Elastic Net"),
  RMSE = c(RMSE(p_ols, y_test), RMSE(p_ridge, y_test), RMSE(p_lasso, y_test), RMSE(p_en, y_test)),
  MAE = c(MAE(p_ols, y_test), MAE(p_ridge, y_test), MAE(p_lasso, y_test), MAE(p_en, y_test)),
  R2 = c(r2(p_ols), r2(p_ridge), r2(p_lasso), r2(p_en)))
comparatie
write.csv(comparatie, "output/03_comparatie_regularizare.csv", row.names = FALSE)
