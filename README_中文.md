# Appendix A 对称混沌图像：MATLAB 使用说明

这套程序重建 Michael Field 与 Martin Golubitsky 的《Symmetry in Chaos》第二版 Appendix A 中五张参数表对应的图像，包括：

- Table A.1：标准对称 icon；
- Table A.2：含非多项式项的 icon；
- Table A.3：方形晶格 quilt；
- Table A.4：六角晶格 quilt；
- Table A.5：对称分形。

程序使用 MATLAB R2023b 可直接运行，不需要额外 Toolbox。

> 2026-08-28 更新：已加入 Figure C.8 复数 `m`、Figure 7.18 非均匀概率配色、
> 映射等变误差、Benettin Lyapunov 估计和书中扇区敏感性实验。完整变更见
> `CHANGELOG.md`；最新接口说明以 `README.md` 为准。

## 0. 交互式参数设计器

### Symmetry Quilts（正方形与六角晶格）

运行：

```matlab
cd('/Users/sifuzhen/Desktop/399/matlab_appendixA')
symmetry_quilt_designer
```

界面可以在正方形晶格和六角晶格之间切换，并调整 `lambda`、`alpha`、
`beta`、`gamma`、`omega`、整数 `m`、初始晶格坐标、暂态点数、绘制点数、
分辨率和铺砌数量。`omega=0` 时分别显示 `D4` 或 `D6` 对称；非零时显示
`Z4` 或 `Z6` 对称。正方形还可以选择平移 `v=(0,0)` 或
`v=(0.5,0.5)`。点击“导出 PNG”可保存当前结果。

不使用界面时，可以直接调用计算核心：

```matlab
p = struct('lambda', -0.59, 'alpha', 0.2, 'beta', 0.1, ...
           'gamma', -0.33, 'omega', 0, 'm', 2, 'shift', [0;0]);
o = struct('numPoints', 500000, 'resolution', 700, 'tiles', 3);
r = symmetry_quilt_density('square', p, o);

imagesc([0 o.tiles], [0 o.tiles], r.imageData)
set(gca, 'YDir', 'normal')
axis image off
```

关于书中 `omega` 项：Appendix A 的显示公式漏掉了 `omega`，Appendix C
印刷的正方形交叉向量使用同号分量。直接代入四分之一转动可知，同号形式
并不满足标准 `Z4` 等变条件。因此本程序采用严格的旋转形式
`omega*(-sin(2*pi*y), sin(2*pi*x))`，它保留四重旋转并破坏反射。

### Symmetric Icons

如果希望自己输入 `lambda`、`alpha`、`beta`、`gamma`、`omega` 和 `n`，直接运行：

```matlab
cd('/Users/sifuzhen/Desktop/399/matlab_appendixA')
symmetric_icon_designer
```

左侧可以修改公式参数、初始点、暂态点数、绘制点数和分辨率；点击“生成图案”后，右侧显示访问频率图像。“导出 PNG”可以保存当前结果。界面还提供 Halloween、Clam Triple、Chaotic Flower 等经过验证的起始参数。

不使用图形界面时，也可以直接调用计算核心：

```matlab
p = struct('lambda', -2.7, 'alpha', 5, 'beta', 1.5, ...
           'gamma', 1, 'omega', 0, 'n', 6);
o = struct('numPoints', 500000, 'resolution', 800);
r = symmetric_icon_density(p, o);

imagesc(r.centers, r.centers, r.imageData)
set(gca, 'YDir', 'normal')
axis image off
```

### Symmetry Icon 的初值敏感性动画

如果要观察两个极为接近的点在迭代中如何分离，运行：

```matlab
cd('/Users/sifuzhen/Desktop/399/matlab_appendixA')
icon_sensitive_dependence_designer
```

窗口左侧可调整映射参数、`z1`、初始距离 `|z2-z1|`、扰动方向和
演示次数。程序按
`z2 = z1 + |z2-z1|*exp(i*direction)` 构造第二个点。点击
“生成背景并开始演示”后，青色和粉色轨迹分别标记
`F^k(z1)` 和 `F^k(z2)`；下方半对数曲线显示每次迭代后的距离。
动画结束后可用左侧“查看第 k 次迭代”数值框逐步检查，也可导出当前界面。

默认 Halloween `D6` 示例中，两点初始相距约 `1e-9`，但通常在
40–80 次迭代内就会变得肉眼可分辨。一对轨道能直观演示初值敏感性，
但它本身不是对整个动力系统混沌性的严格证明。

只做数值计算而不打开界面时，可调用：

```matlab
p = struct('lambda', -2.7, 'alpha', 5, 'beta', 1.5, ...
           'gamma', 1, 'omega', 0, 'n', 6);
z1 = -0.2663785920993562 + 0.1539823295034087i;
r = icon_sensitive_trajectory(p, z1, 1e-9, 0.37*180/pi, 80);
semilogy(r.iterations, r.distance)
```

## 1. 第一次使用

在 MATLAB 中进入本文件夹：

```matlab
cd('/Users/sifuzhen/Desktop/399/matlab_appendixA')
```

查看所有可用的附录编号：

```matlab
appendixA_plot('list')
```

绘制 Appendix A 的 Figure 1.1（Halloween）：

```matlab
appendixA_plot('icon', '1.1');
```

## 2. 四类常用命令

```matlab
% 对称 icon，Tables A.1-A.2
appendixA_plot('icon', '3.4');

% 方形 quilt，Table A.3
appendixA_plot('square', '6.1');

% 六角形 quilt，Table A.4
appendixA_plot('hex', '6.4');

% 对称分形，Table A.5
appendixA_plot('fractal', '7.14');
```

特殊编号：

- `5.14-D6` 和 `5.14-Z6` 对应 Figure 5.14 的两组参数；
- `5.13` 是标准公式，`5.13-NP` 是加入非多项式项后的版本；
- `1.15`、`1.16` 或 `1.15/1.16` 都会选择 The Trampoline；
- 六角 quilt 还可以使用 `C.8` 和 `C.9`。

## 3. 保存高清图

```matlab
opts = struct();
opts.numPoints = 3000000;       % 迭代点数，越大越细腻
opts.resolution = 1400;         % 图像分箱分辨率
opts.burnIn = 10000;            % 丢弃暂态
opts.visible = true;
opts.savePath = 'snowflake.png';
opts.exportDPI = 300;

appendixA_plot('fractal', '7.14', opts);
```

建议先用默认值预览；确认构图后，把 `numPoints` 提升到 300 万至 1000 万，把 `resolution` 提升到 1200 至 2000。

## 4. 一次生成五张示例

```matlab
appendixA_demo
```

图片会保存到当前目录下的 `appendixA_output` 文件夹。也可以指定目录：

```matlab
appendixA_demo('/Users/sifuzhen/Desktop/399/my_images')
```

## 5. 改变初始点

确定性的 icon 可能有多个共轭吸引子。改变初始点可以得到对称相关、但位置不同的图案：

```matlab
opts = struct('initialPoint', 0.2 + 0.1i);
appendixA_plot('icon', '5.15', opts);
```

对于 quilt，初始点写成二维列向量：

```matlab
opts = struct('initialPoint', [0.2; 0.3]);
appendixA_plot('square', '6.2', opts);
```

## 6. 程序做了什么

Icon 使用 Appendix A 的复映射反复迭代。程序丢弃最初的 `burnIn` 个暂态点，再把后续点落入二维像素网格；每个像素的颜色由 `log(1 + 访问次数)` 决定。

Quilt 在二维环面上迭代。方形图案对两个坐标取模 1；六角图案先换算到六角晶格坐标、取模 1，再映回直角坐标，因此拼接处不会出现接缝。

Fractal 对基础仿射映射 `rho(X)=A*X+b` 随机选择一个 `Z_n` 或 `D_n` 群元素，计算 `g*rho(X)`。随机种子默认为 399，所以重复运行会得到相同结果。

## 7. 与书中印刷图的差异

Appendix A 给出了映射和参数，但没有为每幅图完整列出原始调色板、裁剪窗口、初始点和实际迭代次数。因此本程序复现的是几何结构和访问频率，不保证与书中印刷色彩逐像素一致。

Appendix C 只说六角 quilt 的非零 `omega` 项作“类似修改”，没有写出完整展开式。程序采用与旋转对称相容的 90 度振幅旋转来实现手性项；`omega=0` 的所有六角 quilt 不受这个约定影响。

Figure 1.7（Wild Chaos）还有一个特殊限制：Appendix A 给出了公式参数，却没有记录生成书中图像时使用的初始点。按印刷公式进行大范围初值扫描时，普通的非轴向轨道都会逃逸；一个公开的第三方实现也要求用户手动点击初始点，但其参数文件没有保存这个点。因此程序保留了 Table A.2 的原始参数，但在没有明确初值时会报告这个限制，不会用另一条公式冒充 Figure 1.7。其余 62 组参数均可直接运行。

## 8. 自检

交互式 Quilt 设计器及其 `D4/Z4/D6/Z6` 路径可以运行：

```matlab
test_symmetry_quilt
```

检查近点双轨道计算和动画窗口：

```matlab
test_icon_sensitive_dependence
```

```matlab
test_appendixA
```

如果看到 `appendixA_plot smoke tests passed.`，说明四条绘图路径和非多项式 icon 都可以正常运行。

要低分辨率巡检所有可执行参数组，可运行：

```matlab
test_all_presets
```
