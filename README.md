# Group 16 北京二手房 EDA 复现包

本仓库对应最终报告 v11 的数据处理、描述性统计、区位与面积、距离、楼层与电梯、楼龄、地铁分析，以及连续单价的模型拟合比较。Stata 脚本按正文顺序存放，[证据索引](00_reproduction/evidence_index.csv)列出图表对应的脚本和结果文件。

## 克隆后运行

需要 Stata 16 或更新版本。进入克隆目录，执行：

```sh
./run.sh
```

仓库内的 Kaggle 数据足以直接运行地铁分析。结果写入 `output/03_relationships_and_patterns/07_subway/results/`，报告版矢量图写入 `output/figures/figure_09_subway.svg`。如果 Stata 未被自动找到，使用 `GROUP16_STATA=/path/to/stata-se ./run.sh`。可用 `./run.sh subway` 显式只跑地铁分析。

## 复现完整分析

取得同版本的[马克数据网工作簿](https://www.macrodatas.cn/article/1147468747)后，从仓库根目录运行：

```sh
python3 -m pip install -r requirements.txt
./run.sh full "/path/to/北京二手房成交数据_马克数据网(2010.1~2023.2).xlsx"
```

也可以将合法持有的同版工作簿单元格提取表放入 `local/inputs/mark_workbook_cells.csv.gz`。此时 `./run.sh` 自动运行完整流程。完整流程在 Stata 中筛选样本、重估2010年敏感性比较、重出最终12幅图，耗时取决于 Stata 版本和设备。表格及模型结果位于 `output/` 对应章节的 `results/`，报告版 SVG 位于 `output/figures/`。Python 用于读取大型 XLSX 和处理地理边界，可通过 `GROUP16_PYTHON` 指定环境。

地图使用[阿里云 DataV.GeoAtlas 北京区界](https://geo.datav.aliyun.com/areas_v3/bound/110000_full.json)。流程优先读取 `local/inputs/beijing_datav_110000_full.geojson` 中的归档区界，否则运行时请求官方地址。最终报告使用的工作簿和区界 SHA-256 见 [输入校验信息](data/input_sha256.txt)。

## 数据与归档图表

- [Kaggle 数据及许可](data/kaggle/README.md)包含 Ruiqurm（2018）第2版原始 CSV 的压缩副本和地铁估计结果。报告 Figure 9 的 PNG、SVG 及演示版位于 [figures/](figures/)。
- 本地完整包中的 `local/` 存放主样本的原始单元格归档、清洗数据、结果表、最终表1–4，以及12幅最终报告图和 PPT 版图。图号与 v11 一致。
- 马克数据网的[会员服务协议](https://www.macrodatas.cn/my/MarkVipAgreement.html)限制数据及衍生成果的再分发。GitHub 版本通过本地输入复现这部分分析。Git 忽略 `local/` 和运行产生的 `output/`。
