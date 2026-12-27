# Partea 2: regresia, testele și corecțiile

Responsabil: Matei Sandu. Script: `scripts/02_regresie_teste_corectii.R`.

Explicațiile au fost scrise de Claude din rezultatele rulate în R 4.6.2. Ele spun **cum se citește** fiecare rezultat. Interpretarea economică o scrieți voi, vezi ultima secțiune.

**Regula folosită peste tot:** dacă p < 0,05, respingem H0. Dacă nu, spunem „nu respingem H0”, niciodată „acceptăm H0”.

## 1. Modelul de bază (`model_1`)

cumparaturi = β0 + β1·lpib + β2·studii + β3·somaj + β4·varsta + u

| Factor | Semn așteptat | Coeficient | p | Interval de încredere 95% |
|---|---|---|---|---|
| lpib | + | 8,58 | 0,002 | [3,27; 13,88] |
| studii | + | 0,44 | < 0,001 | [0,27; 0,60] |
| somaj | − | -0,76 | < 0,001 | [-1,17; -0,36] |
| varsta | − | -0,89 | < 0,001 | [-1,34; -0,43] |

**Cum se citește un coeficient:** ceilalți factori rămânând constanți,
- **studii:** o regiune cu 1 punct procentual în plus de persoane cu studii superioare are, în medie, cu 0,44 puncte procentuale mai mulți cumpărători online;
- **lpib:** este logaritmat, deci împărțim la 100. PIB mai mare cu 1% înseamnă cu circa 0,09 puncte procentuale mai mulți cumpărători;
- **somaj:** +1 punct procentual de șomaj, -0,76 puncte procentuale de cumpărători;
- **varsta:** +1 an la vârsta mediană, -0,89 puncte procentuale.

**Modelul în ansamblu:** F = 46,9, p < 0,001, deci modelul este valid. R² = 0,505: explică jumătate din diferențele dintre regiuni.

**Testul F pe grup:** PIB-ul și studiile contează împreună (F = 44,8, p < 0,001).

## 2. RESET: ceva lipsește, așa că reparăm

H0 la RESET: modelul are forma corectă. La `model_1`, p = 0,00005, deci **respingem H0**: modelul ratează ceva.

Factorul adăugat este `internet`, procentul celor care folosesc internetul zilnic. Rezultă `model_2`:

| Factor | Coeficient | p obișnuit | p robust |
|---|---|---|---|
| lpib | -3,54 | 0,156 | 0,142 |
| studii | 0,34 | < 0,001 | < 0,001 |
| somaj | -1,07 | < 0,001 | < 0,001 |
| varsta | -0,72 | < 0,001 | 0,005 |
| internet | 1,37 | < 0,001 | < 0,001 |

- **RESET trece:** p = 0,263, nu mai respingem H0.
- **R² crește** de la 0,505 la 0,680, iar R² ajustat de la 0,494 la 0,671. Testul F spune că adăugarea este justificată (F = 100,3, p < 0,001).
- **PIB-ul nu mai este semnificativ.** În `model_1`, PIB-ul prelua și efectul internetului, pentru că regiunile bogate sunt și mai conectate (corelație 0,63). Este exemplul clasic de variabilă omisă din Cursul 3.

## 3. Celelalte ipoteze

| Ipoteză | Test | p la `model_1` | p la `model_2` | Decizie pentru `model_2` |
|---|---|---|---|---|
| forma funcțională | RESET | < 0,001 | 0,263 | nu respingem H0, este în regulă |
| varianță constantă | Breusch-Pagan | 0,357 | **0,015** | respingem H0 |
| varianță constantă | White | 0,645 | 0,177 | nu respingem H0 |
| erori normale | Jarque-Bera | 0,814 | 0,889 | nu respingem H0, este în regulă |
| erori normale | Shapiro-Wilk | 0,295 | 0,329 | nu respingem H0, este în regulă |

**Puncte influente (Cook):** 9 regiuni depășesc pragul 4/n. Cea mai influentă este Guyane (Guyana Franceză), cu 0,46: populația ei are vârsta mediană de doar 27,4 ani. Nu eliminăm nimic automat; verificăm mai jos ce se întâmplă fără ele.

**Multicoliniaritate (VIF):** între 1,2 și 2,4, sub 5, deci nu este o problemă.

**Autocorelarea nu se testează**, pentru că datele nu sunt ordonate în timp. Durbin-Watson pe date transversale este o greșeală semnalată în Seminarul 6 și în Cursul 13.

**Cele două teste de varianță nu se pun de acord.** Alegem varianta prudentă: calculăm **erori standard robuste**. Coeficienții rămân aceiași, se schimbă doar erorile standard și p. Concluziile nu se schimbă.

## 4. Robustețe: rezistă rezultatele?

| | `model_1` | `model_2` | fără cele 9 puncte influente | fără Franța |
|---|---|---|---|---|
| lpib | 8,58\*\*\* | -3,54 | -7,46\*\*\* | -3,38 |
| studii | 0,44\*\*\* | 0,34\*\*\* | 0,40\*\*\* | 0,20\*\*\* |
| somaj | -0,76\*\*\* | -1,07\*\*\* | -1,18\*\*\* | -1,13\*\*\* |
| varsta | -0,89\*\*\* | -0,72\*\*\* | -1,01\*\*\* | -1,14\*\*\* |
| internet | | 1,37\*\*\* | 1,39\*\*\* | 1,51\*\*\* |
| n | 189 | 189 | 180 | 163 |
| R² ajustat | 0,494 | 0,671 | 0,739 | 0,722 |

În tabel, \*\*\* înseamnă p < 0,01.

- **Robuste:** studiile, șomajul, vârsta și internetul își păstrează semnul și semnificația peste tot.
- **Fragil:** PIB-ul își schimbă semnul de la un model la altul. Nu trageți o concluzie din coeficientul lui.

Franța este scoasă separat pentru că Eurostat marchează toate regiunile ei cu „fiabilitate redusă”.

## 5. Cât de bine prevede modelul?

Estimăm pe 153 de regiuni și verificăm pe celelalte 36.

| Model | RMSE | MAE |
|---|---|---|
| naiv (prezice mereu media) | 14,95 | 12,16 |
| `model_1` | 8,78 | 6,66 |
| `model_2` | 7,02 | 6,12 |

- **RMSE și MAE** sunt erori în puncte procentuale; mai mic înseamnă mai bine. MAE = 6,12 spune că modelul greșește, în medie, cu circa 6 puncte procentuale.
- `model_2` reduce RMSE la mai puțin de jumătate față de modelul naiv.
- **Validarea încrucișată cu 5 grupe** dă RMSE 7,73 și R² 0,67, apropiat de testul simplu.

## Întrebări posibile la verificarea orală

- **De ce ați adăugat internetul?** Pentru că RESET a respins modelul de bază, iar fără internet nu se poate cumpăra online.
- **Nu este internetul aproape același lucru cu y?** Sunt legate, dar diferite: media este 89% la internet și 72% la cumpărături. De aceea arătăm ambele modele, cu și fără el.
- **Ce faceți dacă Breusch-Pagan respinge?** Erori standard robuste, `vcovHC` de tip HC1.
- **R² mai mare înseamnă model mai bun?** Nu singur. Ne uităm la teorie, semne, semnificație, RESET și erorile pe setul de testare.
- **Ați demonstrat că studiile cresc cumpărăturile online?** Nu. Este o asociere între regiuni, nu o relație cauzală.

## De unde sunt metodele

Ordinea pașilor, RESET, Cook, robustețea și evaluarea: Seminarul 7. Regresia multiplă și variabila omisă: Cursul 3 și Seminarul 3. Testele t și F: Cursul 4 și Seminarul 4. Heteroscedasticitate, normalitate și erori robuste: Cursul 5 și Seminarul 5. VIF: Cursul 6 și Seminarul 6.

## Ce scrieți voi

1. De ce ne așteptăm la aceste semne? Motivele scurte din script sunt o propunere; legați-le de articolele citite.
2. De ce ar cumpăra mai puțin online regiunile cu șomaj mai mare sau cu populație mai în vârstă?
3. Ce înseamnă, economic, că PIB-ul nu mai contează după ce ținem cont de internet și de studii?
