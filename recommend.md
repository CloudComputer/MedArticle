# 三种第三代抗癫痫药物 FAERS 全量数据分析与论文选题方向推荐

> **数据范围**：2004Q1 – 2026Q2（71 个有数据季度，2008Q4 起出现记录）
> **存储口径**：全年龄 · 全不良反应 · PS+SS 角色（首要 + 次要怀疑）· 按 CASEID 去重（保留最新版本）
> **药物**：Perampanel（仑帕奈，AMPA 受体拮抗剂，2012 获批）· Lacosamide（拉考沙胺，钠通道慢失活增强剂，2008 获批）· Brivaracetam（布立西坦，SV2A 配体，2016 获批）
> **生成日期**：2026-09-02

---

## 一、数据概况与重跑对比

本次全量重跑相较旧版（`FINAL_RESULTS.md`，仅 2012Q4–2026Q1、4–17 岁、仅 PS 角色）实现了**「全季度 × 全年龄 × 全不良反应 × PS+SS」**的彻底扩展。

| 项目 | 旧版 | 新版（本次） |
|---|---|---|
| 时间范围 | 2012Q4 – 2026Q1（46 季度） | 2004Q1 – 2026Q2（71 数据季度，2008Q4 起有记录） |
| 年龄范围 | 仅 4–17 岁 | 全年龄（0 岁起） |
| 药物角色 | 仅 PS（首要怀疑） | PS + SS（首要 + 次要怀疑） |
| 不良反应 | 存储层未过滤 PT | 存储层未过滤 PT（下游按需过滤） |
| 去重 | 无明确去重 | 按 CASEID 去重，保留最新版本 |

| 药物 | 旧版报告数 | 新版报告数 | 增幅 |
|---|---:|---:|---:|
| Perampanel | 352 | **4,793** | +4,441 |
| Lacosamide | 790 | **25,666** | +24,876 |
| Brivaracetam | 174 | **6,949** | +6,775 |
| **合计** | **1,316** | **37,408** | **+36,092（约 28.4 倍）** |

- 报告量占主导：Lacosamide 占 68.6%（获批最早、市场渗透最深），Brivaracetam 获批最晚（2016）但报告量增速快。
- 主要报告国家均以美国为主（Perampanel：US 1,187 / JP 793；Lacosamide：US 10,906 / DE 1,959 / JP 1,713；Brivaracetam：US 3,196 / DE 650 / CO 410 / GB 374）。

---

## 二、基线特征（Table 1）

| 特征 | Perampanel | Lacosamide | Brivaracetam |
|---|---:|---:|---:|
| 报告数 (N) | 4,793 | 25,666 | 6,949 |
| 男性，n (%) | 1,920 (40.1%) | 9,598 (37.4%) | 2,498 (35.9%) |
| 女性，n | 2,288 | 11,987 | 2,951 |
| 年龄均值 ± SD（岁） | 34.2 ± 22.6 | 43.6 ± 24.1 | 41.2 ± 21.2 |
| 年龄中位数（岁） | 31 | 43 | 39 |
| 严重结局，n (%) | 2,292 (47.8%) | 10,556 (41.1%) | 2,112 (30.4%) |

**要点**：
- **Perampanel 人群最年轻**（中位 31 岁）、**严重结局比例最高**（47.8%）；
- **Lacosamide 人群最年长**（中位 43 岁、老年层 3,674 例为三者最多），与其跌倒、眩晕、心脏传导风险高度相关；
- **Brivaracetam 严重结局比例最低**（30.4%），表面耐受性更好，但需警惕渠道偏倚与获批时间较晚的混杂（详见选题方向 rank 12）。

---

## 三、年龄分布（全年龄 8 层）

| 年龄分层 | Perampanel | Lacosamide | Brivaracetam |
|---|---:|---:|---:|
| 婴儿 (<1 岁) | 83 | 332 | 36 |
| 幼儿 (1–3 岁) | 95 | 347 | 41 |
| 学龄前 (4–5 岁) | 53 | 193 | 50 |
| 学龄期 (6–11 岁) | 248 | 794 | 135 |
| 青春期 (12–17 岁) | 384 | 846 | 201 |
| 成人 (18–44 岁) | 1,514 | 5,656 | 1,792 |
| 中年 (45–64 岁) | 657 | 3,980 | 892 |
| 老年 (65 岁及以上) | 348 | 3,674 | 664 |

- **儿科（<18 岁）合计**：Perampanel 863（占 18.0%）、Lacosamide 2,512（9.8%）、Brivaracetam 463（6.7%）。
- 三种药物均以**成人为主**，但 Perampanel 儿科占比最高（18.0%），且其青春期层（384）明显多于学龄前（53），提示**青春期精神行为信号值得重点关注**。
- Lacosamide 老年层（3,674）占其自身 14.3%，是三者中老年负担最重的药物。

---

## 四、主要不良反应（Top10，按唯一 PRIMARYID 计数）

### Perampanel（N=4,793）

| # | PT | N | % |
|---|---|---:|---:|
| 1 | Drug ineffective | 741 | 15.5% |
| 2 | Seizure | 513 | 10.7% |
| 3 | **Aggression** | 428 | 8.9% |
| 4 | Off label use | 417 | 8.7% |
| 5 | Somnolence | 296 | 6.2% |
| 6 | Multiple-drug resistance | 276 | 5.8% |
| 7 | Dizziness | 264 | 5.5% |
| 8 | Status epilepticus | 239 | 5.0% |
| 9 | **Suicide attempt** | 198 | 4.1% |
| 10 | **Irritability** | 197 | 4.1% |

### Lacosamide（N=25,666）

| # | PT | N | % |
|---|---|---:|---:|
| 1 | Seizure | 4,874 | 19.0% |
| 2 | Drug ineffective | 3,244 | 12.6% |
| 3 | Off label use | 2,999 | 11.7% |
| 4 | Overdose | 1,117 | 4.4% |
| 5 | Dizziness | 1,076 | 4.2% |
| 6 | Epilepsy | 1,012 | 3.9% |
| 7 | Generalised tonic-clonic seizure | 998 | 3.9% |
| 8 | Status epilepticus | 984 | 3.8% |
| 9 | Somnolence | 876 | 3.4% |
| 10 | Fall | 852 | 3.3% |

### Brivaracetam（N=6,949）

| # | PT | N | % |
|---|---|---:|---:|
| 1 | Seizure | 2,756 | 39.7% |
| 2 | Off label use | 931 | 13.4% |
| 3 | Drug ineffective | 816 | 11.7% |
| 4 | Therapy interrupted | 500 | 7.2% |
| 5 | Overdose | 448 | 6.4% |
| 6 | Fatigue | 436 | 6.3% |
| 7 | Product availability issue | 383 | 5.5% |
| 8 | Somnolence | 371 | 5.3% |
| 9 | Dizziness | 355 | 5.1% |
| 10 | Generalised tonic-clonic seizure | 285 | 4.1% |

---

## 五、临床特征

### 1. 严重程度分布（OUTC_COD 出现次数）

| 结局 | Perampanel | Lacosamide | Brivaracetam |
|---|---:|---:|---:|
| 其他严重 (OT) | 2,389 | 15,037 | 4,802 |
| 住院 (HO) | 1,936 | 8,344 | 1,778 |
| 危及生命 (LT) | 348 | 1,386 | 176 |
| 死亡 (DE) | 259 | 2,282 | 337 |
| 残疾 (DS) | 101 | 407 | 67 |
| 先天性异常 (CA) | 47 | 527 | 55 |
| 需要干预 (RI) | 6 | 30 | 5 |

> 注：OUTC_COD 为「一报告多码」，故各码合计 > 严重报告数；死亡事件绝对值 Lacosamide 最高（2,282）。

### 2. 潜伏期（Time to Onset，月）

| 药物 | 中位潜伏期 | IQR | 范围 | 有效数据 |
|---|---|---|---:|---:|
| Perampanel | 4 | 1–11 | 0–117 | 2,133 |
| Lacosamide | 6 | 2–16 | 0–120 | 9,403 |
| Brivaracetam | 4 | 1–13 | 0–120 | 2,784 |

### 3. 单药 vs 联合用药

| 药物 | 单药 (n) | 联合 (n) |
|---|---:|---:|
| Perampanel | 2,085 | 2,708 |
| Lacosamide | 13,462 | 12,204 |
| Brivaracetam | 4,271 | 2,678 |

---

## 六、关键可挖掘信号（观察）

1. **Perampanel 精神行为学信号突出且集中**：Aggression（428）、Irritability（197）、Suicide attempt（198）、Suicidal ideation（189）同时进入 Top15，且伴随最高严重结局率（47.8%）与最年轻人群（中位 31 岁）。这与 AMPA 受体拮抗机制及 FDA 黑框警告（严重精神行为反应）高度吻合，是**最扎实、机制最清晰的旗舰方向**。

2. **Lacosamide 跌倒/眩晕/过量三信号并存 + 老年负担最重**：Dizziness（1,076）、Fall（852）、Overdose（1,117）并列突出，老年层 3,674 例为三者之最，提示钠通道慢失活相关的 CNS/平衡/传导风险在老年人中被放大。

3. **Brivaracetam 出现大量「非药理事件」**：Product availability issue（383）、Therapy interrupted（500）、Product use issue（278）提示其安全谱混杂了供应/可及性因素；其最低严重结局率（30.4%）究竟是真实耐受优势还是渠道偏倚，需**证伪检验**。

4. **疾病相关背景噪声高**：三种药物 Top 均以 Seizure / Drug ineffective / Off label use 为主，需通过不相称性分析（以全库或 ASM 亚库为背景）剥离适应症相关背景，才能识别真实安全信号。

5. **数据质量需处理**：约 39% 报告缺失年龄；存在极少数录入错误（`AGE=-1` 且 `AGE_COD=YR` 2 例、`AGE=50` 且 `AGE_COD=DEC` → 500 岁 1 例）。已在 `00_config.R` 增加 `clamp_implausible_age()`（0–120 岁界）并接入 01/02，**但尚未重跑**（按指示暂不处理数据）。

---

## 七、论文选题方向推荐（12 个，按优先级排序）

> 由 6 个学术视角（精神行为学、方法学、儿科、比较药理警戒、器官系统、真实世界流行病学）并行产出的 24 个原始选题，经去重合并为 12 个互不重复方向，按「研究价值 × 新颖性 × 数据可支撑度 × 可行性」排序。
> 绝大多数方向可直接用现有 FAERS 数据开展；标注 ⚠️ 者需补充外部数据。

### 🥇 第一优先（旗舰方向）

**Rank 1 · 精神行为学安全信号的机制-年龄-校正三维头对头比较**（主题：精神行为学安全性，可行性 high）
- **研究问题**：控制年龄、性别、适应症与报告背景后，Perampanel 的攻击/易激惹/精神病/自杀信号是否显著高于 Lacosamide 与 Brivaracetam？超额风险是 AMPA 拮抗的机制特异效应，还是癫痫共病与超说明书使用的混杂？是否随年龄分层变化？
- **方法**：以已配置 `PT_AGGRESSION`(19 项) + `PT_SUICIDALITY`(11 项) 构建复合结局；ROR / PRR / EBGM / IC 一致性验证；以 `PT_EPILEPSY`(23 项) 作负对照；logistic 校正年龄、性别、报告年份、报告者类型、单药/联合、严重程度（aROR）；年龄 8 层分层 ROR + 药物×年龄交互（CMH/logistic）；FDR 校正；敏感性分析（剔除癫痫指征、仅 PS、黑框警告前后时序对比）。
- **价值**：首次对三种独立机制 ASM 做精神行为学信号的机制-年龄-校正三维比较，直接检验 AMPA 拮抗精神毒性假说。
- **期刊**：Drug Safety / CNS Drugs / Epilepsia / Pharmacoepidemiology and Drug Safety。

**Rank 2 · 自杀相关事件「信号→因果」三维强化评估**（主题：自杀风险与因果评估，可行性 high）
- **研究问题**：三药自杀相关事件的信号强度、中位潜伏期与去激发/再激发阳性率是否存在差异？能否区分药物相关性自杀风险与癫痫-抑郁共病基线风险？儿童青少年亚组是否强化？
- **方法**：ROR/EBGM 信号 + Weibull 形状参数（早发型 vs 随机型）+ dechallenge/rechallenge 阳性率三角交叉；构建 WHO-UMC 类因果评分；logistic 校正；剔除合用抗抑郁/抗精神病药者与癫痫指征报告的敏感性分析。
- **价值**：将 Perampanel 突出的 Suicide attempt(198) 从单纯统计信号升级为「信号+时序+因果」三维证据，回应 FDA 类黑框警告关切。
- **期刊**：CNS Drugs / Epilepsy & Behavior / Journal of Affective Disorders / Drug Safety。

**Rank 3 · 信号挖掘方法学基准测试与类效应分解**（主题：方法学，可行性 high，⚠️ 需全库背景与对照 ASM）
- **研究问题**：频数法 vs 贝叶斯法、三种参考集（全库/ASM 亚库/三药内部）、多重校正与多组阈值组合如何改变信号排序与稳定性？能否用分层贝叶斯收缩把 PT 级信号分解为「机制类效应 + 药物特异效应」？
- **方法**：R 实现 ROR/PRR/EBGM/IC；以已知精神行为信号为金标准计算各组合检出率/假阴性率；UpSet/Cohen's κ/秩相关度量一致性；两级层次贝叶斯（brms/Stan）+ Norén Ω 度量药×PT 交互。
- **价值**：定量刻画掩蔽效应与参考集依赖，产出可推广到任意药物类别的开源方法论与全 PT 安全性图谱。
- **期刊**：Drug Safety / Pharmaceutical Statistics / Statistics in Medicine。

### 🥈 第二优先（器官系统与人群亚组）

**Rank 4 · 老年跌倒-骨折-平衡障碍风险（眩晕为中介、年龄×药物交互）**（主题：老年跌倒/骨折，可行性 high）
- 构建跌倒-损伤链复合 PT 集（Fall/Fracture/Head injury/Balance/Gait），≥65 vs <65 分层 ROR + 药物×年龄交互；以 Dizziness/Vertigo/Ataxia 为中介做共现分析。**价值**：填补非酶诱导新型 ASM 老年跌倒证据空白。期刊：Drugs & Aging / Seizure / PDS。

**Rank 5 · 心脏传导与心律失常信号比较（PR 延长/AVB 的老年放大效应）**（主题：心脏传导安全，可行性 high）
- SMQ Cardiac arrhythmias + 自定义 PT 集（AVB 各度、PR interval、Bradycardia、AF、Syncope、TdP）；ROR/PRR/EBGM；年龄分层 + CMH 调整 OR；TTO Weibull 区分早期 vs 累积风险。**价值**：首次三药头对头量化拉考沙胺已知 PR 延长信号与其余两药残余风险。期刊：BJCP / CPT / PDS。

**Rank 6 · 儿童青少年发育阶段精神行为学安全谱**（主题：儿科精神行为安全，可行性 medium）
- <18 岁按发育阶段分层，Perampanel（AMPA 拮抗）vs SV2A 相关机制的年龄依赖攻击/易激惹/自杀信号；GAM 估计风险随年龄平滑趋势；<6 岁合并为幼儿组。**价值**：识别发育高危窗口，为儿科超说明书用药提供机制导向证据。期刊：Pediatric Drugs / Epilepsia / Journal of Child Neurology。

**Rank 7 · 不良反应潜伏期异质性（Weibull 形状参数分型）**（主题：发作动力学，可行性 medium）
- 每药物×关键 PT 拟合 Weibull α（<1 早发型 / ≈1 随机型 / >1 耗损型）；对 Lacosamide Fall/Dizziness、Perampanel Aggression/Somnolence 做 KM + Weibull。**价值**：回答「何时发生」而非仅「是否有信号」，转化为差异化监测时间窗。期刊：BJCP / CPT / Epilepsia。

**Rank 8 · 过量中毒结局谱比较（蓄意 vs 意外 + 心脏毒性后果）**（主题：过量与中毒，可行性 high）
- 以 Overdose/Intentional overdose/Death 识别过量案例，按蓄意/意外分层；结局为心脏事件、癫痫、死亡/危及生命；多变量 logistic + 三药 ROR 比较。**价值**：指导急诊/毒物学监护（如拉考沙胺过量心电监护时长）并衔接自杀预防。期刊：Clinical Toxicology / Drug Safety。

### 🥉 第三优先（真实世界与药物相互作用）

**Rank 9 · 儿童难治性癫痫真实世界疗效失败信号**（主题：儿科疗效失败，可行性 high）
- 以 Drug ineffective/Seizure/Status epilepticus/Multiple-drug resistance 构建疗效失败复合终点；发育阶段×药物交互。**价值**：把「疗效失败」转化为难治性癫痫结局代理，指导序贯治疗。期刊：Epilepsia / Seizure / CNS Drugs。

**Rank 10 · 单药 vs 联合对不良事件谱的修饰（DDI 挖掘）**（主题：药物相互作用，可行性 medium）
- 单药/联合异质性检验 + 配伍级 ROR 信号矩阵；聚焦 Perampanel 精神症状×CYP 酶诱导剂（CBZ/PHT）、Lacosamide/Brivaracetam CNS 抑制叠加。**价值**：检验 Perampanel 精神行为信号是否被酶诱导剂放大的暴露药理学假说。期刊：Epilepsia / BJCP / CPT。

**Rank 11 · 上市后信号时间演化与 Weber 效应**（主题：信号时序演化，可行性 high，⚠️ 需 FDA 监管行动日期）
- 按季度 ROR/EBGM 时序曲线 + Joinpoint/变点检测 + 间断时间序列（ITS）；区分 Weber 效应/刺激报告驱动的假信号与持久真信号。**价值**：为 Perampanel 黑框警告的持续有效性提供时序证据。期刊：Drug Safety / PDS / Expert Opinion on Drug Safety。

**Rank 12 · 渠道偏倚、数据质量与可及性信号解构（Brivaracetam 证伪检验）**（主题：渠道偏倚与数据质量，可行性 medium，⚠️ 需供应公告）
- 检验 Brivaracetam 的非药理事件（Product availability issue 383、Therapy interrupted 500）与最低严重结局率（30.4%）是真实耐受优势还是获批时间/渠道/数据质量伪影；IPTW/标准化校正后重比严重结局率；供应中断事件与癫痫失控的共现关联。**价值**：把可及性障碍与毒性区分开，为跨药物比较提供偏倚校正模板。期刊：PDS / Drug Safety / Epilepsia Open。

---

## 八、当前方法学空白与下一步

1. **核心缺口**：当前 `06_signal_detection_v2.R` 仅实现 Top15 频率统计 + 数据量对比，**尚未实现不相称性分析（ROR/PRR/EBGM/IC）**——而这是原始方案（readme.md）明确要求的核心信号检测步骤，也是上述 12 个方向共同的统计基础。
   > 说明：旧版 `FINAL_RESULTS.md` 中「缺乏对照组，无法进行完整 ROR/PRR 计算」的表述并不准确——FAERS 的 ROR/PRR 以**全库/亚库为背景参照**即可计算，无需外部对照组。

2. **建议实现顺序**：
   - ① 用 R（data.table）实现 ROR（95%CI）、PRR（χ²）、EBGM/EB05、IC/IC025 四种不相称性指标；
   - ② 提供可配置参考集（全库 / ASM 亚库 / 三药内部）与阈值参数；
   - ③ 挂接已配置的 `PT_AGGRESSION`/`PT_SUICIDALITY`/`PT_EPILEPSY` 与 `AGE_GROUPS` 分层；
   - ④ 输出 per-drug × per-PT 信号表，供 12 个方向直接调用。

3. **数据质量收尾**：待重跑时应用 `clamp_implausible_age()`（0–120 岁），并统一 Top 反应计数口径（唯一 PRIMARYID）。

---

## 九、数据质量说明

- **年龄缺失**：34,643 例中约 39%（13,559 例）缺失年龄，属 FAERS 自发报告的固有缺陷，分析需用完整病例 + 多重插补 + 缺失独立类别三法敏感性。
- **年龄录入错误**：已定位 3 例不可信值（-1 岁 2 例、500 岁 1 例），已备好钳制方案（`clamp_implausible_age`），尚未重跑。
- **计数口径**：`04_baseline_v2.R` 的 `top_reactions` 与 `06_signal_detection_v2.R` 的 `top15` 计数略有差异（前者按 REAC 行、后者按唯一 PRIMARYID），本文采用**唯一 PRIMARYID** 口径；后续应统一。
- **自发报告固有局限**：无法计算发生率、存在报告偏倚/刺激报告/掩蔽效应，需在下游分析中显式校正（对应方向 rank 3、11、12）。

---

## 十、结论

本次全量重跑将分析样本由 1,316 例扩展至 **37,408 例**（约 28.4 倍），覆盖全部季度（2004Q1–2026Q2）、全部年龄与全部不良反应，为稳健的上市后安全信号挖掘奠定了基础。

数据中最突出、机制最清晰的信号是 **Perampanel 的精神行为学安全性**（Aggression/Irritability/Suicide attempt/Suicidal ideation 四信号并存 + 最高严重结局率 + 最年轻人群），构成首选旗舰方向；其次为 Lacosamide 的跌倒/眩晕/过量与老年放大效应、Brivaracetam 的可及性混杂与低严重结局率的证伪检验。

**建议以「实现 ROR/PRR/EBGM/IC 不相称性分析」为下一阶段的第一优先任务**，随后依次落地 Rank 1–3 三个旗舰方向，再向器官系统（跌倒、心脏、过量）与儿科发育阶段方向延伸。
