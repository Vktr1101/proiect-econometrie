# Ghid: cine ce urcă pe GitHub

Aplicația 1, „Cine cumpără online?”. Termen de încărcare pe platformă: **30 decembrie 2026**.

## De știt înainte

**Codul, tabelele, graficele și explicațiile au fost făcute de Claude (Anthropic), la cererea echipei.** Un push pe GitHub arată cine a urcat fișierul, nu cine l-a scris. În Anexa 1 treceți deschis că Claude a scris codul, iar la fiecare membru ce a făcut de fapt: a rulat, a verificat, a scris interpretările și concluziile.

Verificarea orală este individuală și valorează 30 din cele 40 de puncte. De aceea fiecare **rulează și înțelege partea lui înainte de push**, apoi citește și părțile celorlalți.

## Cine ce urcă

| Ordinea | Cine | Fișiere |
|---|---|---|
| 1 | **Andrei** (deja urcat) | `data/date_eurostat.xlsx`, `data/date_curate.csv`, `scripts/01_date_si_descriptive.R`, toate fișierele `output/01_…`, `explicatii/01_date_si_descriptive.md`, plus fișierele comune: `renv.lock`, `README.md`, `GHID_PUSH.md` |
| 2 | **Matei** | `scripts/02_regresie_teste_corectii.R`, toate fișierele `output/02_…`, `explicatii/02_regresie_teste_corectii.md` |
| 3 | **Victor** | `scripts/03_dummy_prognoza_regularizare.R`, toate fișierele `output/03_…`, `explicatii/03_dummy_prognoza_regularizare.md`, `main.R` |

Victor urcă ultimul pentru că `main.R` rulează toate cele trei părți și are nevoie de scriptul lui Matei. Până atunci repo-ul este incomplet, ceea ce este normal.

Matei și Victor primesc fișierele de la Andrei, fiecare într-un folder cu numele lui. Folderul are deja structura din repo (`scripts`, `output`, `explicatii`).

## Pașii pentru Matei și Victor

**1. Luați ultima versiune.** În RStudio deschideți `proiect-econometrie.Rproj`, apoi în fila Terminal:

```bash
git pull
```

Dacă nu aveți încă proiectul pe calculator, îl descărcați o singură dată:

```bash
git clone https://github.com/Vktr1101/proiect-econometrie.git
```

Ca să puteți face push, contul vostru de GitHub trebuie să fie adăugat de Victor la repo (Settings, apoi Collaborators).

**2. Instalați pachetele** (durează câteva minute prima dată). În Consolă:

```r
renv::restore()
```

Până urcă toți trei, la deschiderea proiectului apare mesajul „The project is out-of-sync”. Este normal: `renv.lock` conține deja pachetele pentru toate cele trei părți. **Nu rulați `renv::snapshot()` până atunci**, pentru că ar scoate din listă pachetele colegilor.

**3. Copiați conținutul folderului vostru** peste folderul proiectului. Folderele `scripts`, `output` și `explicatii` se completează. Doar la Victor, Windows întreabă dacă înlocuiește `main.R`: răspundeți Da.

**4. Rulați și înțelegeți partea voastră.** Deschideți scriptul vostru și rulați-l linie cu linie, cu Ctrl+Enter, având alături fișierul din `explicatii`. Dacă un rezultat diferă de cel din explicații, opriți-vă și întrebați înainte de push.

**5. Urcați fișierele.** În Terminal, **Matei**:

```bash
git pull
git add scripts/02_regresie_teste_corectii.R output/02_* explicatii/02_regresie_teste_corectii.md
git status
git commit -m "Partea 2: regresia, testele si corectiile"
git push
```

**Victor**, după ce a urcat Matei:

```bash
git pull
git add scripts/03_dummy_prognoza_regularizare.R output/03_* explicatii/03_dummy_prognoza_regularizare.md main.R
git status
git commit -m "Partea 3: dummy, prognoza si regularizare"
git push
```

`git status` trebuie să arate cu verde doar fișierele voastre. Dacă apare altceva, nu dați commit și întrebați.

**6. Verificarea finală**, făcută de oricine după ce au urcat toți trei: `git pull`, apoi în Consolă

```r
source("main.R")
```

Trebuie să ruleze fără erori de la început la sfârșit.

## Ce nu se urcă

Repo-ul este public. Nu urcați cursurile, seminariile, cerințele sau proiectele-model ale profesoarei.

## Ce nu apare în cursuri și seminarii

Toate metodele econometrice sunt din materiale; sursa fiecăreia este în fișierele din `explicatii`. În afara lor sunt doar câteva funcții ajutătoare din R, fără legătură cu econometria:

| Funcție | La ce folosește | De unde este |
|---|---|---|
| `merge()` | unește două tabele după codul regiunii | R de bază, `?merge` |
| `nchar()`, `substr()` | numără caracterele unui cod, ia primele două litere | R de bază, `?nchar`, `?substr` |
| `median()`, `max()` | mediana și maximul | R de bază |
| `write.csv()` | salvează un tabel | R de bază, `?write.csv` |
| `ggsave()` | salvează un grafic făcut cu ggplot | pachetul ggplot2, `?ggsave` |
| `png()`, `dev.off()` | salvează un grafic obișnuit | R de bază, `?png` |
| `formula()` | ia ecuația unui model deja estimat, ca să nu o scriem din nou | R de bază, `?formula` |
| `source()` | rulează un script întreg (doar în `main.R`) | R de bază, `?source` |

Pachetul `renv` nu apare nici el în cursuri; l-a pus Victor în proiect, ca toți să aveți aceleași versiuni.
