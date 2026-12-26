# Proiect Econometrie

Proiect de analiză econometrică dezvoltat în **R** / **RStudio**. Mediul și dependențele sunt gestionate cu ajutorul pachetului **`renv`**, pentru ca toți membrii echipei să folosească exact aceleași versiuni ale librăriilor.

## Aplicația 1: „Cine cumpără online?”

* [GHID_PUSH.md](GHID_PUSH.md) – cine ce fișiere urcă, în ce ordine și cum.
* `scripts/` – cele trei părți ale analizei, care se rulează în ordine (01, 02, 03).
* `explicatii/` – cum se citește fiecare rezultat, câte un fișier pentru fiecare parte.
* `data/` și `output/` – datele Eurostat, graficele și tabelele.

---

## Structura proiectului

### Fișiere existente în prezent
* `proiect-econometrie.Rproj` – fișierul de configurare al proiectului RStudio (setează automat directorul de lucru).
* `main.R` – scriptul principal R al proiectului.
* `renv.lock` – fișierul de tip lockfile (echivalentul `package-lock.json` din Node.js) care conține versiunile exacte ale R și ale pachetelor folosite (momentan `tidyverse` și dependențele acestuia).
* `.Rprofile` – script care activează automat mediul izolat `renv` la deschiderea proiectului.
* `.gitignore` – exclude fișierele temporare RStudio (`.Rproj.user`, `.Rhistory`, `.RData`, `.Ruserdata`).
* `renv/` – conține scripturile interne de activare și configurare (`activate.R`, `settings.json`, `.gitignore`), ignorând automat librăria locală (`renv/library/`).

### Structură planificată (pe măsură ce adăugăm cod și date)
* `data/` – seturile de date brute și curățate (ex. `.csv`, `.xlsx`).
* `scripts/` – scripturi separate pe etape (ex. curățare date, statistici descriptive, modele și teste econometrice).
* `output/` – grafice, tabele și rezultate exportate.

---

## Cum rulezi proiectul local (pentru membrii echipei)

### 1. Clonare repository
```bash
git clone [https://github.com/Vktr1101/proiect-econometrie.git](https://github.com/Vktr1101/proiect-econometrie.git)
cd proiect-econometrie
```

### 2. Deschidere în RStudio
Deschide **întotdeauna** proiectul făcând dublu click pe `proiect-econometrie.Rproj` (sau din RStudio: **File → Open Project...**). În acest fel directorul de lucru și mediul `renv` se încarcă automat.

### 3. Instalarea pachetelor (la prima rulare)
În consola RStudio, rulează:
```r
renv::restore()
```
Această comandă citește `renv.lock` și instalează automat toate pachetele necesare la versiunile exacte ale proiectului.

---

## Flux de lucru pentru adăugarea de pachete noi

1. Instalează pachetul dorit în consola RStudio:
   ```r
   install.packages("nume_pachet")
   ```
2. Folosește-l în script cu `library(nume_pachet)`.
3. Actualizează fișierul `renv.lock` înainte de commit:
   ```r
   renv::snapshot()
   ```
4. Încarcă modificările pe GitHub (inclusiv `renv.lock` actualizat).

> **Notă:** Când tragi modificări noi de la colegi (`git pull`), dacă s-a modificat `renv.lock`, rulează din nou `renv::restore()` pentru a sincroniza pachetele.
