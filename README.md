# E.-coli-Variant-Calling-Pipeline
A complete variant calling pipeline built from scratch: raw Illumina paired-end reads
to annotated, biologically interpreted variants, run entirely in Google Colab.

Overview

Input: Public Illumina paired-end resequencing data (SRA accession SRR2584863),
E. coli strain B, REL606 lineage.

Pipeline: Quality control → alignment (BWA-MEM) → variant calling (bcftools) →
quality filtering → functional annotation (SnpEff).

Output: 30 high-confidence, annotated variants, including 3 high-impact
frameshift mutations.

Pipeline steps
Environment setup (conda + bioconda tools)
Download sequencing reads (SRA Toolkit)
Download reference genome (NCBI)
Quality control (FastQC)
Alignment (BWA-MEM)
Sort/index alignment (samtools)
Variant calling (bcftools mpileup + call)
Quality filtering (bcftools filter)
Functional annotation (SnpEff)


Full commands: see run_pipeline.sh.

Two real debugging stories

1. Reference genome strain mismatch. Initially aligned against the standard
E. coli K-12 MG1655 reference, which produced 34,397 candidate variants —
suspiciously high for a resequencing experiment. It turned out this dataset comes
from E. coli strain B (REL606 lineage), a genuinely different lab strain from K-12.
Re-aligning against the correct REL606 reference dropped the variant count to 30 —
numbers consistent with real biological/sequencing signal rather than strain
divergence. Lesson: always confirm the reference genome matches the actual sample
strain, not just the species.

2. Chromosome naming mismatch in annotation. After variant calling, SnpEff
returned ERROR_CHROMOSOME_NOT_FOUND for every single variant. The VCF used the
NCBI accession (NC_012967.1) as the chromosome name, while SnpEff's REL606
database internally calls it just Chromosome. Renaming the VCF's chromosome
field to match resolved it immediately. Lesson: contig/chromosome naming
conventions often differ between reference files and annotation databases —
always sanity-check this rather than assuming a clean handoff.

Results


93.9% of reads mapped successfully; 90.0% properly paired
30 high-confidence variants after quality filtering (QUAL ≥ 20, DP ≥ 10)
3 HIGH-impact frameshift variants (ybaL, yieO, ytfN)
1 disruptive in-frame insertion in a repetitive region
Missense variants in several genes recurrently mutated in E. coli long-term
evolution studies, including pykF, malT, glpR, and iclR


How to run

Designed to run entirely in Google Colab — no local bioinformatics setup required.
Open a notebook, prefix each line of run_pipeline.sh with !, and run cell by
cell. Runs equally well in a local terminal with conda installed.

Notes

Raw FASTQ files and the full BAM are not included in this repo due to size —
they're reproducible from the SRA accession (SRR2584863) via the pipeline script.
