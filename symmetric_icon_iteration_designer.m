function app = symmetric_icon_iteration_designer(autoGenerate)
%SYMMETRIC_ICON_ITERATION_DESIGNER Plot finite icon-map trajectories.
%
%   symmetric_icon_iteration_designer
%   app = symmetric_icon_iteration_designer(false)
%
% For bounded runs, this designer follows symmetric_icon_designer: it first
% discards transient iterates and then renders visit frequency in the raw
% z-plane. If the orbit escapes, it keeps the finite iterates instead of
% discarding the whole image.

    if nargin < 1
        autoGenerate = true;
    end

    figureHandle = uifigure('Name', 'Symmetric Icon 有限迭代绘图器', ...
        'Position', [70 45 1320 850], 'Color', [0.10 0.10 0.12]);
    mainGrid = uigridlayout(figureHandle, [1 2]);
    mainGrid.ColumnWidth = {370, '1x'};
    mainGrid.RowHeight = {'1x'};
    mainGrid.Padding = [12 12 12 12];
    mainGrid.ColumnSpacing = 12;

    controlPanel = uipanel(mainGrid, 'Title', '映射、迭代与显示设置', ...
        'FontWeight', 'bold');
    controlPanel.Layout.Row = 1;
    controlPanel.Layout.Column = 1;
    controlGrid = uigridlayout(controlPanel, [21 2]);
    controlGrid.ColumnWidth = {150, '1x'};
    controlGrid.RowHeight = [repmat({'fit'}, 1, 20), {'1x'}];
    controlGrid.Padding = [12 10 12 10];
    controlGrid.RowSpacing = 6;

    uilabel(controlGrid, 'Text', '示例参数');
    presetDropDown = uidropdown(controlGrid, ...
        'Items', {'Halloween (D6)', 'Mayan Bracelet (D7)', ...
                  'Clam Triple (Z3)', 'Chaotic Flower (Z5)', ...
                  'Kachina Dolls (D23)', 'French Glass (D9)', ...
                  '线性发散示例 (D3)', '自定义'}, ...
        'Value', 'Halloween (D6)');

    lambdaField = addNumericField('lambda', -2.7);
    alphaField = addNumericField('alpha', 5.0);
    betaField = addNumericField('beta', 1.5);
    gammaField = addNumericField('gamma', 1.0);
    omegaField = addNumericField('omega', 0.0);

    uilabel(controlGrid, 'Text', 'n（映射对称阶数）');
    nSpinner = uispinner(controlGrid, 'Limits', [2 100], ...
        'Step', 1, 'Value', 6, 'RoundFractionalValues', 'on');

    initialXField = addNumericField('初始点 Re(z0)', 0.01);
    initialYField = addNumericField('初始点 Im(z0)', 0.02);

    uilabel(controlGrid, 'Text', '丢弃暂态点数');
    burnInField = uieditfield(controlGrid, 'numeric', ...
        'Value', 5000, 'Limits', [0 1e6], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '绘制迭代点数');
    pointCountField = uieditfield(controlGrid, 'numeric', ...
        'Value', 350000, 'Limits', [1 2e6], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '数值安全半径 |z|');
    radiusField = uieditfield(controlGrid, 'numeric', ...
        'Value', 1e6, 'Limits', [1 1e150], ...
        'ValueDisplayFormat', '%.6g');

    uilabel(controlGrid, 'Text', '显示方式');
    displayDropDown = uidropdown(controlGrid, ...
        'Items', {'轨道散点（按迭代着色）', '像素访问频率'}, ...
        'Value', '像素访问频率');

    uilabel(controlGrid, 'Text', '显示坐标');
    coordinateDropDown = uidropdown(controlGrid, ...
        'Items', {'自动（有界时原始，发散时压缩）', ...
                  '原始坐标 z', '压缩坐标 w=z/(1+|z|)'}, ...
        'Value', '自动（有界时原始，发散时压缩）');

    uilabel(controlGrid, 'Text', '访问频率分辨率');
    resolutionField = uieditfield(controlGrid, 'numeric', ...
        'Value', 700, 'Limits', [64 3000], ...
        'RoundFractionalValues', 'on', 'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '轨道点大小');
    pointSizeField = uieditfield(controlGrid, 'numeric', ...
        'Value', 4, 'Limits', [1 100], 'ValueDisplayFormat', '%.3g');

    uilabel(controlGrid, 'Text', '颜色');
    colorDropDown = uidropdown(controlGrid, ...
        'Items', {'火焰', 'turbo', 'parula', '灰度'}, 'Value', '火焰');

    symmetryLabel = uilabel(controlGrid, ...
        'Text', '映射对称性：D_6', 'FontWeight', 'bold');
    symmetryLabel.Layout.Column = [1 2];

    generateButton = uibutton(controlGrid, 'push', ...
        'Text', '生成图案（发散时保留有限点）', 'FontWeight', 'bold', ...
        'BackgroundColor', [0.20 0.55 0.90], ...
        'FontColor', [1 1 1]);
    generateButton.Layout.Column = [1 2];

    saveButton = uibutton(controlGrid, 'push', ...
        'Text', '导出当前图像 PNG', 'Enable', 'off');
    saveButton.Layout.Column = [1 2];

    statusLabel = uilabel(controlGrid, ...
        'Text', ['有界时按原设计器的方法着色；发散时仍会绘制' ...
                 '数值安全范围内的有限迭代点。'], ...
        'WordWrap', 'on', 'VerticalAlignment', 'top');
    statusLabel.Layout.Column = [1 2];

    plotPanel = uipanel(mainGrid, 'Title', '有限迭代结果', ...
        'FontWeight', 'bold');
    plotPanel.Layout.Row = 1;
    plotPanel.Layout.Column = 2;
    plotGrid = uigridlayout(plotPanel, [1 1]);
    plotGrid.Padding = [5 5 5 5];
    axesHandle = uiaxes(plotGrid, 'Color', [0 0 0]);
    axesHandle.Box = 'off';
    title(axesHandle, '等待生成', 'Color', [0.12 0.12 0.12]);

    presetDropDown.ValueChangedFcn = @applyPreset;
    lambdaField.ValueChangedFcn = @parameterChanged;
    alphaField.ValueChangedFcn = @parameterChanged;
    betaField.ValueChangedFcn = @parameterChanged;
    gammaField.ValueChangedFcn = @parameterChanged;
    omegaField.ValueChangedFcn = @parameterChanged;
    nSpinner.ValueChangedFcn = @parameterChanged;
    initialXField.ValueChangedFcn = @parameterChanged;
    initialYField.ValueChangedFcn = @parameterChanged;
    burnInField.ValueChangedFcn = @computationChanged;
    pointCountField.ValueChangedFcn = @computationChanged;
    radiusField.ValueChangedFcn = @computationChanged;
    displayDropDown.ValueChangedFcn = @renderOptionChanged;
    coordinateDropDown.ValueChangedFcn = @renderOptionChanged;
    resolutionField.ValueChangedFcn = @renderOptionChanged;
    pointSizeField.ValueChangedFcn = @renderOptionChanged;
    colorDropDown.ValueChangedFcn = @recolorPlot;
    generateButton.ButtonPushedFcn = @generatePlot;
    saveButton.ButtonPushedFcn = @savePlot;

    app = struct();
    app.Figure = figureHandle;
    app.Axes = axesHandle;
    app.GenerateButton = generateButton;
    app.SaveButton = saveButton;
    app.PresetDropDown = presetDropDown;
    app.BurnInField = burnInField;
    app.PointCountField = pointCountField;
    app.RadiusField = radiusField;
    app.DisplayDropDown = displayDropDown;
    app.CoordinateDropDown = coordinateDropDown;
    app.ResolutionField = resolutionField;
    app.StatusLabel = statusLabel;

    if autoGenerate
        drawnow;
        generatePlot([], []);
    end

    function field = addNumericField(labelText, defaultValue)
        uilabel(controlGrid, 'Text', labelText);
        field = uieditfield(controlGrid, 'numeric', ...
            'Value', defaultValue, 'ValueDisplayFormat', '%.8g');
    end

    function parameterChanged(~, ~)
        if ~strcmp(presetDropDown.Value, '自定义')
            presetDropDown.Value = '自定义';
        end
        updateSymmetryLabel();
        statusLabel.Text = '映射或初值已修改，点击按钮重新计算轨道。';
    end

    function computationChanged(~, ~)
        statusLabel.Text = '迭代设置已修改，点击按钮重新计算轨道。';
    end

    function renderOptionChanged(~, ~)
        if isempty(figureHandle.UserData)
            return
        end
        renderResult(figureHandle.UserData);
        statusLabel.Text = makeStatusText(figureHandle.UserData);
    end

    function applyPreset(~, ~)
        if strcmp(presetDropDown.Value, '自定义')
            return
        end

        switch presetDropDown.Value
            case 'Halloween (D6)'
                values = [-2.7, 5.0, 1.5, 1.0, 0.0, 6, 0.01, 0.02];
            case 'Mayan Bracelet (D7)'
                values = [-2.08, 1.0, -0.1, 0.167, 0.0, 7, 0.01, 0.02];
            case 'Clam Triple (Z3)'
                values = [1.56, -1.0, 0.1, -0.82, 0.12, 3, 0.01, 0.02];
            case 'Chaotic Flower (Z5)'
                values = [-2.5, 5.0, -1.9, 1.0, 0.188, 5, 0.01, 0.02];
            case 'Kachina Dolls (D23)'
                values = [2.409, -2.5, 0.0, 0.9, 0.0, 23, 0.01, 0.02];
            case 'French Glass (D9)'
                values = [-2.05, 3.0, -16.79, 1.0, 0.0, 9, 0.01, 0.02];
            case '线性发散示例 (D3)'
                values = [2.0, 0.0, 0.0, 0.0, 0.0, 3, 0.10, 0.05];
        end

        lambdaField.Value = values(1);
        alphaField.Value = values(2);
        betaField.Value = values(3);
        gammaField.Value = values(4);
        omegaField.Value = values(5);
        nSpinner.Value = values(6);
        initialXField.Value = values(7);
        initialYField.Value = values(8);
        updateSymmetryLabel();
        statusLabel.Text = '示例参数已载入，点击按钮计算有限轨道。';
    end

    function updateSymmetryLabel()
        if omegaField.Value == 0
            groupName = sprintf('D_%d（旋转 + 反射）', round(nSpinner.Value));
        else
            groupName = sprintf('Z_%d（仅旋转）', round(nSpinner.Value));
        end
        symmetryLabel.Text = ['映射对称性：' groupName];
    end

    function generatePlot(~, ~)
        parameters = readParameters();
        burnIn = round(burnInField.Value);
        requestedPoints = round(pointCountField.Value);
        totalIterations = burnIn + requestedPoints;
        if totalIterations > 2e6
            message = ['暂态点数与绘制点数之和不能超过 2,000,000。' ...
                '请减少其中一个数值。'];
            statusLabel.Text = message;
            uialert(figureHandle, message, '迭代次数过多', 'Icon', 'warning');
            return
        end

        options = struct();
        options.initialPoint = initialXField.Value + 1i * initialYField.Value;
        options.numIterations = totalIterations;
        options.escapeRadius = radiusField.Value;

        generateButton.Enable = 'off';
        saveButton.Enable = 'off';
        statusLabel.Text = '正在计算有限迭代轨道...';
        drawnow;
        progressDialog = uiprogressdlg(figureHandle, ...
            'Title', '计算有限轨道', 'Message', '正在迭代，请稍候...', ...
            'Indeterminate', 'on');

        try
            result = symmetric_icon_finite_orbit(parameters, options);
            result.requestedBurnIn = burnIn;
            result.requestedRecordedPoints = requestedPoints;
            result = selectDisplayPoints(result);
            figureHandle.UserData = result;
            renderResult(result);
            statusLabel.Text = makeStatusText(result);
            saveButton.Enable = 'on';
        catch exception
            figureHandle.UserData = [];
            cla(axesHandle);
            axesHandle.Color = [0 0 0];
            title(axesHandle, '输入参数无效，无法开始迭代', ...
                'Color', [1.0 0.55 0.45]);
            statusLabel.Text = ['计算失败：' exception.message];
            uialert(figureHandle, exception.message, '无法计算有限轨道', ...
                'Icon', 'warning');
        end

        if isvalid(progressDialog)
            delete(progressDialog);
        end
        generateButton.Enable = 'on';
    end

    function result = selectDisplayPoints(result)
        firstRecordedIndex = result.requestedBurnIn + 2;
        if numel(result.points) >= firstRecordedIndex
            indices = firstRecordedIndex:numel(result.points);
            result.displayPoints = result.points(indices);
            result.displayIterations = result.iterations(indices);
            result.usedTransientFallback = false;
        else
            result.displayPoints = result.points;
            result.displayIterations = result.iterations;
            result.usedTransientFallback = true;
        end
        result.recordedAfterBurnIn = numel(result.displayPoints);
    end

    function parameters = readParameters()
        parameters = struct();
        parameters.lambda = lambdaField.Value;
        parameters.alpha = alphaField.Value;
        parameters.beta = betaField.Value;
        parameters.gamma = gammaField.Value;
        parameters.omega = omegaField.Value;
        parameters.n = round(nSpinner.Value);
    end

    function renderResult(result)
        displayPoints = transformPoints(result.displayPoints, result);
        cla(axesHandle);
        colorbar(axesHandle, 'off');
        axesHandle.Color = [0 0 0];

        if strcmp(displayDropDown.Value, '轨道散点（按迭代着色）')
            scatter(axesHandle, real(displayPoints), imag(displayPoints), ...
                pointSizeField.Value, result.displayIterations, 'filled');
            hold(axesHandle, 'on');
            plot(axesHandle, real(displayPoints(1)), imag(displayPoints(1)), ...
                'wo', 'MarkerSize', 8, 'LineWidth', 1.2);
            plot(axesHandle, real(displayPoints(end)), imag(displayPoints(end)), ...
                'wx', 'MarkerSize', 9, 'LineWidth', 1.5);

            if isCompactCoordinates(result)
                theta = linspace(0, 2*pi, 361);
                plot(axesHandle, cos(theta), sin(theta), '--', ...
                    'Color', [0.65 0.65 0.65], 'LineWidth', 0.8);
            end
            hold(axesHandle, 'off');

            setPlotLimits(displayPoints, result);
            colorBar = colorbar(axesHandle);
            colorBar.Label.String = '迭代编号 k';
        else
            densityResult = makeVisitDensity(displayPoints, ...
                round(resolutionField.Value), result);
            imagesc(axesHandle, densityResult.centers, ...
                densityResult.centers, densityResult.imageData);
            axesHandle.YDir = 'normal';
            axis(axesHandle, 'image');
            axis(axesHandle, 'tight');
        end

        axesHandle.XTick = [];
        axesHandle.YTick = [];
        axesHandle.Box = 'off';
        applyColorMap();
        if strcmp(result.stopReason, 'completed')
            titleText = sprintf('%s   n=%d, omega=%g', ...
                result.symmetry, result.parameters.n, result.parameters.omega);
        else
            titleText = sprintf('%s | 得到 %d 个显示点 | %s', ...
                result.symmetry, result.recordedAfterBurnIn, ...
                shortStopLabel(result.stopReason));
        end
        title(axesHandle, titleText, 'Color', [0.12 0.12 0.12], ...
            'Interpreter', 'none');
        drawnow;
    end

    function transformed = transformPoints(points, result)
        if isCompactCoordinates(result)
            radii = abs(points);
            transformed = points ./ (1 + radii);
        else
            transformed = points;
        end
    end

    function compact = isCompactCoordinates(result)
        switch coordinateDropDown.Value
            case '自动（有界时原始，发散时压缩）'
                compact = result.terminatedEarly;
            case '压缩坐标 w=z/(1+|z|)'
                compact = true;
            otherwise
                compact = false;
        end
    end

    function setPlotLimits(points, result)
        axis(axesHandle, 'image');
        if isCompactCoordinates(result)
            xlim(axesHandle, [-1.05 1.05]);
            ylim(axesHandle, [-1.05 1.05]);
        else
            limit = max(abs([real(points); imag(points)]));
            if ~(isfinite(limit) && limit > 0)
                limit = 1;
            end
            limit = 1.05 * limit;
            xlim(axesHandle, [-limit limit]);
            ylim(axesHandle, [-limit limit]);
        end
    end

    function densityResult = makeVisitDensity(points, resolution, result)
        if isCompactCoordinates(result)
            limit = 1.01;
        else
            limit = max(abs([real(points); imag(points)]));
            if ~(isfinite(limit) && limit > 0)
                limit = 1;
            end
            limit = 1.035 * limit;
        end

        edges = linspace(-limit, limit, resolution + 1);
        centers = (edges(1:end-1) + edges(2:end)) / 2;
        density = histcounts2(imag(points), real(points), edges, edges);
        imageData = toneMap(density);
        densityResult = struct('density', density, ...
            'imageData', imageData, 'centers', centers);
    end

    function textValue = makeStatusText(result)
        switch result.stopReason
            case 'completed'
                textValue = sprintf(['完成：丢弃 %d 个暂态点后，使用 %d 个点着色；' ...
                    '最大 |z|=%.5g。该数据与原设计器采用相同的迭代选择。'], ...
                    result.requestedBurnIn, result.recordedAfterBurnIn, ...
                    result.maxObservedRadius);
            case 'escapeRadius'
                if result.usedTransientFallback
                    stageText = '轨道在暂态阶段发散，因此改画从初值开始的有限点';
                else
                    stageText = '轨道在记录阶段发散，已画出暂态之后的有限点';
                end
                textValue = sprintf(['第 %d 次迭代超过安全半径 %.5g；%s，' ...
                    '共 %d 点。%s'], ...
                    result.stopIteration, result.options.escapeRadius, ...
                    stageText, result.recordedAfterBurnIn, ...
                    coordinateStatus(result));
            case 'nonFinite'
                textValue = sprintf(['第 %d 次迭代产生 Inf/NaN；已绘制此前 %d 个' ...
                    '有限点。%s'], result.stopIteration, ...
                    result.recordedAfterBurnIn, coordinateStatus(result));
            case 'initialOutsideRadius'
                textValue = sprintf(['初始点已经超过安全半径 %.5g；' ...
                    '当前只绘制初始点。'], result.options.escapeRadius);
        end
    end

    function textValue = coordinateStatus(result)
        if isCompactCoordinates(result)
            textValue = '当前使用压缩坐标显示。';
        else
            textValue = '当前使用原始坐标显示。';
        end
    end

    function label = shortStopLabel(reason)
        switch reason
            case 'completed'
                label = '达到请求次数';
            case 'escapeRadius'
                label = '超过安全半径';
            case 'nonFinite'
                label = '数值溢出';
            case 'initialOutsideRadius'
                label = '初值超出范围';
        end
    end

    function recolorPlot(~, ~)
        if isempty(figureHandle.UserData)
            return
        end
        applyColorMap();
    end

    function applyColorMap()
        switch colorDropDown.Value
            case '火焰'
                colormap(axesHandle, fireColorMap(256));
            case 'turbo'
                colormap(axesHandle, turbo(256));
            case 'parula'
                colormap(axesHandle, parula(256));
            case '灰度'
                colormap(axesHandle, gray(256));
        end
    end

    function savePlot(~, ~)
        if isempty(figureHandle.UserData)
            return
        end
        [fileName, directory] = uiputfile({'*.png', 'PNG 图像 (*.png)'}, ...
            '导出有限迭代图像', 'symmetric_icon_finite_orbit.png');
        if isequal(fileName, 0)
            return
        end
        outputPath = fullfile(directory, fileName);
        exportgraphics(axesHandle, outputPath, 'Resolution', 300, ...
            'BackgroundColor', [0 0 0]);
        statusLabel.Text = ['已导出：' outputPath];
    end
end

function mapped = toneMap(density)
    mapped = log1p(double(density));
    positive = sort(mapped(mapped > 0));
    if isempty(positive)
        mapped = zeros(size(mapped));
        return
    end
    clipIndex = max(1, round(0.997 * numel(positive)));
    clipValue = positive(clipIndex);
    mapped = min(mapped, clipValue) / clipValue;
end

function map = fireColorMap(count)
    anchors = [0.00 0.00 0.00; ...
               0.04 0.01 0.12; ...
               0.22 0.02 0.38; ...
               0.62 0.04 0.32; ...
               0.95 0.22 0.08; ...
               1.00 0.70 0.05; ...
               1.00 0.98 0.72];
    anchorPositions = linspace(0, 1, size(anchors, 1));
    map = interp1(anchorPositions, anchors, linspace(0, 1, count), 'pchip');
    map = min(max(map, 0), 1);
end
