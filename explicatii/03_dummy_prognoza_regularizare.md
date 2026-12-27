# Partea 3: dummy, interacțiuni, prognoză și regularizare

Responsabil: Ilie Victor Mihai. Script: `scripts/03_dummy_prognoza_regularizare.R`.

Explicațiile au fost scrise de Claude din rezultatele rulate în R 4.6.2. Ele spun **cum se citește** fiecare rezultat. Interpretarea economică o scrieți voi, vezi ultima secțiune.

Pornim de la `model_2` din partea 2 și adăugăm câte un lucru, verificând de fiecare dată dacă merită.

## 1. Au Estul și Vestul aceeași ecuație? (testul Chow)

H0: constanta și toate pantele sunt la fel în cele două grupuri. F = 4,95, p = 0,0001, deci **respingem H0**: ecuațiile diferă. Cea mai clară diferență este la studii (p < 0,001). Și la PIB apare una, mai slabă (p = 0,04); nu o păstrăm, ca modelul să rămână simplu.

## 2. Dummy și interacțiune

O **variabilă dummy** ia doar valorile 0 și 1. Aici `est` = 1 pentru regiunile din statele foste comuniste. Vestul este grupul de referință.

- **`model_3`, doar cu dummy:** coeficientul lui `est` este -2,56, cu p = 0,13. O diferență fixă între Est și Vest nu este semnificativă.
- **`model_4`, cu interacțiunea `studii:est`:** interacțiunea este -0,38, cu p < 0,001. Dummy-ul și interacțiunea contează împreună (F = 7,88, p < 0,001).

**Cum se citește interacțiunea:** un punct procentual în plus la studii este asociat cu +0,50 puncte procentuale la cumpărături în Vest și cu doar +0,11 în Est (0,50 − 0,38). Graficul `output/03_interactiune.png` arată cele două pante, fără să țină cont de ceilalți factori.

**Capcana:** în `model_4`, `est` singur este +11,05. Nu înseamnă că Estul cumpără mai mult. Coeficientul se citește la studii = 0, unde nu există nicio regiune. La nivelul mediu al studiilor (36,6%), diferența Est − Vest este **-3,02**.

## 3. Alte forme funcționale

**Log-log:** RESET respinge (p = 0,002), deci nu o păstrăm. R² nu se compară cu celelalte modele, pentru că aici variabila explicată este log(cumparaturi).

**Termen pătratic la studii (`model_5`):** coeficientul lui studii² este -0,017, cu p < 0,001. Semnul minus arată că efectul scade pe măsură ce studiile cresc. Este firesc să existe o limită, pentru că procentul de cumpărători nu poate trece de 100.

| Nivelul studiilor | Efectul unui punct în plus, Vest | Efectul unui punct în plus, Est |
|---|---|---|
| 20% | +1,04 | +0,60 |
| 35% | +0,54 | +0,09 |
| 50% | +0,03 | -0,41 |

Valoarea negativă din Est la 50% se bazează pe foarte puține regiuni (6 din Est trec de 47%), deci nu trageți o concluzie din ea.

## 4. Modelul final: `model_5`

| Factor | Coeficient | p robust |
|---|---|---|
| lpib | 2,38 | 0,434 |
| studii | 1,71 | < 0,001 |
| studii² | -0,017 | < 0,001 |
| somaj | -0,96 | < 0,001 |
| varsta | -0,68 | 0,002 |
| internet | 1,20 | < 0,001 |
| est | 15,95 | < 0,001 |
| studii × est | -0,45 | < 0,001 |

**De ce acesta?** Nu doar pentru R²:

| | `model_2` | `model_4` | `model_5` |
|---|---|---|---|
| R² ajustat | 0,671 | 0,694 | **0,729** |
| RESET (p) | 0,263 | 0,067 | **0,837** |
| Breusch-Pagan (p) | 0,015 | 0,056 | **0,184** |
| Jarque-Bera (p) | 0,889 | 0,381 | 0,167 |

`model_5` trece toate testele la 5%. Rezultatele rezistă și fără cele 12 puncte influente, și fără Franța: toți factorii, în afară de PIB, rămân semnificativi și cu același semn.

`studii` și `est` nu se citesc singure, pentru că apar și în pătrat, și în interacțiune. Folosiți tabelul de la punctul 3. Șomajul, vârsta și internetul se citesc direct.

**De recunoscut deschis:** am ajuns la `model_5` după ce am încercat mai multe variante pe aceleași date. De aceea p-value-urile lui pot părea puțin mai bune decât sunt.

## 5. Prognoza: regiunea Sud-Est din România

Sud-Est este regiunea din România cu cei mai puțini cumpărători online: 53,5% în 2025. Păstrăm PIB-ul și vârsta și schimbăm restul:

| Scenariu | Studii | Șomaj | Internet | Prognoză | Interval pentru medie | Interval pentru o regiune |
|---|---|---|---|---|---|---|
| pesimist | 14,1 | 13,3 | 83,0 | **48,2%** | [43,2; 53,1] | [33,6; 62,7] |
| actual | 14,1 | 11,3 | 86,0 | **53,7%** | [49,2; 58,2] | [39,3; 68,1] |
| optimist | 19,1 | 7,3 | 91,0 | **67,1%** | [63,7; 70,5] | [53,0; 81,2] |

- **Verificare:** pentru situația actuală modelul prezice 53,7%, iar valoarea reală este 53,5%. Regiunea face parte din datele de estimare, deci nu este un test independent.
- **Două intervale:** primul este pentru media regiunilor cu aceste caracteristici, al doilea pentru o singură regiune. Al doilea este mult mai larg, deci pentru o regiune anume prognoza este nesigură.
- **Limită:** șomajul de 13,3% din scenariul pesimist depășește maximul din Est (11,3%, chiar Sud-Est), deci este o ușoară extrapolare. În tot eșantionul există însă regiuni cu șomaj până la 24,9%.
- Mărimea schimbărilor (de exemplu +5 puncte la internet) este aleasă de noi, nu este o previziune oficială.

## 6. Ridge, Lasso și Elastic Net

Cele trei metode sunt regresii care **penalizează coeficienții mari**. Cât de tare, hotărăște λ, ales prin validare încrucișată.

| Metodă | Ce face cu coeficienții |
|---|---|
| Ridge (`alpha = 0`) | îi micșorează, dar nu îi face zero |
| Lasso (`alpha = 1`) | îi micșorează și poate face unii exact zero, deci alege variabile |
| Elastic Net (`alpha = 0.5`) | o combinație între cele două |

Comparația pe cele 36 de regiuni din setul de testare:

| Model | RMSE | MAE | R² pe test |
|---|---|---|---|
| **OLS (`model_5`)** | **6,69** | 5,83 | **0,800** |
| Elastic Net | 6,69 | **5,80** | 0,799 |
| Lasso | 6,70 | 5,81 | 0,799 |
| Ridge | 6,90 | 5,91 | 0,787 |

- **Diferențele sunt neglijabile.** Avem multe observații (153) și puțini factori (8), deci penalizarea nu are ce repara. Cursul 9 spune că acesta este rezultatul de așteptat.
- **Lasso face PIB-ul exact 0.** Se potrivește cu regresia, unde PIB-ul nu este semnificativ.
- **Păstrăm `model_5`:** prezice la fel de bine și, în plus, are teste și intervale de încredere, deci poate fi explicat.

`output/03_lasso_cv.png` arată eroarea pentru fiecare λ. Pe axă este −log(λ), deci penalizarea **scade** spre dreapta. Linia punctată din dreapta este λ cu eroarea minimă (`lambda.min`), cel folosit de noi; cea din stânga este `lambda.1se`. Cifrele de sus spun câți factori au rămas în model.

## Întrebări posibile la verificarea orală

- **De ce este `est` pozitiv, dacă Estul cumpără mai puțin?** Pentru că se citește la studii = 0. La nivelul mediu al studiilor diferența este negativă.
- **De ce nu ați folosit și o variabilă `vest`?** Ar fi capcana variabilelor dummy: est + vest = 1, adică exact constanta.
- **De ce comparați pe setul de testare și nu după R² din eșantion?** În eșantion, un model mai complicat pare mereu mai bun. Contează cum prezice pe date noi.
- **De ce λ minim?** Așa este în scriptul de la curs. Cursul 9 menționează și `lambda.1se`, care dă un model mai simplu.
- **Care sunt limitele?** Un singur an, asociere și nu cauzalitate, regiunile aceleiași țări seamănă între ele, Germania și Grecia lipsesc, testul are doar 36 de regiuni, iar modelul final a fost ales dintre mai multe variante.

## De unde sunt metodele

Dummy, interacțiuni, Chow, termen pătratic și RESET: Cursul 7 și Seminarul 8. Scenariul și cele două intervale: Seminarul 7. Ridge, Lasso și Elastic Net: Cursul 9 și scriptul de regularizare. Comparația pe test: Cursurile 9 și 13.

## Ce scrieți voi

1. De ce ar conta studiile mai puțin în Est decât în Vest?
2. Ce ar trebui să se întâmple în Sud-Est ca scenariul optimist să fie realist?
3. Concluziile proiectului: răspunsul la întrebare, comparația cu articolele, limitele și direcțiile viitoare.
