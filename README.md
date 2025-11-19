# SemiBin2 Soil MAG Workflow

This repository contains a **Snakemake-based workflow** for recovering high-quality
metagenome-assembled genomes (MAGs) from **highly complex soil metagenomes** using
machine-learning–guided binning with **SemiBin2**.

The workflow integrates:

- Co-assembly (from MEGAHIT output)
- Bowtie2 mapping for coverage profiles
- SemiBin2 feature generation, training, and binning
- MetaWRAP bin refinement
- dRep dereplication
- Reproducible and automated execution through Snakemake

---

## 🚀 Overview

Soil metagenomes are extremely diverse and fragmented. Classical binners like
CONCOCT and MaxBin2 often fail with these large assemblies.

SemiBin2 uses **deep learning** to improve MAG recovery by learning contig
embeddings from sequence composition + multi-sample coverage profiles.

This Snakemake workflow fully automates the entire pipeline, from mapping to
final dereplicated MAGs.

---

## 📁 Repository Structure

semibin2-soil-mag-workflow/
│
├── Snakefile # Main Snakemake workflow
├── dag_hi_res.png # DAG: visual overview of pipeline
├── run_snakemake.sh # Example script for running workflow on HPC
└── README.md # Documentation


---

## 🔧 Installation & Environment Setup

You can install Snakemake and dependencies using **conda**.

### 1️⃣ Create Snakemake environment

```bash
conda create -n snakemake_env -c conda-forge -c bioconda snakemake
conda activate snakemake_env
```

2️⃣ Install Graphviz (required for DAG generation)
via pip

pip install graphviz

⚙️ Running the Workflow

1. Test Snakefile correctness (dry run)
Before running anything heavy, always do:
snakemake -n

This checks:

-Rule syntax
-Path correctness
-Missing input/output
-DAG structure

##No jobs are executed.

▶️ 2. Run the full workflow

On a desktop or workstation:

snakemake -j 32

On HPC (use/modify provided wrapper script):

bash run_snakemake.sh

📊 Generating a DAG Image

To visualize the full workflow:

1. Make sure you are inside the repo folder, then:

snakemake --dag | dot -Tpng -Gdpi=200 > dag_hi_res.png

##This produces a high-resolution DAG showing all workflow steps and dependencies.

You may need to install graphviz:
conda install -c conda-forge graphviz

📦 Output Summary

After running the full workflow, you will obtain:
📁 SemiBin2 bins (before refinement)
📁 Refined MAGs (MetaWRAP)
📁 Dereplicated MAG set (dRep)



These MAGs are ready for:_Any Downstream ecology/biology analyses

📚 References & Tools
🔹 SemiBin2
https://github.com/BigDataBiology/SemiBin

🔹 Bowtie2
http://bowtie-bio.sourceforge.net/bowtie2/manual.shtml

🔹 MetaWRAP:Bin refinement
https://github.com/bxlab/metaWRAP

🔹 dRep:Dereplication of genomes
https://github.com/MrOlm/drep

🔹 Snakemake:Workflow automation
https://snakemake.readthedocs.io/


🔹 Graphviz: DAG rendering
https://graphviz.org/

✨ Citation / Usage
If you use want to cite my blog:
Daily Bioinformatics from Jojy’s Desk:Machine-learning MAG binning with SemiBin2 and Snakemake (soil metagenomes)
https://jojyjohn28.github.io/blog/

🤝 Contact
If you run this workflow on your own soil or environmental metagenomes and want help or modifications, feel free to reach out or open an issue.
Happy binning! 🧬🔬
