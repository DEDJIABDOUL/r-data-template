# Example: Genomic / Omics Workflow

A high-dimensional (p >> n) differential-expression workflow, built on the
reusable functions in [`R/genomic_analysis.R`](../../R/genomic_analysis.R).

```
High-dimensional data → QC → Transformation → PCA → Clustering → Multiple testing
```

## Data

**Simulated.** A synthetic expression matrix with **2,000 genes (rows) x 24
samples (columns)** — the standard bioinformatics orientation, the opposite
of the usual statistics convention. 12 samples are `"Control"`, 12 are
`"Treated"`; a real signal is injected into the first 100 genes for the
`"Treated"` condition, so differential-expression detection has ground truth
to recover (`analysis.R` prints how many of the 100 true positives were
found).

## What the script does

1. **Simulate** the expression matrix and sample metadata.
2. **Quality control / filtering** — `filter_low_expression()` drops the
   bottom 10% by mean expression and any invariant gene.
3. **Normalisation** — `normalize_expression()` (defensive log2 transform;
   see the docstring for when to use `edgeR`/`DESeq2` instead, on real raw
   RNA-seq counts).
4. **PCA (sample QC)** — `run_pca_omics()` checks that samples separate by
   `condition`, not by `batch` (batch effects).
5. **Differential expression** — `differential_expression()`: uses `limma`
   (moderated t-statistics, empirical Bayes) when installed, otherwise falls
   back to a per-gene Welch t-test with Benjamini-Hochberg FDR correction
   (less powerful — it does not borrow information across genes — but
   requires no Bioconductor installation).
6. **Volcano plot and heatmap** — `plot_volcano()`, `plot_heatmap_de()` of
   the top significant genes (per-gene z-scores).
7. **Report** — `generate_report()` (plain text) and `generate_report_pdf()`
   (PDF with the sample PCA and volcano plot embedded).

## Run it

```bash
# From the repository root
Rscript examples/genomic/analysis.R
```

Outputs are written to `examples/genomic/results/{figures,tables,reports}/`.

## Going further

This example intentionally stays close to the template's built-in fallback
(no Bioconductor required). For real projects:

* **Raw RNA-seq counts** — use `DESeq2::DESeqDataSetFromMatrix()` or
  `edgeR::DGEList()` instead of the log2 fallback.
* **Enrichment analysis** — `clusterProfiler::enrichGO()` / `gseKEGG()`.
* **Batch correction** — add `+ batch` to the design formula passed to
  `limma::lmFit()`.
* **Single-cell data** — `Seurat` is the standard toolkit; the QC/PCA
  principles here still apply, but the matrix representation differs.

See [`docs/genomic_data.md`](../../docs/genomic_data.md) for details.
