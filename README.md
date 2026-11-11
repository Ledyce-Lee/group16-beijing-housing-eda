# Group 16 北京二手房 EDA 复现包

本仓库对应最终报告 v11，包含马克数据网原始工作簿、Kaggle 补充数据、北京行政区界、Stata 代码、统计结果及最终图表。[证据索引](00_reproduction/evidence_index.csv)列出图表对应的脚本和结果文件。

## 克隆后运行

需要 Stata 16 或更新版本，以及 Python 3.10 或更新版本。进入克隆目录，执行：

```sh
python3 -m pip install -r requirements.txt
./run.sh
```

默认使用仓库内的数据运行完整流程，包括重新估计2010年敏感性比较。流程会在临时目录合并工作簿分卷，核对原文件 SHA-256，再提取单元格供 Stata 使用。结果写入 `output/` 各章节的 `results/` 目录，12幅报告版 SVG 写入 `output/figures/`，运行日志位于 `output/logs/`。

用 `./run.sh subway` 可以单独运行地铁分析。如需指定 Stata 或 Python，可使用 `GROUP16_STATA=/path/to/stata-se` 和 `GROUP16_PYTHON=/path/to/python3`。也可用 `./run.sh full /path/to/workbook.xlsx` 指定工作簿，或传入已归档的单元格 CSV 压缩包。

## 原始数据

- [马克数据网北京二手房成交数据（2010年1月—2023年2月）](https://www.macrodatas.cn/article/1147468747)原始 XLSX 超过 GitHub 单文件大小限制，按字节分成四卷保存。可运行 `python3 00_reproduction/restore_workbook.py output/mark.xlsx` 单独还原工作簿，先用 `mkdir -p output` 建立输出目录。
- [Kaggle 数据及许可](data/kaggle/README.md)包含 Ruiqurm（2018）第2版原始 CSV 的压缩副本。
- [阿里云 DataV.GeoAtlas 北京区界](https://geo.datav.aliyun.com/areas_v3/bound/110000_full.json)使用本次分析归档的 [GeoJSON](data/boundaries/beijing_datav_110000_full.geojson)。
- 输入来源与 SHA-256 见 [校验记录](data/input_sha256.txt)。

## 最终图表

- [报告版图](figures/)提供12幅 PNG 和 SVG，[PPT 版](figures/ppt/)提供相同图号的大字版。
- [表1–4](tables/)保存 v11 正文中的结果表，[统计结果](results/)按分析章节存放用于作图和解释的 CSV。
