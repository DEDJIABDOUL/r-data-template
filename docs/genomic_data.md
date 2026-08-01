# Genomic / Omics Data

See [`examples/genomic/`](../examples/genomic/) for a complete, runnable
differential-expression workflow on a simulated expression matrix, and
[`R/genomic_analysis.R`](../R/genomic_analysis.R) for the implementation.

## What makes omics data different

1. **High dimension (p >> n).** Tens of thousands of genes for a few dozen
   samples. Classical per-feature methods overfit; `limma` addresses this by
   borrowing information across genes (empirical Bayes moderated
   t-statistics) rather than treating each gene in isolation.
2. **Multiple testing at scale.** 20,000 tests at α = 0.05 yields ~1,000
   false positives by chance alone. FDR correction
   (Benjamini-Hochberg) is **mandatory**, not optional — see
   [`statistics.md`](statistics.md).
3. **Normalisation is required before any comparison** — sequencing depth
   and batch effects otherwise dominate real biological signal.
4. **Batch effects.** Always verify via PCA that samples separate by
   biological condition, not by processing date/batch.
5. **Matrix orientation.** Genes (features) in rows, samples in columns —
   the opposite of the usual statistics convention (observations in rows).
   Every function in `R/genomic_analysis.R` expects this orientation.

## Pipeline

```r
expr_filt <- filter_low_expression(expr_matrix, mean_quantile = 0.10)
expr_norm <- normalize_expression(expr_filt)

pca <- run_pca_omics(expr_norm, sample_meta)   # sample_meta needs a `condition` column
pca$plot                                        # verify separation follows condition, not batch

res_de <- differential_expression(expr_norm, sample_meta$condition,
                                  fdr_threshold = 0.05, lfc_threshold = 1)
plot_volcano(res_de)
plot_heatmap_de(expr_norm, res_de, n_genes = 40)
```

### Filtering

`filter_low_expression()` drops features below a given quantile of mean
expression, plus any feature with zero variance. Removing uninformative
features before testing reduces the multiple-testing burden without
discarding real signal.

### Normalisation

`normalize_expression()` applies a defensive `log2(x + 1)` **only** if the
data still looks like it's on a raw count/intensity scale (max value > 100);
already-logged data is returned unchanged. This is a reasonable default for
already-continuous data (microarray, proteomics) but is **not** a substitute
for proper RNA-seq normalisation:

| Data type | Recommended approach |
|---|---|
| Raw RNA-seq counts | `edgeR::cpm(log = TRUE)` + TMM normalisation, or `DESeq2`'s VST/rlog |
| Microarray | Already log2; quantile normalisation across arrays |
| Proteomics | log2 + median normalisation |

### Differential expression

`differential_expression()` uses `limma::lmFit()` + `limma::eBayes()` when
the `limma` package (Bioconductor) is installed — the statistically
preferred approach for this kind of data. If it isn't installed, it falls
back to a per-gene Welch t-test with BH correction: this **does not borrow
information across genes**, so it is less powerful (in the bundled genomic
example, the limma-free fallback recovers roughly a quarter of the 100
true-positive genes injected into the simulation — install `limma` for
real work).

```r
install.packages("BiocManager")
BiocManager::install("limma")
```

### Significance thresholds

Defaults: FDR < 0.05 and |log2 fold-change| > 1 (i.e. at least a 2x change).
Adjust `fdr_threshold`/`lfc_threshold` to your field's convention.

### Beyond the volcano plot

A volcano plot (fold-change vs. significance) answers one question — *which
genes changed, and by how much* — and leaves two important ones
unanswered. Always look at these alongside it, not instead of it:

```r
plot_ma(res_de)                # fold-change vs. average expression
plot_pvalue_histogram(res_de)  # distribution of raw p-values
```

* **`plot_ma()`** — a volcano plot cannot reveal whether significant genes
  are concentrated among weakly-expressed features, exactly the regime
  where a small absolute change produces an inflated fold-change and where
  sequencing-depth/normalisation artefacts are most likely to show up.
* **`plot_pvalue_histogram()`** — a standard, under-used diagnostic of
  whether the statistical model itself is well-specified. Raw p-values
  should look near-uniform with a spike near 0 (the true positives); a
  spike near 1, or a uniform histogram with no spike near 0, is a warning
  sign about an unmodelled batch effect or a lack of real signal —
  independent of anything the volcano plot or MA-plot can tell you.

## Batch correction

Add the batch as a covariate in the design matrix passed to `limma::lmFit()`:

```r
design <- model.matrix(~ batch + condition, data = sample_meta)
```

`differential_expression()` currently only supports a simple `~ condition`
design — pass a custom design matrix directly to `limma::lmFit()` yourself
if you need batch correction (**not yet wrapped as a function parameter**).

## Going further (not implemented in this repository)

| Need | Tool |
|---|---|
| Raw RNA-seq counts | `DESeq2::DESeqDataSetFromMatrix()` / `edgeR::DGEList()` |
| Gene-set enrichment | `clusterProfiler::enrichGO()` / `gseKEGG()` |
| Methylation | `minfi`, `limma` on M-values |
| SNP / GWAS | `SNPassoc`, PLINK, correcting on PCA axes |
| Single-cell | `Seurat` |
| Publication-grade heatmaps | `ComplexHeatmap` (side annotations, clustering) |
