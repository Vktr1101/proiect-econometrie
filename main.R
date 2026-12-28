# Proiect Econometrie - Aplicatia 1: Cine cumpara online?
#
# Inainte de prima rulare:
# 1. Deschideti proiectul din fisierul proiect-econometrie.Rproj
# 2. Rulati comanda de mai jos in consola ca sa se instaleze pachetele necesare:
#    renv::restore()
# (daca lipseste vreun pachet separat, se poate instala cu install.packages("nume_pachet"))
# 3. Decomentati si rulati comanda de mai jos in consola o singura data pentru crearea 
#    folderului ce va contine toate fisierele .png .csv .html cu rezultatele finale
# dir.create("output", showWarnings = FALSE)

# Rulam cele 3 scripturi pe rand
# echo = TRUE ne arata in consola si codul, si rezultatele
source("scripts/01_date_si_descriptive.R", echo = TRUE, encoding = "UTF-8")
source("scripts/02_regresie_teste_corectii.R", echo = TRUE, encoding = "UTF-8")
source("scripts/03_dummy_prognoza_regularizare.R", echo = TRUE, encoding = "UTF-8")