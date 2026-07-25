# Guide d'utilisation — `analyse_donnees_template.R`

Template modulaire d'analyse de données avec R (26 sections, ~2900 lignes commentées).
Le fichier `.R` est le livrable principal ; ce guide ne fait que l'accompagner.

---

## 1. Installer les dépendances

Aucune action manuelle : la **section 02** vérifie chaque package avec
`requireNamespace()` et n'installe que ceux qui manquent (`AUTO_INSTALL <- TRUE`).

Pour une première installation manuelle du socle :

```r
install.packages(c("dplyr","tidyr","readr","stringr","purrr","tibble","janitor",
                   "ggplot2","scales","patchwork","RColorBrewer",
                   "rstatix","broom","car","effectsize",
                   "caret","pROC","survival","survminer","readxl","DBI"))

# Bioconductor (uniquement si RUN_OMICS <- TRUE)
install.packages("BiocManager"); BiocManager::install(c("limma","DESeq2","edgeR"))
```

**Test immédiat** : le template fonctionne tel quel avec `DATA_SOURCE <- "demo"`
(jeu UCI Heart Disease, celui de votre formation). Ouvrez le fichier dans RStudio
et exécutez-le : vous obtiendrez une analyse complète dans `results/`.

---

## 2. Configurer le projet

Tout se passe dans la **section 01**. C'est en principe la seule à modifier.

```r
PROJECT_NAME    <- "Etude_Biomarqueurs_2026"
DATA_TYPE       <- "clinical"     # medical | clinical | biological | genomic | omics | experimental
DATA_SOURCE     <- "csv"          # csv | excel | sql | rds | demo
DATA_FILE       <- "data/raw/cohorte.csv"
TARGET_VARIABLE <- "deces"        # variable à expliquer
GROUP_VARIABLE  <- "traitement"   # variable de comparaison
PROBLEM_TYPE    <- "classification"
SEED            <- 123
```

---

## 3. Importer un nouveau dataset

| Format | À faire |
|---|---|
| CSV | `DATA_SOURCE <- "csv"`, ajuster `DATA_FILE`, `CSV_SEP` (`";"` pour un export Excel français), `CSV_DEC` (`","`) |
| Excel | `DATA_SOURCE <- "excel"`, `EXCEL_SHEET <- "Feuil1"` |
| RDS | `DATA_SOURCE <- "rds"` |
| SQL | `DATA_SOURCE <- "sql"`, puis éditer `import_sql()` (driver, base, requête) |

Ajouter une source : écrire `import_xxx()` renvoyant un `data.frame`, puis ajouter
`"xxx" = import_xxx(),` dans le `switch()` de `import_data()` (section 04).

Vérifiez `NA_STRINGS` : c'est là qu'on déclare les codes manquants
(`"?"`, `"999"`, `"N/A"`…) — le `"?"` de votre formation est ainsi géré à l'import.

---

## 4. Variables à modifier après un changement de dataset

| Section | Variable | Rôle |
|---|---|---|
| 01 | `TARGET_VARIABLE`, `GROUP_VARIABLE`, `ID_VARIABLE` | variables clés |
| 01 | `EXCLUDE_FROM_MODEL` | variables interdites de modèle (identifiants, dérivées, post-outcome) |
| 06 | `bornes` | valeurs physiologiquement plausibles par variable |
| 07 | `VARS_FACTOR`, `VARS_NUMERIC`, `VARS_DATE` | **le plus important** : typage explicite |
| 07 | blocs `recode_safe()` | libellés lisibles des modalités |
| 08 | `MISSING_STRATEGY` | `none` / `drop_rows` / `median_mode` / `mice` |
| 10 | variables dérivées | classes d'âge, IMC, ratios… |

> Une variable qualitative codée `0/1/2` et laissée en numérique fausse **tous**
> les tests et modèles. Le typage de la section 07 est l'étape critique.

---

## 5. Activer / désactiver les modules

Section 01bis, un booléen par module :

```r
RUN_QC <- TRUE ; RUN_EDA <- TRUE ; RUN_TESTS <- TRUE
RUN_ML <- TRUE ; RUN_SURVIVAL <- FALSE ; RUN_OMICS <- FALSE
```

Certains s'activent seuls : `DATA_TYPE = "genomic"` → `RUN_OMICS <- TRUE` ;
`TIME_VARIABLE` + `EVENT_VARIABLE` renseignés → `RUN_SURVIVAL <- TRUE`.

Chaque module est protégé par `has_pkg()` : si un package manque, la section est
ignorée sans interrompre le script.

---

## 6. Adapter aux données médicales / cliniques

```r
DATA_TYPE <- "medical" ; PROBLEM_TYPE <- "classification"
TARGET_VARIABLE <- "outcome" ; GROUP_VARIABLE <- "outcome"
```

Workflow : sections 05→12 (Tableau 1 descriptif par groupe) → 14 (tests avec
correction des comparaisons multiples et tailles d'effet) → 16 (régression
logistique, odds ratios ajustés + forest plot, VIF, Hosmer-Lemeshow) → 18-20
(ML, matrice de confusion, ROC/AUC).

Points d'attention : définir la modalité de référence de l'outcome
(`relevel(..., ref = "Non")`), régler `CLASS_THRESHOLD` selon l'usage
(dépistage → seuil abaissé pour privilégier la sensibilité), renseigner les
`bornes` de plausibilité en section 06.

---

## 7. Adapter aux données biologiques / expérimentales

```r
DATA_TYPE <- "biological" ; GROUP_VARIABLE <- "condition"
RUN_DIMRED <- TRUE
```

Sections utiles : 11 (violon + boxplot + jitter avec p-value annotée),
13 (barres ± SEM, facettes, planche multi-panneaux patchwork),
14 (Kruskal-Wallis / ANOVA + post-hoc), 15 (corrélations), 17 (ACP, k-means, CAH).

Pour des mesures répétées sur les mêmes sujets : `PAIRED_TESTS <- TRUE`, et
préférer un modèle mixte (`lme4::lmer`) à l'ANOVA classique.

---

## 8. Adapter aux données génomiques / omiques

```r
DATA_TYPE <- "genomic"   # active RUN_OMICS et RUN_DIMRED
```

Section 22 : remplacez le bloc de simulation par vos deux objets —

```r
expr_matrix <- as.matrix(read.csv("data/raw/expression.csv", row.names = 1)) # gènes × échantillons
sample_meta <- read.csv("data/raw/metadata.csv", row.names = 1)              # 1 ligne / échantillon
stopifnot(identical(colnames(expr_matrix), rownames(sample_meta)))
```

Le pipeline enchaîne : filtrage → normalisation → ACP (contrôle des effets de lot)
→ analyse différentielle (`limma`, repli par tests univariés si Bioconductor absent)
→ correction FDR → volcano plot → heatmap.

Réglez `FDR_SEUIL` et `LFC_SEUIL`. Pour des comptages bruts RNA-seq, passez à
`DESeq2` ou `edgeR` (pistes indiquées en fin de section 22). Pour corriger un
effet de lot : `model.matrix(~ lot + condition, data = sample_meta)`.

---

## Arborescence produite

```
results/
├── tables/        14_tests_statistiques.csv, 16_odds_ratios.csv, 19_metriques_*.csv …
├── figures/       PNG 300 dpi
├── models/        modeles .rds + session .RData
├── predictions/   predictions_*.csv
└── reports/       rapport_synthese.txt, log, inventaire
data/processed/    données finales (.csv + .rds)
```

## Bonnes pratiques

Travaillez dans un projet RStudio (`.Rproj`), chemins relatifs via `here::here()`,
versions figées avec `renv::init()` / `renv::snapshot()`, versionnement Git en
excluant `data/raw/` et `results/`. Jamais de données patients identifiantes sur
un dépôt public. La checklist complète est en section 26 du template.
