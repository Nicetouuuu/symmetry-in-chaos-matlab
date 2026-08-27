# 修改日志

## 2026-08-28

### 数学核心与结构

- 新增 `symmetric_icon_step.m`，统一 standard/nonpolynomial Icon 单步映射；预设入口、密度核心和敏感性实验不再各自维护重复公式。
- 新增 `symmetry_quilt_square_step.m`、`symmetry_quilt_hex_geometry.m` 和 `symmetry_quilt_hex_step.m`，统一 Quilt 的晶格与 Fourier 单步计算。
- 修正 `appendixA_plot` 中 square/hex 的返回元数据：`initialPoint` 保存起点，新增 `finalPoint` 保存最终点。

### 与书中内容的补全

- Hex Quilt 支持整数乘以六次单位根的复数 `m`；Figure C.8 `Hex Nuts` 现可通过计算核心和 GUI 运行。
- Square Quilt 新增 `omegaConvention='equivariant'|'book'`，区分严格旋转等变实现和 Appendix C 印刷形式。
- Figure 7.18 加入非均匀群元素选择概率；新增 `probability-classes` 双类别配色，可研究几何对称与统计/颜色对称的差异。
- 新增 `book-bands` 访问概率分段配色，按 Figure 1.13 的访问次数阈值归一化。
- 新增 `icon_wedge_sensitivity.m`，实现 Figures 5.2–5.5 的扇区终点着色实验。

### 数值诊断

- `icon_sensitive_trajectory` 使用 Benettin 切向量重归一化方法估计最大 Lyapunov 指数；原双轨道早期拟合保留为 `pairGrowthEstimate`。
- 新增 `symmetry_equivariance_error.m`，分别报告 Icon、Square Quilt 和 Hex Quilt 的旋转/反射等变误差。
- Square/hex Quilt 改为流式累计基本单元访问直方图，不再保存全部轨道坐标。
- Fractal 预设创建时检查仿射矩阵是否为 Euclidean contraction。

### 测试与文档

- 扩展 `test_symmetry_quilt.m`，覆盖书中/严格 `omega` 约定以及 Figure C.8 复数 `m`。
- 扩展 `test_appendixA.m`，覆盖 Figure 7.18 概率类别配色和书中访问频率分段配色。
- 新增 `test_symmetry_diagnostics.m` 和 `test_icon_wedge_sensitivity.m`。
- 更新 `README.md`，记录新选项、返回字段、已知约定和示例。

### 兼容性

- 保留原有 `appendixA_plot`、三个 Designer 和三个无界面核心的调用方式。
- Figure 1.7 仍需要书中未公开的特殊初值；本次修改没有用其他公式替代。

### 验证结果

- MATLAB `checkcode`：全部 `.m` 文件共 0 条问题。
- `test_appendixA`、`test_symmetry_quilt`、`test_icon_sensitive_dependence`、`test_symmetry_diagnostics` 和 `test_icon_wedge_sensitivity` 全部通过。
- `test_all_presets` 的 62 组可执行预设全部通过；Figure 1.7 按既有约定跳过。
