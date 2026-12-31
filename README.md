# XiangQin replication package

*“Haste Makes Waste”: Exploring the Hidden Cost of XiangQin for Marital Mental Health*

This package contains the Stata code and results for all 11 tables and 8 figures in the paper, including the appendices.

You can browse the [results](results/) without running the code. The [table and figure index](#tables-and-figures) links each item to its code. For example, [Figure5.png](results/Figure5.png) is the image and [Figure5.csv](results/Figure5.csv) contains the values used to draw it.

## Quick start

1. Unzip the package and open Stata. We used Stata/MP 17.
2. Open [RUN_ALL.do](RUN_ALL.do) and check the two data paths at the top. See [Data and software](#data-and-software) for the required files and Stata packages.
3. Set Stata’s working directory to the folder containing `RUN_ALL.do` and run the following command.

```stata
do RUN_ALL.do
```

Some scripts use data prepared by earlier ones. Running [RUN_ALL.do](RUN_ALL.do) takes care of the order and tells you where to find the results when it finishes.

Rerunning the analysis replaces the files in `results/`. Figure 3 uses 1,000 random permutations without a fixed seed. If you want to keep the original draws, save a copy of [Figure3.csv](results/Figure3.csv) first.

## Directory structure

```text
XQ_replication/
├── README.md       This guide
├── RUN_ALL.do      Runs the full analysis
├── code/           Stata scripts for the sample, tables and figures
├── inputs/         Province-level rice cultivation data
├── results/        Tables (CSV), figures (PNG) and plotting data (CSV)
└── work/           Intermediate files created when you run the code
```

## Tables and figures

[00_sample.do](code/00_sample.do) prepares the main sample. Select a table or figure to view it, or open the file in the right column to see how we produced it.

| In the paper | Stata file |
| --- | --- |
| [Table 1](results/Table1.csv) | [01_descriptives.do](code/01_descriptives.do) |
| [Figure 1](results/Figure1.png) | [figure1.do](code/figure1.do) |
| [Table 2](results/Table2.csv) | [02_baseline.do](code/02_baseline.do) |
| [Table 3](results/Table3.csv), [Figure 2](results/Figure2.png) | [03_entry.do](code/03_entry.do) |
| [Table 4](results/Table4.csv) | [04_robustness.do](code/04_robustness.do) |
| [Figure 3](results/Figure3.png) | [figure3.do](code/figure3.do) |
| [Table 5](results/Table5.csv) | [05_mismatch.do](code/05_mismatch.do) |
| [Table 6](results/Table6.csv), [Table 7](results/Table7.csv) | [06_07_groups.do](code/06_07_groups.do) |
| [Table 8](results/Table8.csv), [Figure 4](results/Figure4.png), [Figure 5](results/Figure5.png), [Figure 6](results/Figure6.png) | [08_duration.do](code/08_duration.do) |
| [Table A1](results/TableA1.csv), [Table A2](results/TableA2.csv), [Figure A1](results/FigureA1.png), [Figure A2](results/FigureA2.png) | [03_entry.do](code/03_entry.do) |
| [Table C1](results/TableC1.csv) | [C1_cohabitation.do](code/C1_cohabitation.do) |

## Data and software

The package includes [rice.dta](inputs/rice.dta). The two sets of files below are required for a full run and must be supplied separately.

| Setting in `RUN_ALL.do` | Folder contents |
| --- | --- |
| `global data` | The two datasets we prepared from the China Family Panel Studies (CFPS), `all1208.dta` and `unobservable12_22.dta` |
| `global raw` | The CFPS individual and family roster files for 2012–2022 used for Table C1. See the [list of filenames](code/C1_cohabitation.do#L54-L65). |

For access to the original survey files, visit the [CFPS website](https://www.isss.pku.edu.cn/cfps/).

The analysis uses `ftools`, `reghdfe`, `ranktest`, `ivreg2`, `ivreghdfe`, `cem`, `psmatch2` (including `pstest`), `dpplot` and `outreg2`.
