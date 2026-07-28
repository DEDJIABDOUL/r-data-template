#!/bin/bash
# ==============================================================================
# commit_v1.0.1.sh
# ------------------------------------------------------------------------------
# Script de commit pour la version v1.0.1 de r-data-template.
# A executer depuis la racine du depot (Git Bash / PowerShell avec git dans le PATH).
# Ne pousse PAS vers le remote : git push est laisse a part, a lancer explicitement
# une fois que tu as verifie le commit et le tag localement.
# ==============================================================================
set -e

# 1) Verification avant commit : relire ce qui va etre inclus
git status
git diff --stat

# 2) Stage explicite des fichiers de cette session (pas de "git add -A")
git add \
  .gitignore \
  CHANGELOG.md \
  CITATION.cff \
  README.md \
  R/genomic_analysis.R \
  R/import.R \
  R/load_all.R \
  R/machine_learning.R \
  R/model_evaluation.R \
  R/pipeline.R \
  R/utils.R \
  R/visualization.R \
  docs/README.md \
  docs/data_import.md \
  docs/machine_learning.md \
  docs/pipeline_resilience.md \
  documentation/ \
  examples/medical/README.md \
  examples/medical/analysis.R \
  renv.lock \
  tests/testthat/test-import.R \
  tests/testthat/test-machine_learning.R \
  tests/testthat/test-models.R \
  tests/testthat/test-pipeline.R \
  tests/testthat/test-survival_analysis.R \
  tests/testthat/test-visualization.R

# 3) Verifier ce qui est effectivement stage avant de commiter
git status

# 4) Commit
git commit -m "$(cat <<'EOF'
Release v1.0.1: pipeline resilience, multi-source import, ML bug fixes, HTML docs

- Fix train_ml_model()/evaluate_classification(): positive_class was silently
  inferred from alphabetical factor-level order in both functions, inverting
  sensitivity/specificity/ROC/AUC for outcomes where the positive class does
  not sort last (e.g. "Malade"/"Sain"). Now explicit and validated.
- Add R/pipeline.R (run_step()/pipeline_status()): error isolation and
  optional on-disk checkpointing for long-running scripts.
- Add import_multi() (R/import.R): combine several sources by stacking rows
  or joining on a key, with a column-alignment report.
- Add plot_ridgeline()/plot_lollipop()/plot_dumbbell()/plot_manhattan().
- Add first test coverage for survival_analysis.R and machine_learning.R.
- Pin randomForest/kernlab/xgboost/ggridges in renv.lock via renv::record().
- Add documentation/index.html: browsable HTML reference of every R/ module
  and function, illustrated end-to-end with the medical pipeline.

See CHANGELOG.md for full details.

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
EOF
)"

# 5) Tag annote de version
git tag -a v1.0.1 -m "v1.0.1"

# 6) Verification finale
git log --oneline -3
git tag -l -n1 v1.0.1

echo ""
echo "Commit et tag crees localement. Pour publier :"
echo "  git push origin main"
echo "  git push origin v1.0.1"
