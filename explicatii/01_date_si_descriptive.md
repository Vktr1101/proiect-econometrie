# Partea 1: datele și analiza exploratorie

Responsabil: Stoica Andrei. Script: `scripts/01_date_si_descriptive.R`.

Explicațiile au fost scrise de Claude din rezultatele rulate în R 4.6.2. Ele spun **cum se citește** fiecare rezultat. De ce arată așa (interpretarea economică) scrieți voi, vezi ultima secțiune.

## Întrebarea

Ce explică diferențele dintre regiunile Uniunii Europene la procentul de persoane care cumpără online?

O observație înseamnă **o regiune** (de exemplu Sud-Est), nu o persoană și nu o țară. Datele sunt transversale: multe regiuni, un singur moment.

## 1. Variabilele și sursa lor

Toate vin de la Eurostat și au fost descărcate pe 26.12.2026. Filtrele și linkurile exacte sunt în `data/date_eurostat.xlsx`, foaia `surse`.

| Variabilă | Ce măsoară | Unitate | An | Set Eurostat |
|---|---|---|---|---|
| `cumparaturi` (y) | persoane care au cumpărat online în ultimele 12 luni | % din persoane | 2025 | `isoc_r_blt12_i` |
| `pib` | PIB pe locuitor la paritatea puterii de cumpărare | PPS | 2024 | `nama_10r_2gdp` |
| `studii` | persoane de 25-64 de ani cu studii superioare | % | 2025 | `edat_lfse_04` |
| `somaj` | rata șomajului, 15-74 de ani | % | 2025 | `lfst_r_lfu3rt` |
| `varsta` | vârsta mediană a populației | ani | 2025 | `demo_r_pjanind2` |
| `internet` | persoane care folosesc internetul zilnic | % din persoane | 2025 | `isoc_r_iuse_i` |

În script mai creăm `lpib` (logaritmul PIB-ului) și `est` (1 pentru statele foste comuniste, 0 pentru restul). PIB-ul este din 2024, ceilalți indicatori sunt din 2025.

**PPS** este o monedă artificială care elimină diferențele de prețuri dintre țări. **NUTS 2** este nivelul de regiune folosit de Eurostat; România are 8 astfel de regiuni.

## 2. Curățarea datelor

| Pas | Ce facem | Rămân |
|---|---|---|
| 1-2 | păstrăm regiunile NUTS 2 (cod de 4 caractere) din Uniunea Europeană | 190 |
| 3 | scoatem regiunile cu valori lipsă: doar Lubuskie (PL43), fără rata șomajului | **189** |

Cele 189 de regiuni sunt din 25 de state. **Germania și Grecia lipsesc**, pentru că Eurostat nu publică la acest nivel procentul de cumpărători online.

## 3. Statistici descriptive

| Variabilă | Medie | Mediană | Abatere standard | Minim | Maxim | Asimetrie | Boltire |
|---|---|---|---|---|---|---|---|
| cumparaturi | 72,05 | 71,65 | 13,32 | 37,73 | 96,21 | -0,15 | 2,48 |
| pib | 37.425 | 33.700 | 14.510 | 16.300 | 107.200 | 1,68 | 7,08 |
| lpib | 10,47 | 10,43 | 0,35 | 9,70 | 11,58 | 0,47 | 3,30 |
| studii | 36,59 | 36,70 | 11,54 | 13,40 | 65,60 | 0,22 | 2,63 |
| somaj | 6,34 | 5,50 | 3,60 | 1,50 | 24,90 | 2,00 | 9,34 |
| varsta | 44,72 | 44,80 | 3,42 | 27,40 | 52,60 | -0,57 | 5,60 |
| internet | 89,41 | 89,28 | 5,50 | 77,25 | 100,00 | -0,05 | 2,25 |

**Cum se citește:**
- **Media și mediana lui `cumparaturi` sunt aproape egale**, iar asimetria este aproape de 0: distribuția este destul de simetrică.
- **Abaterea standard de 13,32** spune cât de mult se depărtează, de obicei, o regiune de medie. Este reperul cu care comparăm mai târziu erorile modelului.
- **Asimetrie pozitivă** înseamnă coadă la dreapta: câteva regiuni cu valori foarte mari (la `pib` și la `somaj`).
- **Boltirea** se compară cu 3, valoarea distribuției normale. Peste 3 înseamnă mai multe valori extreme.

**De ce logaritmăm PIB-ul?** Asimetria scade de la 1,68 la 0,47. Cursul 7 recomandă logaritmarea valorilor monetare. Procentele și vârsta nu se logaritmează.

**Extremele:** cel mai puțin se cumpără online în Yugoiztochen, Bulgaria (37,7%), cel mai mult în Flevoland, Olanda (96,2%).

## 4. Graficele

| Fișier din `output` | Ce arată |
|---|---|
| `01_histograme.png` | forma distribuției fiecărei variabile |
| `01_boxplot_est_vest.png` | Vest: media 73,9% (130 de regiuni). Est: media 68,0% (59 de regiuni). Linia groasă din cutie este mediana |
| `01_romania.png` | 7 din cele 8 regiuni ale României sunt sub media eșantionului (72,1%); doar București-Ilfov (73,9%) o depășește |
| `01_factori_vs_y.png` | fiecare factor față de y. Panta urcă la internet, PIB și studii și coboară la șomaj și vârstă |
| `01_corelatii.png` | corelațiile dintre toate variabilele |

**Corelațiile cu y:** internet 0,71; studii 0,63; lpib 0,57; vârstă -0,41; șomaj -0,23. Toate au semnul așteptat.

**Corelațiile dintre factori:** cea mai mare este 0,63 (lpib cu studii și lpib cu internet), sub pragul de 0,85, deci nu ne așteptăm la multicoliniaritate gravă. Partea 2 verifică asta cu VIF.

O corelație arată că două lucruri merg împreună, nu că unul îl produce pe celălalt.

## 5. Antrenare și testare

Împărțim regiunile în două: 153 pentru estimare (`train`) și 36 pentru verificare (`test`). Modelul este verificat astfel pe regiuni pe care nu le-a văzut. `set.seed(123)` face ca împărțirea să fie aceeași de fiecare dată.

## Întrebări posibile la verificarea orală

- **Ce fel de date sunt?** Transversale: 189 de regiuni, un singur moment.
- **De ce regiuni și nu țări?** Uniunea are doar 27 de țări, prea puține pentru atâția factori. Cu regiuni avem 189 de observații.
- **De unde sunt datele și cât de bune sunt?** Din anchete și statistici oficiale Eurostat. Toate cele 26 de regiuni ale Franței au steagul „fiabilitate redusă” la cumpărături și la internet; partea 2 verifică dacă rezultatele rezistă fără ele.
- **Ce s-a eliminat?** O singură regiune, Lubuskie, pentru că îi lipsește rata șomajului.

## De unde sunt metodele

Citire, curățare și descriptive: Seminariile 1 și 7. Asimetrie și boltire: Seminarul 1. Corelații: Seminarul 7. Logaritmare: Cursul 7. Împărțirea train/test: Seminarul 7 și Cursul 8.

## Ce scrieți voi

1. Introducerea: de ce este interesantă tema și ce spun articolele alese.
2. Un comentariu la descriptive: ce vă surprinde la distanța dintre 37,7% și 96,2%?
3. Un comentariu la România: de ce credeți că doar București-Ilfov depășește media?

Citați explicit articolul Gavrila-Paven (2026), https://doi.org/10.3390/jtaer21110397. Folosește aproape aceleași date și aceeași întrebare, deci trebuie spus ce este diferit la voi.
