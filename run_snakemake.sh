#!/bin/bash
#SBATCH --job-name=semibin_supervised
#SBATCH --cpus-per-task=32
#SBATCH --mem=750G
#SBATCH --time=3-00:00:00
#SBATCH --output=semibin_%j.out
#SBATCH --error=semibin_%j.err
#SBATCH --mail-type=BEGIN,END,FAIL,INVALID_DEPEND,REQUEUE,STAGE_OUT

# Load HPC mapping and workflow modules
module load bowtie2/2.5.4
module load samtools/1.21

# No need for ANY conda activate here
source ~/.bashrc
conda activate snakemake_env

cd /project/bcampb7/camplab/nichole_jo_trial/Semibin_november_17

snakemake --cores 32 --rerun-incomplete --keep-going