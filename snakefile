###############################################################
# Snakemake Workflow: SemiBin supervised binning + MetaWRAP
###############################################################

import os

###############################################################
# CONSTANT PATHS
###############################################################

# Clean base directory to remove invisible whitespace
BASE = "/project/bcampb7/camplab/nichole_jo_trial/Semibin_november_17"
BASE = BASE.strip().replace(" ", "").replace("\t", "")

ASSEMBLY = BASE + "/co_assembly/final.contigs.fa"
BOWTIE_INDEX_PREFIX = BASE + "/bowtie/index/contig_index"

FQ_DIR = BASE + "/fq_reads"
BAM_DIR = BASE + "/bowtie/bam_files_all"
BAM_LIST = BAM_DIR + "/bam_list.txt"

SEMIBIN_CONTIG_OUT = BASE + "/semibin_co_assembly_binning/contig_output"
SEMIBIN_TRAIN_OUT   = BASE + "/semibin_co_assembly_binning/train_output"
SEMIBIN_BINS_OUT    = BASE + "/semibin_co_assembly_binning/bins_new"
SEMIBIN_UNZIPPED_OUT = BASE + "/semibin_co_assembly_binning/bins/unzipped"

METAWRAP_REFINEMENT = BASE + "/metawrap/BIN_REFINEMENT"
DREP_OUT = BASE + "/drep"

THREADS = 32

print("DEBUG FQ_DIR:", FQ_DIR)

###############################################################
# SAMPLE DISCOVERY
###############################################################

SAMPLES = sorted([
    f.replace("_R1.fq", "")
    for f in os.listdir(FQ_DIR)
    if f.endswith("_R1.fq")
])

print("DETECTED SAMPLES:", SAMPLES)

###############################################################
# FINAL TARGET
###############################################################

rule all:
    input:
        DREP_OUT + "/drep_done.txt"


###############################################################
# 1. Bowtie2 Index
###############################################################

rule bowtie2_index:
    input:
        ASSEMBLY
    output:
        BOWTIE_INDEX_PREFIX + ".1.bt2l"
    params:
        prefix=BOWTIE_INDEX_PREFIX
    shell:
        """
        mkdir -p $(dirname {params.prefix})
        bowtie2-build {input} {params.prefix}
        """


###############################################################
# 2. Map reads → BAM
###############################################################

rule map_reads:
    input:
        idx = rules.bowtie2_index.output,
        r1 = FQ_DIR + "/{sample}_R1.fq",
        r2 = FQ_DIR + "/{sample}_R2.fq"
    output:
        bam = BAM_DIR + "/{sample}.sorted.bam"
    threads: 16
    shell:
        """
        mkdir -p {BAM_DIR}

        bowtie2 -x {BOWTIE_INDEX_PREFIX} \
            -1 {input.r1} \
            -2 {input.r2} \
            -p {threads} \
        | samtools view -bS - \
        | samtools sort -o {output.bam}

        samtools index {output.bam}
        """

###############################################################
# 3. Make bam_list.txt
###############################################################

rule make_bam_list:
    input:
        expand(BAM_DIR + "/{sample}.sorted.bam", sample=SAMPLES)
    output:
        BAM_LIST
    shell:
        """
        for f in {input}; do echo "$f"; done > {output}
        """

###############################################################
# 4. SemiBin2: generate_sequence_features_single
###############################################################

rule semibin_generate_features:
    input:
        assembly = ASSEMBLY,
        bam_list = BAM_LIST
    output:
        data = SEMIBIN_CONTIG_OUT + "/data.csv",
        data_split = SEMIBIN_CONTIG_OUT + "/data_split.csv"
    threads: 16
    shell:
        """
        mkdir -p {SEMIBIN_CONTIG_OUT}

        ~/.conda/envs/semibin_env/bin/SemiBin2 generate_sequence_features_single \
            -i {input.assembly} \
            -b $(cat {input.bam_list}) \
            -o {SEMIBIN_CONTIG_OUT}
        """


###############################################################
# 5. SemiBin2 train_self
###############################################################

rule semibin_train_self:
    input:
        SEMIBIN_CONTIG_OUT + "/data.csv",
        SEMIBIN_CONTIG_OUT + "/data_split.csv"
    output:
        SEMIBIN_TRAIN_OUT + "/model.pt"
    threads: 16
    shell:
        """
        mkdir -p {SEMIBIN_TRAIN_OUT}

        ~/.conda/envs/semibin_env/bin/SemiBin2 train_self \
            --data {input[0]} \
            --data-split {input[1]} \
            -o {SEMIBIN_TRAIN_OUT} \
            -p {threads}
        """


###############################################################
# 6. SemiBin2 supervised binning
###############################################################

rule semibin_bin:
    input:
        assembly = ASSEMBLY,
        data = SEMIBIN_CONTIG_OUT + "/data.csv",
        model = SEMIBIN_TRAIN_OUT + "/model.pt"
    output:
        directory(SEMIBIN_BINS_OUT)
    threads: 16
    shell:
        """
        mkdir -p {SEMIBIN_BINS_OUT}

        ~/.conda/envs/semibin_env/bin/SemiBin2 bin \
            -i {input.assembly} \
            -o {SEMIBIN_BINS_OUT} \
            --data {input.data} \
            --model {input.model} \
            -p {threads}
        """


###############################################################
# 7. Prepare SemiBin bins for MetaWRAP
###############################################################

rule prepare_semibin_bins_for_metawrap:
    input:
        SEMIBIN_BINS_OUT
    output:
        SEMIBIN_UNZIPPED_OUT + "/bins_ready.txt"
    shell:
        """
        mkdir -p {SEMIBIN_UNZIPPED_OUT}

        for z in {input}/*.zip; do unzip -o "$z" -d {SEMIBIN_UNZIPPED_OUT}; done

        for f in {SEMIBIN_UNZIPPED_OUT}/*.gz; do
            gunzip -c "$f" > "{SEMIBIN_UNZIPPED_OUT}/$(basename "$f" .gz)"
        done

        echo "ready" > {output}
        """


###############################################################
# 8. MetaWRAP refinement
###############################################################

rule metawrap_refinement:
    input:
        SEMIBIN_UNZIPPED_OUT + "/bins_ready.txt"
    output:
        METAWRAP_REFINEMENT + "/bin_refinement_done.txt"
    threads: 32
    shell:
        """
        mkdir -p {METAWRAP_REFINEMENT}

        /project/bcampb7/camplab/nichole_jo_trial/metawrap-env/bin/metawrap bin_refinement \
            -o {METAWRAP_REFINEMENT} \
            -t {threads} \
            -A {SEMIBIN_UNZIPPED_OUT} \
            -c 70 -x 5

        echo "done" > {output}
        """


###############################################################
# 9. dRep dereplication
###############################################################

rule drep_dereplicate:
    input:
        METAWRAP_REFINEMENT + "/bin_refinement_done.txt"
    output:
        DREP_OUT + "/drep_done.txt"
    threads: 16
    shell:
        """
        mkdir -p {DREP_OUT}

        ~/.conda/envs/drep/bin/dRep dereplicate {DREP_OUT} \
            -g {METAWRAP_REFINEMENT}/*.fa

        echo "done" > {output}
        """