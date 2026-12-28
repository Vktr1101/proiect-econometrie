# Proiect Econometrie - Aplicatia 1: Cine cumpara online?
# Partea 2: regresia multipla, testele si corectiile
# Responsabil: Sandu Matei
#
# Ce face scriptul:
#   1. scrie modelul si semnele asteptate
#   2. estimeaza modelul de baza si testeaza coeficientii
#   3. verifica forma functionala (RESET) si repara modelul
#   4. verifica celelalte ipoteze, in ordinea din seminarul 7
#   5. corecteaza erorile standard (erori robuste)
#   6. compara mai multe variante ale modelului (robustete)
#   7. verifica previziunile pe setul de testare
#
# Citeste: data/date_curate.csv (facut de partea 1)
# Scrie: output/02_*
#
# Structura urmeaza seminarul 7
# Claude a verificat si ajutat la corectarea preliminara a codului R,
# la cererea echipei; folosirea lui este declarata in Anexa 1


library(dplyr)
library(ggplot2)
library(stargazer) # tabele de regresie
library(lmtest) # resettest, bptest, coeftest
library(sandwich) # vcovHC - erori standard robuste
library(car) # vif
library(tseries) # jarque.bera.test
library(caret) # RMSE, MAE, train

date <- read.csv("data/date_curate.csv")
nrow(date) # 189 de regiuni


# 1. Modelul si semnele asteptate
# cumparaturi = b0 + b1*lpib + b2*studii + b3*somaj + b4*varsta + u
#
# lpib (+) venituri mai mari, deci mai multi bani de cheltuit
# studii (+) competente digitale mai bune si mai multa incredere in plata online
# somaj (-) mai putini oameni cu venituri stabile
# varsta (-) populatia mai in varsta foloseste mai putin magazinele online


# 2. Modelul de baza
model_1 <- lm(cumparaturi ~ lpib + studii + somaj + varsta, data = date)
summary(model_1)
confint(model_1) # intervale de incredere 95%

# Conteaza PIB-ul si studiile impreuna? Testul F pe grup conform seminarului 4
anova(lm(cumparaturi ~ somaj + varsta, data = date), model_1)


# 3. Forma functionala: testul RESET
# H0: modelul este corect specificat
resettest(model_1) # p < 0.05: respingem H0, modelului ii lipseste ceva

# Ce am omis? Cine nu foloseste internetul nu poate cumpara online.
# Adaugam procentul celor care folosesc internetul zilnic, cu semn asteptat (+).
model_2 <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = date)
summary(model_2)
confint(model_2)
anova(model_1, model_2) # p < 0.05: internetul aduce informatie noua
resettest(model_2) # p > 0.05: nu mai respingem H0


# 4. Celelalte ipoteze, pentru model_2
date <- date %>% mutate(e = residuals(model_2), yhat = fitted(model_2))
n <- nobs(model_2)

# 4.1 Puncte influente: distanta Cook
cook <- cooks.distance(model_2)
date %>% mutate(cook = cook) %>% filter(cook > 4 / n) %>%
  select(cod, regiune, cumparaturi, yhat, cook) %>% arrange(-cook)
# Nu le eliminam automat, le verificam la robustete (sectiunea 6)

# 4.2 Multicoliniaritate: VIF
vif(model_2) # toate sub 5: nicio problema

# 4.3 Homoscedasticitate
ggplot(date, aes(x = yhat, y = e)) +
  geom_point(colour = "#257de0", alpha = 0.6) +
  geom_hline(yintercept = 0, colour = "#191919") +
  labs(title = "Reziduuri si valori ajustate, model_2", x = "Valori ajustate", y = "Reziduuri") +
  theme_bw()
ggsave("output/02_reziduuri.png", width = 7, height = 4.5)

# H0: varianta erorilor este constanta
bptest(model_2) # Breusch-Pagan
bptest(model_2, ~ yhat + I(yhat^2), data = date) # White, varianta cu yhat si yhat^2 (seminarul 5)

# 4.4 Autocorelare
# Nu testam: sunt date transversale, iar ordinea regiunilor nu conteaza
# Durbin-Watson se foloseste la serii de timp (seminarul 6 si cursul 13)

# 4.5 Normalitatea erorilor
# H0: erorile sunt distribuite normal
jarque.bera.test(date$e)
shapiro.test(date$e)
ggplot(date, aes(sample = e)) +
  stat_qq(colour = "#257de0", alpha = 0.6) + stat_qq_line(colour = "#191919") +
  labs(title = "Graficul Q-Q al reziduurilor, model_2",
       x = "Cuantile teoretice", y = "Cuantilele reziduurilor") +
  theme_bw()
ggsave("output/02_qq.png", width = 6, height = 4.5)

# 4.6 Sinteza ipotezelor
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
sinteza # valorile sunt p-value; sub 0.05 respingem H0
write.csv(sinteza, "output/02_ipoteze.csv", row.names = FALSE)


# 5. Corectia: erori standard robuste
# Breusch-Pagan respinge H0, White nu. Mergem pe varianta prudenta: erori robuste.
# Coeficientii raman aceiasi; se recalculeaza erorile standard, t si p.
coeftest(model_2, vcov. = vcovHC(model_2, type = "HC1"))


# 6. Robustete: rezista rezultatele?
# fara punctele influente (Cook)
model_2_cook <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet,
                   data = date[cook <= 4 / n, ])
# fara Franta: Eurostat marcheaza toate regiunile ei cu "fiabilitate redusa"
model_2_fr <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet,
                 data = filter(date, tara != "FR"))

stargazer(model_1, model_2, model_2_cook, model_2_fr, type = "text",
          column.labels = c("de baza", "+ internet", "fara influente", "fara Franta"),
          keep.stat = c("n", "rsq", "adj.rsq"))
stargazer(model_1, model_2, model_2_cook, model_2_fr, type = "html",
          column.labels = c("de baza", "+ internet", "fara influente", "fara Franta"),
          keep.stat = c("n", "rsq", "adj.rsq"), out = "output/02_robustete.html")


# 7. Cat de bine prevede modelul?
# Estimam pe setul de antrenare si verificam pe regiuni pe care modelul nu le-a vazut
train_set <- filter(date, set == "train")
test_set  <- filter(date, set == "test")
c(train = nrow(train_set), test = nrow(test_set))

m1_train <- lm(cumparaturi ~ lpib + studii + somaj + varsta, data = train_set)
m2_train <- lm(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = train_set)
pred_1     <- predict(m1_train, newdata = test_set)
pred_2     <- predict(m2_train, newdata = test_set)
pred_naiv  <- rep(mean(train_set$cumparaturi), nrow(test_set)) # modelul naiv: media

evaluare <- data.frame(
  model = c("naiv (media)", "model_1", "model_2"),
  RMSE  = c(RMSE(pred_naiv, test_set$cumparaturi), RMSE(pred_1, test_set$cumparaturi),
            RMSE(pred_2, test_set$cumparaturi)),
  MAE   = c(MAE(pred_naiv, test_set$cumparaturi), MAE(pred_1, test_set$cumparaturi),
            MAE(pred_2, test_set$cumparaturi)))
evaluare
sd(date$cumparaturi) # reperul: abaterea standard a lui y
write.csv(evaluare, "output/02_evaluare_test.csv", row.names = FALSE)

# Validare incrucisata cu 5 grupe (seminarul 7)
set.seed(123)
cv <- train(cumparaturi ~ lpib + studii + somaj + varsta + internet, data = date,
            method = "lm", trControl = trainControl(method = "cv", number = 5))
cv$results[, c("RMSE", "Rsquared", "MAE")]