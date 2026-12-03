# FAERS数据分析项目 - 最终结果报告

## 📊 项目概述

本研究分析了FAERS数据库中三种抗癫痫药物（Perampanel、Lacosamide、Brivaracetam）在儿童和青少年（4-17岁）中的全部不良信号。研究范围不再局限于攻击/自杀/抑郁事件，而是统计所有不良信号，并针对各药物 Top15 主要不良信号做年龄分层分析。

**数据范围**: 2012Q4 - 2026Q1
**分析日期**: 2026-09-02
**核心亮点**: 扩大筛选范围后，分析数据量由 200 例增至 1,316 例（约 6.6 倍），可支撑更稳健的不良信号分布与年龄分层分析。

---

## 📈 数据处理结果

### 1. 数据筛选流程（修改后：全部不良信号）

```
原始数据 → 目标药物筛选 → PS角色筛选 → 年龄筛选 → 最终数据
```

导入缓存数据 `faers_filtered_all.rds`：**Demo 42,375 行、Reac 152,927 行**。

| 药物 | 药物匹配 | PS角色 | 年龄4-17岁 | 最终报告数 |
|------|----------|--------|------------|------------|
| **Perampanel** | 6,725 | 2,442 | 352 | **352** |
| **Lacosamide** | 32,979 | 14,355 | 790 | **790** |
| **Brivaracetam** | 6,883 | 3,789 | 174 | **174** |
| **合计** | 46,587 | 20,586 | 1,316 | **1,316** |

### 2. 数据量对比（修改前 vs 修改后）

修改前 = 仅攻击/自杀/抑郁PT过滤；修改后 = 全部不良信号。

| 药物 | 修改前 | 修改后 | 增加 |
|------|--------|--------|------|
| **Perampanel** | 114 | 352 | +238 |
| **Lacosamide** | 56 | 790 | +734 |
| **Brivaracetam** | 30 | 174 | +144 |
| **合计** | 200 | 1,316 | **+1,116** |

---

## 📋 基线特征（Table 1）

| 特征 | Perampanel | Lacosamide | Brivaracetam |
|------|------------|------------|--------------|
| **报告数 (N)** | 352 | 790 | 174 |
| **年龄（均值±标准差）** | 12.4 ± 3.8 | 10.9 ± 4.2 | 12.0 ± 4.1 |
| **年龄中位数** | 13.0 | 11.0 | 13.0 |
| **年龄范围** | 4-17岁 | 4-17岁 | 4-17岁 |
| **学龄前 (4-5岁)** | 21 (6.0%) | 107 (13.5%) | 16 (9.2%) |
| **学龄期 (6-11岁)** | 97 (27.6%) | 314 (39.7%) | 53 (30.5%) |
| **青春期 (12-17岁)** | 234 (66.5%) | 369 (46.7%) | 105 (60.3%) |
| **严重结局** | 203 (57.7%) | 310 (39.2%) | 58 (33.3%) |

---

## 🔍 临床特征分析

### 1. 严重程度分布

| 药物 | 严重结局 | 死亡 | 危及生命 | 住院 | 残疾 | 需要干预 | 其他 |
|------|----------|------|----------|------|------|----------|------|
| Perampanel | 203 (57.7%) | 15 | 26 | 173 | 9 | - | 127 |
| Lacosamide | 310 (39.2%) | 38 | 20 | 270 | 8 | 2 | 430 |
| Brivaracetam | 58 (33.3%) | 8 | 3 | 44 | 4 | - | 108 |

### 2. 潜伏期分析（Time to Onset）

| 药物 | 中位潜伏期 | IQR | 范围 | 有效数据 |
|------|-----------|-----|------|----------|
| Perampanel | 3 月 | 1-7 月 | 0-114 月 | 273例 |
| Lacosamide | 6 月 | 2-18 月 | 0-120 月 | 436例 |
| Brivaracetam | 4 月 | 1-10.5 月 | 0-119 月 | 108例 |

### 3. 攻击/自杀/抑郁相关事件报告数（停药转归分析口径）

| 药物 | 攻击/自杀/抑郁相关事件 |
|------|----------------------|
| Perampanel | 96 份报告 |
| Lacosamide | 33 份报告 |
| Brivaracetam | 19 份报告 |

---

## 📊 亚组分析

### 1. 单药 vs 联合用药

| 药物 | 单药(n) | 联合(n) | 有不良事件报告比例 |
|------|---------|---------|-------------------|
| Perampanel | 352 | 0 | 100.0% |
| Lacosamide | 790 | 0 | 100.0% |
| Brivaracetam | 174 | 0 | 100.0% |

**注**: 全部报告均为单药治疗（联合用药 0），有任何不良事件报告的比例均为 100%。

### 2. 主要不良信号年龄分层（Top15 信号 × 年龄组，选关键信号示意）

| 药物 | 信号 | 学龄前(4-5岁) | 学龄期(6-11岁) | 青春期(12-17岁) |
|------|------|--------------|----------------|-----------------|
| **Perampanel** | Aggression | 0 | 14 | 52 |
| **Perampanel** | Suicidal ideation | 0 | 2 | 15 |
| **Brivaracetam** | Aggression | 0 | 6 | 8 |
| **Lacosamide** | Seizure | 24 | 75 | 89 |

完整 Top15 信号 × 3 年龄组分布见热图 **fig7_top15_age_heatmap.png**。

---

## 📉 主要不良信号（Top 15）

### Perampanel（N=352）

| # | PT | N | Pct |
|---|----|---|-----|
| 1 | Aggression | 66 | 18.8% |
| 2 | Somnolence | 33 | 9.4% |
| 3 | Seizure | 31 | 8.8% |
| 4 | Dizziness | 17 | 4.8% |
| 5 | Status epilepticus | 17 | 4.8% |
| 6 | Suicidal ideation | 17 | 4.8% |
| 7 | Agitation | 16 | 4.5% |
| 8 | Suicide attempt | 16 | 4.5% |
| 9 | Altered state of consciousness | 15 | 4.3% |
| 10 | Psychotic disorder | 14 | 4.0% |
| 11 | Epilepsy | 14 | 4.0% |
| 12 | Pneumonia | 14 | 4.0% |
| 13 | Intentional overdose | 12 | 3.4% |
| 14 | Irritability | 12 | 3.4% |
| 15 | Fall | 11 | 3.1% |

### Lacosamide（N=790）

| # | PT | N | Pct |
|---|----|---|-----|
| 1 | Off label use | 212 | 26.8% |
| 2 | Seizure | 188 | 23.8% |
| 3 | Drug ineffective | 74 | 9.4% |
| 4 | Epilepsy | 65 | 8.2% |
| 5 | Multiple-drug resistance | 44 | 5.6% |
| 6 | Somnolence | 38 | 4.8% |
| 7 | Status epilepticus | 33 | 4.2% |
| 8 | Generalised tonic-clonic seizure | 30 | 3.8% |
| 9 | No adverse event | 29 | 3.7% |
| 10 | Overdose | 26 | 3.3% |
| 11 | Vomiting | 26 | 3.3% |
| 12 | Dizziness | 25 | 3.2% |
| 13 | Petit mal epilepsy | 21 | 2.7% |
| 14 | Intentional product misuse | 21 | 2.7% |
| 15 | Convulsion | 18 | 2.3% |

### Brivaracetam（N=174）

| # | PT | N | Pct |
|---|----|---|-----|
| 1 | Seizure | 91 | 52.3% |
| 2 | Off label use | 50 | 28.7% |
| 3 | Drug ineffective | 20 | 11.5% |
| 4 | Intentional product misuse | 15 | 8.6% |
| 5 | Aggression | 14 | 8.0% |
| 6 | Somnolence | 12 | 6.9% |
| 7 | Fatigue | 12 | 6.9% |
| 8 | Epilepsy | 11 | 6.3% |
| 9 | Insomnia | 11 | 6.3% |
| 10 | Weight increased | 10 | 5.7% |
| 11 | Product use issue | 10 | 5.7% |
| 12 | Nausea | 8 | 4.6% |
| 13 | Therapy interrupted | 8 | 4.6% |
| 14 | Status epilepticus | 7 | 4.0% |
| 15 | Generalised tonic-clonic seizure | 7 | 4.0% |

---

## 🎯 主要发现

1. **数据量显著提升**：筛选范围由仅攻击/自杀/抑郁PT扩展至全部不良信号后，分析数据量由 200 例增至 1,316 例（约 6.6 倍），其中 Lacosamide 增幅最大（56 → 790，+734 例）。

2. **Perampanel 主要不良信号为 Aggression（18.8%，66例）**，且高度集中于青春期人群（52/66，占 78.8%）；Suicidal ideation、Suicide attempt、Agitation 等行为精神类信号也位列 Top8，提示其精神行为不良反应风险突出。

3. **Lacosamide 主要不良信号为 Off label use（26.8%）和 Seizure（23.8%）**，其次为 Drug ineffective（9.4%），提示超说明书用药与疗效不足/发作控制问题值得关注；行为精神类信号未进入 Top5。

4. **Brivaracetam 主要不良信号为 Seizure（52.3%）**，多数信号与癫痫发作及用药相关问题相关；Aggression 位列第5（8.0%），主要出现在学龄期及青春期。

5. **严重结局比例 Perampanel 最高（57.7%）**，Lacosamide（39.2%）与 Brivaracetam（33.3%）相近，住院为最主要严重结局类型。

---

## 📁 输出文件

### 数据文件
- `data/interim/faers_filtered_all.rds` - 筛选后的全量数据（Demo 42,375 行 / Reac 152,927 行）【新增】
- `data/processed/faers_perampanel_filtered_all.rds` - Perampanel 全不良信号子数据集【新增】
- `data/processed/faers_lacosamide_filtered_all.rds` - Lacosamide 全不良信号子数据集【新增】
- `data/processed/faers_brivaracetam_filtered_all.rds` - Brivaracetam 全不良信号子数据集【新增】
- `data/processed/baseline_results.rds` - 基线特征统计
- `data/processed/clinical_results.rds` - 临床特征分析
- `data/processed/signal_results.rds` - 信号检测结果（Top15）
- `data/processed/subgroup_results.rds` - 亚组分析结果（年龄分层）

### 图表文件
- `data/processed/figures/fig1_report_counts.png` - 各药物报告数（保留）
- `data/processed/figures/fig2_age_distribution.png` - 年龄分布（保留）
- `data/processed/figures/fig3_age_groups.png` - 年龄分层报告数（保留）
- `data/processed/figures/fig4_monotherapy.png` - 单药vs联合用药（保留）
- `data/processed/figures/fig5_severity.png` - 严重结局比例（保留）
- `data/processed/figures/fig6_top15_signals.png` - 各药物 Top15 主要不良信号【新增】
- `data/processed/figures/fig7_top15_age_heatmap.png` - 主要不良信号×年龄组热图【新增】
- `data/processed/figures/fig8_volume_comparison.png` - 修改前后数据量对比【新增】

---

## ⚠️ 研究局限性

1. **自发报告偏倚**: FAERS数据库存在报告偏倚，不能计算真实发生率
2. **信息不完整**: 部分报告缺乏详细的临床信息（如潜伏期数据）
3. **缺乏对照组**: 无法进行完整的ROR/PRR计算
4. **适应症混杂**: 未完全控制适应症等混杂因素

---

## 📝 结论

本研究基于FAERS数据，将筛选范围扩展至全部不良信号后（报告数由 200 例增至 1,316 例，约 6.6 倍），对三种抗癫痫药物在儿童青少年（4-17岁）中的不良信号分布及年龄分层特征进行了更全面的分析。

结果显示：**Perampanel** 的主要不良信号为 Aggression（18.8%），且集中于青春期人群，严重结局比例（57.7%）在三种药物中最高，提示青少年精神行为不良反应风险尤为突出；**Lacosamide** 以 Off label use（26.8%）和 Seizure（23.8%）为主，超说明书用药及疗效不足问题值得关注；**Brivaracetam** 以 Seizure（52.3%）居首，总体安全性特征较好。全部纳入报告均为单药治疗，潜伏期中位数 3-6 个月。

临床医生在为儿童青少年患者选择抗癫痫药物时，应结合年龄分层，重点关注 Perampanel 在青春期人群中的攻击行为等精神行为不良反应，同时加强对抗癫痫药物超说明书用药的监测与规范管理。
