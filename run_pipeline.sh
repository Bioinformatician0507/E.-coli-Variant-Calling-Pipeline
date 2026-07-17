#!/bin/bash
# E. coli Variant Calling Pipeline
# Raw Illumina paired-end reads -> aligned, filtered, annotated variants
#
# Designed to run in Google Colab (prefix each line with ! in a notebook cell),
# or directly in a bash shell/terminal with conda installed.

set -e  # stop on first error

# -----------------------------------------------------------------------
# 1. Environment setup (one-time per session)
# -----------------------------------------------------------------------
# Install Miniconda if not already present, then accept Anaconda's channel ToS
# (required as of 2026 before installing from the default channels).
conda tos accept --override-channels --channel https://repo.anaconda.com/pkgs/main
conda tos accept --override-channels --channel https://repo.anaconda.com/pkgs/r

conda install -y -c bioconda -c conda-forge bwa samtools bcftools sra-tools fastqc snpeff

# -----------------------------------------------------------------------
# 2. Get sequencing reads
# -----------------------------------------------------------------------
# SRR2584863: Illumina paired-end E. coli B (REL606 lineage) resequencing data
prefetch SRR2584863
fasterq-dump SRR2584863 --split-files

# -----------------------------------------------------------------------
# 3. Get the correct reference genome
# -----------------------------------------------------------------------
# IMPORTANT: this dataset is E. coli strain B (REL606), NOT K-12 MG1655.
# Aligning against the wrong strain inflates variant calls with strain
# divergence rather than real biological/sequencing differences
# (we saw 34,397 "variants" against K-12 drop to 30 against the correct REL606 reference).
wget -O reference_REL606.fasta.gz \
  "https://ftp.ncbi.nlm.nih.gov/genomes/all/GCF/000/017/985/GCF_000017985.1_ASM1798v1/GCF_000017985.1_ASM1798v1_genomic.fna.gz"
gunzip reference_REL606.fasta.gz

# -----------------------------------------------------------------------
# 4. Quality check raw reads
# -----------------------------------------------------------------------
fastqc SRR2584863_1.fastq SRR2584863_2.fastq

# -----------------------------------------------------------------------
# 5. Align reads to reference
# -----------------------------------------------------------------------
bwa index reference_REL606.fasta
bwa mem reference_REL606.fasta SRR2584863_1.fastq SRR2584863_2.fastq > aligned2.sam

# -----------------------------------------------------------------------
# 6. Convert, sort, index alignment
# -----------------------------------------------------------------------
samtools view -bS aligned2.sam > aligned2.bam
samtools sort aligned2.bam -o sorted2.bam
samtools index sorted2.bam
samtools flagstat sorted2.bam   # sanity check: expect ~93.9% mapped, ~90% properly paired

# -----------------------------------------------------------------------
# 7. Call variants
# -----------------------------------------------------------------------
# NOTE: --ploidy 1 is essential here. E. coli is haploid; without this flag
# bcftools defaults to a diploid model, which is biologically wrong for bacteria.
bcftools mpileup -f reference_REL606.fasta sorted2.bam | \
  bcftools call -mv --ploidy 1 -Ob -o variants2.bcf
bcftools view variants2.bcf > variants2.vcf

# -----------------------------------------------------------------------
# 8. Filter for quality
# -----------------------------------------------------------------------
bcftools filter -e 'QUAL<20 || DP<10' variants2.vcf > filtered_variants2.vcf

# -----------------------------------------------------------------------
# 9. Annotate variants
# -----------------------------------------------------------------------
# NOTE: the VCF's chromosome name (NC_012967.1, from the NCBI reference FASTA)
# does not match SnpEff's internal REL606 database name ("Chromosome").
# Rename before annotating, or every variant fails with ERROR_CHROMOSOME_NOT_FOUND.
snpEff download -v Escherichia_coli_b_str_rel606
sed 's/NC_012967.1/Chromosome/g' filtered_variants2.vcf > filtered_variants2_renamed.vcf
snpEff ann -v Escherichia_coli_b_str_rel606 filtered_variants2_renamed.vcf > annotated_variants2.vcf

# -----------------------------------------------------------------------
# Done. Key result files:
#   sorted2.bam / .bai          - aligned reads
#   annotated_variants2.vcf     - final annotated variant calls
#   snpEff_summary.html         - SnpEff annotation summary report
# -----------------------------------------------------------------------
