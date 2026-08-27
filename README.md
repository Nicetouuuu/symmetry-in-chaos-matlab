# Appendix A 对称混沌图像：MATLAB 使用说明

本文件夹用 MATLAB 重建 Michael Field 与 Martin Golubitsky 的《Symmetry in Chaos》第二版 Appendix A 参数表，并提供自由参数设计器、初值敏感性演示和自检脚本。

覆盖范围：

- Table A.1：标准 symmetric icons；
- Table A.2：含非多项式项的 symmetric icons；
- Table A.3：正方形晶格 symmetry quilts；
- Table A.4：六角晶格 symmetry quilts；
- Table A.5：symmetric fractals。

代码共录入 63 组书中参数。其中 62 组可以直接运行；Figure 1.7（Wild Chaos）因书中未给出生成图像所需的特殊初值，必须由用户明确提供初值，详见“实现约定与已知限制”。

## 输出预览

| Figure 1.1：Halloween，standard icon | Figure 6.1：Gyroscopes，square quilt |
|---|---|
| ![Halloween symmetric icon](preview/icon_1_1.png) | ![Square symmetry quilt](preview/square_6_1.png) |

| Figure 6.4：Sundial Mosaic，hex quilt | Figure 7.14：Snowflake，symmetric fractal |
|---|---|
| ![Hexagonal symmetry quilt](preview/hex_6_4.png) | ![Symmetric fractal](preview/fractal_7_14.png) |

这些 PNG 是示例输出，不是逐像素回归测试的基准图。

## 运行环境

- 目标环境：MATLAB R2023b；
- 代码只调用 MATLAB 基础函数，没有第三方依赖，也没有引用额外 Toolbox；
- 更早的 MATLAB 版本和 GNU Octave 未验证；
- 三个 `*_designer` 界面使用 `uifigure`，需要 MATLAB Desktop 图形环境；
- 高点数、高分辨率和多块铺砌会明显增加运行时间与内存占用，请先低分辨率预览。

## 三分钟快速开始

在 MATLAB 的 **Current Folder** 中打开本文件夹，或把下面路径换成你本机的实际路径：

```matlab
cd('/path/to/matlab_appendixA')
```

先查看已经录入的全部预设：

```matlab
appendixA_plot('list')
```

再用较轻量的设置生成 Figure 1.1：

```matlab
opts = struct('numPoints', 50000, ...
              'burnIn', 2000, ...
              'resolution', 300, ...
              'visible', true);

r = appendixA_plot('icon', '1.1', opts);
```

如果希望直接调参数，不必先学习所有函数：

```matlab
symmetric_icon_designer
symmetry_quilt_designer
icon_sensitive_dependence_designer
```

这三个界面默认会立即计算；较慢的电脑可以创建界面后再手动点击生成：

```matlab
iconApp = symmetric_icon_designer(false);
quiltApp = symmetry_quilt_designer(false);
sensitivityApp = icon_sensitive_dependence_designer(false);
```

## 应该运行哪个文件

| 文件 | 用途 | 重要边界 |
|---|---|---|
| `appendixA_plot.m` | 按书中编号绘制 Tables A.1–A.5 的预设 | 唯一覆盖全部可执行预设的入口 |
| `appendixA_demo.m` | 一次生成五张代表性图片 | 默认输出到 `appendixA_output/` |
| `symmetric_icon_designer.m` | 自由调整 standard icon 的图形界面 | 不支持 Table A.2 的非多项式项 |
| `symmetric_icon_density.m` | standard icon 的无界面计算核心 | 严格使用给定初值，不自动寻找替代初值 |
| `symmetry_quilt_designer.m` | square/hex quilt 的图形界面 | 支持 Figure C.8 的复数 `m` |
| `symmetry_quilt_density.m` | square/hex quilt 的无界面计算核心 | square 使用实整数 `m`；hex 支持六次单位根倍数 |
| `icon_sensitive_dependence_designer.m` | 两个邻近 icon 轨道的动画与距离图 | 是数值演示，不是混沌的严格证明 |
| `icon_sensitive_trajectory.m` | 邻近双轨道和最大 Lyapunov 指数 | 扰动方向的单位是“度” |
| `icon_wedge_sensitivity.m` | 复现 Figures 5.2–5.5 的扇区着色实验 | 返回多个迭代次数的分类/RGB 图 |
| `symmetry_equivariance_error.m` | 数值检查 Icon/Square/Hex 的等变误差 | 区分旋转误差和反射误差 |
| `test_appendixA.m` | 五种绘图路径的低分辨率 smoke test | 只检查输出非空、有限 |
| `test_all_presets.m` | 巡检 62 组可执行预设 | 跳过缺少初值的 Figure 1.7 |
| `test_symmetry_quilt.m` | 检查部分 quilt 对称性质并创建 GUI | 需要桌面图形环境 |
| `test_icon_sensitive_dependence.m` | 检查双轨道分离并创建 GUI | 需要桌面图形环境 |
| `preview/` | 示例输出和界面截图 | 不参与程序计算 |

## 图中的点和颜色是怎样得到的

生成 icon 或 quilt 时，程序并不是先画好一个花纹再填色，而是让一个点按照固定规则不断移动：

1. 选择一个初始点；
2. 用同一个映射反复计算“下一个点”，得到一条轨道；
3. 丢弃最初的 `burnIn` 个暂态点；
4. 把后续轨道点放进二维像素网格；
5. 统计每个像素被访问多少次；
6. 对访问次数计算 `log(1 + hits)`，将正像素的 99.7% 分位数作为亮度上限进行截断，再归一化到 `[0,1]`；
7. 最后套用色图。访问越频繁的像素通常越亮。

所以，**着色只是在显示轨道的访问频率；颜色不会产生新的点，也不会改变点的运动规则。**

标准 icon 的核心映射是

```text
F(z) = (lambda + alpha*|z|^2 + beta*Re(z^n) + i*omega)*z
       + gamma*conj(z)^(n-1).
```

这里的 `z` 是复数，因此一个复数同时表示平面中的横坐标和纵坐标。Table A.2 的预设还会在第一个系数中加入依赖方向的非多项式项。

`omega = 0` 或 `omega ~= 0` 通常对应程序标出的 `D_n/Z_n`、`D4/Z4`、`D6/Z6`。特殊的 hex preset `C.8` 虽然 `omega=0`，但复数 `m` 使它标为 `Z6`。这些都是程序实现的**映射等变对称性标签**，不保证任意单个吸引子或有限数量采样点在肉眼下必然显示完整的群对称；书中讨论的“平均意义下的对称”也需要足够长的轨道来观察。

## 按书中编号绘图：`appendixA_plot`

基本格式：

```matlab
r = appendixA_plot(category, figureID, opts);
```

四类常用命令：

```matlab
appendixA_plot('icon',    '3.4');
appendixA_plot('square',  '6.1');
appendixA_plot('hex',     '6.4');
appendixA_plot('fractal', '7.14');
```

录入数量：

| 类别 | 参数组数 | 默认 `numPoints` | 默认 `burnIn` | 默认 `resolution` | 默认 `tiles` |
|---|---:|---:|---:|---:|---:|
| `icon` | 28（其中 1.7 需用户初值） | 1,200,000 | 5,000 | 900 | 不使用 |
| `square` | 12 | 1,200,000 | 5,000 | 700 | 3 |
| `hex` | 7 | 1,200,000 | 5,000 | 650 | 3 |
| `fractal` | 16 | 1,000,000 | 100 | 900 | 不使用 |

特殊编号与别名：

- `5.14-D6` 与 `5.14-Z6` 是 Figure 5.14 的两组参数；只写 `5.14` 时默认选择 `D6`；
- `5.13` 是标准公式，`5.13-NP` 是加入非多项式项的版本；
- `1.15`、`1.16` 或 `1.15/1.16` 都会选择 The Trampoline；
- 六角 quilt 还可以使用 `C.8` 和 `C.9`；
- `appendixA_plot('list')` 会列出全部已录入预设，包括不能在缺省初值下运行的 Figure 1.7。

### `opts` 选项

| 字段 | 作用 | 默认值/适用范围 |
|---|---|---|
| `numPoints` | 丢弃暂态后记录的点数 | 见上表 |
| `burnIn` | 希望丢弃的暂态步数 | 见上表；preset icon 实际至少预热 1,000 步 |
| `resolution` | 单个直方图的边长 | 见上表 |
| `tiles` | quilt 横纵方向重复的基本单元数 | square/hex 默认 3 |
| `seed` | fractal 随机群元素的随机种子 | 399；只影响 fractal |
| `visible` | 图窗是否可见 | `true` |
| `savePath` | 非空时导出图片 | 默认不保存 |
| `exportDPI` | 导出分辨率 | 240 |
| `initialPoint` | 自定义初值 | 默认使用预设或内部默认值 |
| `omegaConvention` | square quilt 的 `omega` 公式 | `equivariant`；也可选 `book` |
| `groupProbabilities` | fractal 各群元素的选择权重 | 默认等概率；Figure 7.18 自带交替权重 |
| `colorMode` | 密度到颜色的映射方式 | `density`、`book-bands` 或 fractal 的 `probability-classes` |

未知选项名会直接报错，避免拼写错误被静默忽略。

### 初值的实际行为

- 对 icon，若指定或预设的初值发散，`appendixA_plot` 会尝试一组内置候选点；`r.initialPoint` 才是本次真正采用的初值。即使把 `burnIn` 设为小于 1,000，preset icon 也会至少预热 1,000 步。
- Figure 1.7 没有可用的出版初值；未明确提供 `opts.initialPoint` 时会报错。
- 对 square，自定义 `initialPoint` 是 `[x;y]`，与单位方形基本单元坐标相同。
- 对 hex，这个预设入口把自定义 `initialPoint` 解释为平面直角坐标 `[x;y]`；下文的 `symmetry_quilt_density` 则使用六角晶格基本单元坐标 `[u;v]`。两者不要混用。
- fractal 固定从 `[0;0]` 开始，忽略 `opts.initialPoint`。

### 返回值

`appendixA_plot` 返回结构体，包含：

- `figure`、`axes`：生成的 MATLAB 图窗和坐标轴；
- `density`：未做色调映射的像素访问次数；
- `parameters`：本次预设参数；
- `initialPoint`：实际使用的起点；square/hex 另外返回 `finalPoint`；
- `imageData`：已经完成亮度/颜色类别映射的图像数据；
- fractal 还返回实际归一化后的 `groupProbabilities` 和可选的 `classDensity`。

批量生成时，`visible=false` 仍会创建隐藏图窗；用完应主动关闭：

```matlab
r = appendixA_plot('icon', '1.1', struct('visible', false));
close(r.figure)
```

## 三个交互式工具

### 1. Standard Symmetric Icon Designer

```matlab
symmetric_icon_designer
```

可以修改 `lambda`、`alpha`、`beta`、`gamma`、`omega`、`n`、复数初值、暂态点数、绘制点数、分辨率与色图，并导出 300 DPI PNG。内置 Halloween、Mayan Bracelet、Clam Triple、Chaotic Flower、Kachina Dolls 和 French Glass 六组示例。

![Standard icon designer](preview/symmetric_icon_designer.png)

该界面只实现标准 icon 公式。需要 Table A.2 的非多项式预设时，请使用 `appendixA_plot('icon', id)`。

### 2. Symmetry Quilt Designer

```matlab
symmetry_quilt_designer
```

可以在正方形和六角晶格之间切换，修改公式参数、`m` 的整数系数和单位根、初始晶格坐标、暂态点数、绘制点数、分辨率、铺砌数量与色图。正方形还可以选择 `shift = [0;0]` 或 `[0.5;0.5]`。

| Square 模式 | Hexagonal 模式 |
|---|---|
| ![Square quilt designer](preview/symmetry_quilt_designer_square.png) | ![Hexagonal quilt designer](preview/symmetry_quilt_designer_hexagonal.png) |

GUI 包含全部 12 组 square 预设和全部 7 组 hex 预设，包括使用 `m=exp(i*pi/3)` 的 Figure C.8。

### 3. Icon 初值敏感性演示

```matlab
icon_sensitive_dependence_designer
```

青色与粉色轨迹分别表示 `F^k(z1)` 与 `F^k(z2)`；下方半对数图显示两点每次迭代后的距离。默认 Halloween 示例让两个初始点只相差约 `1e-9`，但它们随后可能变得肉眼可分辨。

| 第 40 次迭代 | 第 80 次迭代 |
|---|---|
| ![Sensitive dependence at k=40](preview/icon_sensitive_dependence_k40.png) | ![Sensitive dependence at k=80](preview/icon_sensitive_dependence_k80.png) |

一对轨道的分离仍只是初值敏感性的直观证据。`lyapunovEstimate` 现在使用 Jacobian、逐步切向量重归一化的 Benettin 方法；`pairGrowthEstimate` 保留两轨道早期分离拟合，便于比较。两者都是沿有限轨道得到的数值估计，不是全局证明。

## 无界面计算核心

### Standard icon：`symmetric_icon_density`

```matlab
p = struct('lambda', -2.7, 'alpha', 5, 'beta', 1.5, ...
           'gamma', 1, 'omega', 0, 'n', 6);
o = struct('initialPoint', 0.01 + 0.02i, ...
           'numPoints', 500000, 'burnIn', 5000, ...
           'resolution', 800);

r = symmetric_icon_density(p, o);
imagesc(r.centers, r.centers, r.imageData)
set(gca, 'YDir', 'normal')
axis image off
```

默认值为 350,000 个点、5,000 个暂态点、700 分辨率和 `escapeRadius=1e6`。函数严格使用给定初值；轨道发散或退化时会报错，不会自动换点。返回值包含 `points`、原始 `density`、归一化后的 `imageData`、坐标中心、对称标签、访问像素数和单像素最大访问次数。

此核心只支持 standard icon，不支持 Table A.2 的非多项式项。

### Square/hex quilt：`symmetry_quilt_density`

```matlab
p = struct('lambda', -0.59, 'alpha', 0.2, 'beta', 0.1, ...
           'gamma', -0.33, 'omega', 0, 'm', 2, ...
           'shift', [0;0]);
o = struct('initialPoint', [0.173;0.419], ...
           'numPoints', 500000, 'burnIn', 5000, ...
           'resolution', 500, 'tiles', 3);

r = symmetry_quilt_density('square', p, o);
imagesc([0 o.tiles], [0 o.tiles], r.imageData)
set(gca, 'YDir', 'normal')
axis image off
```

这里两种晶格的 `initialPoint` 都是基本单元坐标 `[u;v]`。Square 的 `m` 必须是实整数，`shift` 只允许 `[0;0]` 与 `[0.5;0.5]`；hex 的 `m` 可以是整数乘以六次单位根，且固定使用 `[0;0]`。返回值包含原始/归一化密度、坐标中心、最终点、对称标签和访问统计。

程序只计算一个基本单元的访问次数；`tiles` 使用 `repmat` 精确复制这个单元，并不是为每一块重新运行轨道。因此最终图像的边长约为 `tiles*resolution`，像素总量按 `tiles^2` 增长。

### 邻近双轨道：`icon_sensitive_trajectory`

```matlab
p = struct('lambda', -2.7, 'alpha', 5, 'beta', 1.5, ...
           'gamma', 1, 'omega', 0, 'n', 6);
z1 = -0.2663785920993562 + 0.1539823295034087i;

directionDegrees = 0.37 * 180/pi;
r = icon_sensitive_trajectory(p, z1, 1e-9, ...
                              directionDegrees, 80);
semilogy(r.iterations, r.distance)
```

扰动方向的单位明确为“度”，第二个点按

```text
z2 = z1 + initialSeparation*exp(i*pi*directionDegrees/180)
```

构造。结果包含两条轨道、逐步距离、相对初始距离的放大倍数、Benettin 最大 Lyapunov 估计、两轨道早期拟合增长率和估计翻倍时间。

### 书中扇区敏感性实验

```matlab
p = struct('lambda', 2.5, 'alpha', -2.5, 'beta', 0, ...
           'gamma', 0.9, 'omega', 0, 'n', 3);
r = icon_wedge_sensitivity(p, ...
    struct('iterations', [1 2 8 60 120], 'resolution', 500));
imshow(r.rgbImages{4})
```

每个初始像素按第 `k` 次迭代落入的 `2*n` 个扇区之一着色，对应书中 Figures 5.2–5.5 的思路。

### 映射等变性诊断

```matlab
d = symmetry_equivariance_error('icon', p);
fprintf('rotation %.3e, reflection %.3e\n', ...
    d.rotationError, d.reflectionError)
```

该函数也支持 `square` 与 `hexagonal`，用于区分“参数标签”和实际数值等变误差。

## 一次生成五张代表性图片

```matlab
appendixA_demo
```

默认生成 standard icon 1.1、nonpolynomial icon 3.4、square 6.1、hex 6.4 和 fractal 7.14，并保存到当前目录的 `appendixA_output/`。也可以指定相对当前目录的输出文件夹：

```matlab
appendixA_demo(fullfile(pwd, 'my_images'))
```

## 保存图片与可复现记录

```matlab
opts = struct();
opts.numPoints = 1000000;
opts.burnIn = 10000;
opts.resolution = 1000;
opts.visible = false;
opts.savePath = fullfile(pwd, 'figure_1_1.png');
opts.exportDPI = 300;

r = appendixA_plot('icon', '1.1', opts);
disp(r.parameters)
disp(r.initialPoint)   % icon 实际采用的初值
close(r.figure)
```

若希望别人能够复现实验，请同时记录：

- 图号与全部公式参数；
- 实际初值；
- `burnIn`、`numPoints` 与 `resolution`；
- quilt 的晶格类型、`tiles` 和初值坐标约定；
- fractal 的 `seed`；
- MATLAB 版本与任何实现改动。

Icon 与 quilt 是确定性迭代；同一实现、初值和参数应给出同一轨道。Fractal 会随机选择群元素，但默认 `seed=399`，所以相同 MATLAB 实现下可以重复生成相同结果。

## 性能与内存建议

建议逐级增加计算量：

| 用途 | `numPoints` | `resolution` | 建议 |
|---|---:|---:|---|
| 快速检查参数 | 50,000–100,000 | 250–400 | 先确认轨道没有发散 |
| 普通预览 | 350,000–1,200,000 | 500–900 | 接近 GUI 或 preset 默认值 |
| 最终导出 | 逐步增加 | 逐步增加 | 每次观察细节收益与内存占用 |

不要一开始就把点数设为千万级或把 quilt 同时设为高 `resolution`、高 `tiles`。Icon 和 fractal 仍会保存轨道点；20,000,000 个双精度复数单独就约占 320 MB。Square/hex quilt 已改成流式累计基本单元直方图，不再保存全部 `u/v` 轨道，但铺砌图像仍会随 `(tiles*resolution)^2` 增长。

如果只需要最终 PNG，可使用 `visible=false`，生成后关闭 `r.figure`，并在不再需要数值结果时清除大结构体。

## 实现约定与已知限制

### 1. 为什么不会与书中图片逐像素相同

Appendix A 给出了映射和参数，但没有为每幅图完整记录原始调色板、裁剪窗口、初始点和实际迭代次数。本程序重建的是几何结构与访问频率，不保证颜色和每个像素与印刷图相同。

Icon 与 fractal 的绘图区会根据本次记录点的最大横纵坐标自动取对称方窗，并留约 3.5% 边距；这也会造成不同运行设置下裁剪范围变化。

### 2. Square quilt 的 `omega` 项

Appendix A 的显示公式没有写出 `omega`，而 Appendix C 印刷的正方形交叉向量使用同号分量。直接检查四分之一旋转可见，同号形式不满足程序采用的标准 `Z4` 等变条件。本实现使用

```text
omega*(-sin(2*pi*y), sin(2*pi*x))
```

作为默认 `omegaConvention='equivariant'`：它保留四重旋转并破坏反射。若需要严格比较书中印刷式，可设置 `omegaConvention='book'`；数值诊断会显示该形式在标准四分之一转动作用下不满足同一等变条件。

### 3. Hex quilt 的 `omega` 项与 `C.8`

Appendix C 对六角 quilt 的非零 `omega` 项只说明作“类似修改”，没有给出完整展开式。本实现采用与旋转对称相容的 90 度振幅旋转；`omega=0` 的六角 quilt 不受此约定影响。

`C.8` 的 `m=exp(i*pi/3)` 现在同时由 `appendixA_plot`、`symmetry_quilt_density` 和 Quilt Designer 支持。复数 `m` 保留六重旋转但打破反射，因此标记为 `Z6`。

### 4. Figure 1.7（Wild Chaos）

Table A.2 给出了公式参数，却没有记录书中图像使用的特殊初值。按印刷公式扫描普通非轴向初值时轨道会逃逸，因此程序不会用另一条公式冒充 Figure 1.7。调用时必须明确提供：

```matlab
opts = struct('initialPoint', yourComplexInitialPoint);
appendixA_plot('icon', '1.7', opts);
```

即使提供了一个点，也仍需检查它是否产生有界、非退化轨道。

## 自检

先运行不需要交互操作的低分辨率 smoke test：

```matlab
test_appendixA
```

它检查 standard icon、nonpolynomial icon、square、hex 和 fractal 五条路径，只断言密度非空且数值有限。

巡检全部 62 组可执行预设：

```matlab
test_all_presets
```

这会跳过 Figure 1.7，运行时间也会长于单一 smoke test。

在 MATLAB Desktop 中检查 quilt 对称路径和两个 GUI：

```matlab
test_symmetry_quilt
test_icon_sensitive_dependence
test_symmetry_diagnostics
test_icon_wedge_sensitivity
```

这些测试不是视觉回归测试；通过测试不表示图片与书逐像素相同，也不构成对混沌或完整对称性的数学证明。

## 常见问题

### MATLAB 提示找不到函数

确认 Current Folder 是 `matlab_appendixA`，或执行：

```matlab
addpath('/path/to/matlab_appendixA')
```

### 轨道发散、退化或密度为空

- 先运行已验证预设，确认环境和绘图路径正常；
- 检查参数符号、`n/m` 以及初值坐标约定；
- standard 核心不会自动换初值，可以换一个靠近吸引域的初值；
- Figure 1.7 没有内置可用初值；
- 不要把“更多点”当成修复发散的方法，发散来自轨道本身。

### 内存不足或运行太慢

依次降低 `numPoints`、`resolution` 和 quilt 的 `tiles`；关闭不需要的图窗并清除包含 `points` 的结果结构体。

### 图形与书中不同

先核对 figure ID、参数、实际初值、点数和裁剪范围。颜色、亮度截断和窗口是本实现的可视化选择，因此不应预期逐像素一致。

### GUI 无法创建

三个 designer 需要支持 `uifigure` 的 MATLAB Desktop。服务器、无桌面会话或 GNU Octave 不属于当前支持环境；可改用无界面计算核心。

## 参考文献与使用说明

Michael Field and Martin Golubitsky, *Symmetry in Chaos: A Search for Pattern in Mathematics, Art, and Nature*, 2nd ed., Society for Industrial and Applied Mathematics (SIAM), 2009, ISBN 978-0-898716-72-6.

当前文件夹没有附带独立的 `LICENSE` 文件。如需公开发布、修改后分发代码，或重用书中的图表与文字，请先确认相应许可和课程要求。
