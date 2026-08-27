function app = symmetry_quilt_designer(autoGenerate)
%SYMMETRY_QUILT_DESIGNER Interactive square/hexagonal chaos-quilt editor.
%
%   symmetry_quilt_designer
%   app = symmetry_quilt_designer(false)  % create UI without first render

    if nargin < 1
        autoGenerate = true;
    end

    figureHandle = uifigure('Name', 'Symmetry Quilts 参数设计器', ...
        'Position', [55 45 1370 850], 'Color', [0.10 0.10 0.12]);
    mainGrid = uigridlayout(figureHandle, [1 2]);
    mainGrid.ColumnWidth = {385, '1x'};
    mainGrid.RowHeight = {'1x'};
    mainGrid.Padding = [12 12 12 12];
    mainGrid.ColumnSpacing = 12;

    controlPanel = uipanel(mainGrid, 'Title', '晶格、参数与计算设置', ...
        'FontWeight', 'bold');
    controlPanel.Layout.Row = 1;
    controlPanel.Layout.Column = 1;
    controlGrid = uigridlayout(controlPanel, [21 2]);
    controlGrid.ColumnWidth = {145, '1x'};
    controlGrid.RowHeight = [repmat({'fit'}, 1, 17), ...
        {48, 'fit', 'fit', 56}];
    controlGrid.Padding = [12 9 12 9];
    controlGrid.RowSpacing = 5;

    uilabel(controlGrid, 'Text', '晶格类型');
    latticeDropDown = uidropdown(controlGrid, ...
        'Items', {'正方形晶格', '六角晶格'}, 'Value', '正方形晶格');

    uilabel(controlGrid, 'Text', '书中示例参数');
    presetDropDown = uidropdown(controlGrid, 'Items', {'正在载入...'});

    lambdaField = addNumericField('lambda', -0.59);
    alphaField = addNumericField('alpha', 0.2);
    betaField = addNumericField('beta', 0.1);
    gammaField = addNumericField('gamma', -0.33);
    omegaField = addNumericField('omega（手性）', 0);

    uilabel(controlGrid, 'Text', 'm（整数 × 单位根）');
    mEditorGrid = uigridlayout(controlGrid, [1 2]);
    mEditorGrid.ColumnWidth = {'1x', 105};
    mEditorGrid.Padding = [0 0 0 0];
    mEditorGrid.ColumnSpacing = 5;
    mSpinner = uispinner(mEditorGrid, 'Limits', [-20 20], ...
        'Step', 1, 'Value', 2, 'RoundFractionalValues', 'on');
    mRootDropDown = uidropdown(mEditorGrid, ...
        'Items', {'1', 'exp(i*pi/3)', 'exp(2i*pi/3)'}, 'Value', '1');

    uilabel(controlGrid, 'Text', '平移 v');
    shiftDropDown = uidropdown(controlGrid, ...
        'Items', {'(0,0)', '(0.5,0.5)'}, 'Value', '(0,0)');

    initialUField = addNumericField('初始晶格坐标 u0', 0.173);
    initialVField = addNumericField('初始晶格坐标 v0', 0.419);

    uilabel(controlGrid, 'Text', '丢弃暂态点数');
    burnInField = uieditfield(controlGrid, 'numeric', ...
        'Value', 5000, 'Limits', [0 1e7], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '绘制迭代点数');
    pointCountField = uieditfield(controlGrid, 'numeric', ...
        'Value', 350000, 'Limits', [1000 2e7], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '单元分辨率');
    resolutionField = uieditfield(controlGrid, 'numeric', ...
        'Value', 500, 'Limits', [64 2500], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '铺砌数量');
    tilesSpinner = uispinner(controlGrid, 'Limits', [1 8], ...
        'Step', 1, 'Value', 3, 'RoundFractionalValues', 'on');

    uilabel(controlGrid, 'Text', '颜色');
    colorDropDown = uidropdown(controlGrid, ...
        'Items', {'火焰', '海洋', 'turbo', 'parula', '灰度'}, ...
        'Value', '火焰');

    symmetryLabel = uilabel(controlGrid, ...
        'Text', '映射对称性：D4（旋转 + 反射）', 'FontWeight', 'bold');
    symmetryLabel.Layout.Column = [1 2];

    formulaLabel = uilabel(controlGrid, 'Text', '', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top', ...
        'FontColor', [0.28 0.28 0.28]);
    formulaLabel.Layout.Column = [1 2];

    generateButton = uibutton(controlGrid, 'push', ...
        'Text', '生成 Quilt 图案', 'FontWeight', 'bold', ...
        'BackgroundColor', [0.20 0.55 0.90], 'FontColor', [1 1 1]);
    generateButton.Layout.Column = [1 2];

    saveButton = uibutton(controlGrid, 'push', ...
        'Text', '导出 PNG', 'Enable', 'off');
    saveButton.Layout.Column = [1 2];

    statusLabel = uilabel(controlGrid, ...
        'Text', '选择预设或输入参数，然后点击“生成 Quilt 图案”。', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top');
    statusLabel.Layout.Column = [1 2];

    plotPanel = uipanel(mainGrid, 'Title', 'Quilt 访问频率图像', ...
        'FontWeight', 'bold');
    plotPanel.Layout.Row = 1;
    plotPanel.Layout.Column = 2;
    plotGrid = uigridlayout(plotPanel, [1 1]);
    plotGrid.Padding = [5 5 5 5];
    axesHandle = uiaxes(plotGrid, 'Color', [0 0 0]);
    axesHandle.XTick = [];
    axesHandle.YTick = [];
    axesHandle.Box = 'off';
    title(axesHandle, '等待生成', 'Color', [0.12 0.12 0.12]);

    currentPresets = squarePresets();

    latticeDropDown.ValueChangedFcn = @configureLattice;
    presetDropDown.ValueChangedFcn = @applyPreset;
    lambdaField.ValueChangedFcn = @parameterChanged;
    alphaField.ValueChangedFcn = @parameterChanged;
    betaField.ValueChangedFcn = @parameterChanged;
    gammaField.ValueChangedFcn = @parameterChanged;
    omegaField.ValueChangedFcn = @parameterChanged;
    mSpinner.ValueChangedFcn = @parameterChanged;
    mRootDropDown.ValueChangedFcn = @parameterChanged;
    shiftDropDown.ValueChangedFcn = @parameterChanged;
    initialUField.ValueChangedFcn = @parameterChanged;
    initialVField.ValueChangedFcn = @parameterChanged;
    generateButton.ButtonPushedFcn = @generateImage;
    saveButton.ButtonPushedFcn = @saveImage;
    colorDropDown.ValueChangedFcn = @recolorImage;

    app = struct();
    app.Figure = figureHandle;
    app.Axes = axesHandle;
    app.LatticeDropDown = latticeDropDown;
    app.PresetDropDown = presetDropDown;
    app.GenerateButton = generateButton;
    app.SaveButton = saveButton;
    app.ParameterFields = struct('lambda', lambdaField, 'alpha', alphaField, ...
        'beta', betaField, 'gamma', gammaField, 'omega', omegaField, ...
        'm', mSpinner, 'mRoot', mRootDropDown, 'shift', shiftDropDown, 'initialU', initialUField, ...
        'initialV', initialVField);

    configureLattice([], []);
    if autoGenerate
        drawnow;
        generateImage([], []);
    end

    function field = addNumericField(labelText, defaultValue)
        uilabel(controlGrid, 'Text', labelText);
        field = uieditfield(controlGrid, 'numeric', ...
            'Value', defaultValue, 'ValueDisplayFormat', '%.8g');
    end

    function configureLattice(~, ~)
        if strcmp(latticeDropDown.Value, '正方形晶格')
            currentPresets = squarePresets();
            shiftDropDown.Enable = 'on';
            mRootDropDown.Value = '1';
            mRootDropDown.Enable = 'off';
            formulaLabel.Text = ['正方形：X(k+1)=f(X(k)) mod 1；' ...
                'omega 使用旋转后的基频项，0 为 D4，非零为 Z4。'];
        else
            currentPresets = hexagonalPresets();
            shiftDropDown.Enable = 'off';
            mRootDropDown.Enable = 'on';
            formulaLabel.Text = ['六角形：先在平面计算群轨道 Fourier 项，' ...
                '再回卷到六角基本单元；0 为 D6，非零为 Z6。'];
        end

        itemNames = {currentPresets.label};
        presetDropDown.Items = [itemNames, {'自定义'}];
        presetDropDown.Value = itemNames{1};
        applyPreset([], []);
        figureHandle.UserData = [];
        saveButton.Enable = 'off';
    end

    function applyPreset(~, ~)
        if strcmp(presetDropDown.Value, '自定义')
            return
        end
        index = find(strcmp({currentPresets.label}, presetDropDown.Value), 1);
        p = currentPresets(index);
        lambdaField.Value = p.lambda;
        alphaField.Value = p.alpha;
        betaField.Value = p.beta;
        gammaField.Value = p.gamma;
        omegaField.Value = p.omega;
        [mCoefficient, mRootName] = decomposeHexMultiplier(p.m);
        mSpinner.Value = mCoefficient;
        mRootDropDown.Value = mRootName;
        if isequal(p.shift, [0.5;0.5])
            shiftDropDown.Value = '(0.5,0.5)';
        else
            shiftDropDown.Value = '(0,0)';
        end
        updateSymmetryLabel();
        statusLabel.Text = '示例参数已载入，点击“生成 Quilt 图案”。';
    end

    function parameterChanged(~, ~)
        if ~strcmp(presetDropDown.Value, '自定义')
            presetDropDown.Value = '自定义';
        end
        updateSymmetryLabel();
        statusLabel.Text = '参数已修改，点击“生成 Quilt 图案”更新右侧图像。';
    end

    function updateSymmetryLabel()
        if strcmp(latticeDropDown.Value, '正方形晶格')
            if omegaField.Value == 0
                description = 'D4（四重旋转 + 反射）';
            else
                description = 'Z4（四重旋转，无反射）';
            end
        else
            if omegaField.Value == 0 && isreal(readMValue())
                description = 'D6（六重旋转 + 反射）';
            else
                description = 'Z6（六重旋转，无反射）';
            end
        end
        symmetryLabel.Text = ['映射对称性：' description];
    end

    function generateImage(~, ~)
        [latticeType, parameters, options] = readInputs();
        generateButton.Enable = 'off';
        saveButton.Enable = 'off';
        statusLabel.Text = '正在迭代环面映射并统计像素访问频率...';
        drawnow;
        progressDialog = uiprogressdlg(figureHandle, ...
            'Title', '生成 Symmetry Quilt', ...
            'Message', '正在计算，请稍候...', 'Indeterminate', 'on');

        try
            result = symmetry_quilt_density(latticeType, parameters, options);
            figureHandle.UserData = result;
            renderResult(result);
            statusLabel.Text = sprintf( ...
                '完成：%s，单元访问 %d 个像素，单像素最高 %d 次。', ...
                result.symmetry, result.occupiedPixels, result.maxPixelHits);
            saveButton.Enable = 'on';
        catch exception
            figureHandle.UserData = [];
            cla(axesHandle);
            axesHandle.Color = [0 0 0];
            title(axesHandle, '当前参数没有产生可绘制的访问密度', ...
                'Color', [0.65 0.10 0.08]);
            statusLabel.Text = '生成失败，请检查参数设置。';
            uialert(figureHandle, exception.message, '无法生成 Quilt', ...
                'Icon', 'warning');
        end

        if isvalid(progressDialog)
            delete(progressDialog);
        end
        generateButton.Enable = 'on';
    end

    function [latticeType, parameters, options] = readInputs()
        if strcmp(latticeDropDown.Value, '正方形晶格')
            latticeType = 'square';
        else
            latticeType = 'hexagonal';
        end

        parameters = struct();
        parameters.lambda = lambdaField.Value;
        parameters.alpha = alphaField.Value;
        parameters.beta = betaField.Value;
        parameters.gamma = gammaField.Value;
        parameters.omega = omegaField.Value;
        parameters.m = readMValue();
        if strcmp(shiftDropDown.Value, '(0.5,0.5)')
            parameters.shift = [0.5;0.5];
        else
            parameters.shift = [0;0];
        end

        options = struct();
        options.initialPoint = [initialUField.Value; initialVField.Value];
        options.numPoints = round(pointCountField.Value);
        options.burnIn = round(burnInField.Value);
        options.resolution = round(resolutionField.Value);
        options.tiles = round(tilesSpinner.Value);
    end

    function value = readMValue()
        coefficient = round(mSpinner.Value);
        switch mRootDropDown.Value
            case '1'
                root = 1;
            case 'exp(i*pi/3)'
                root = exp(1i*pi/3);
            case 'exp(2i*pi/3)'
                root = exp(2i*pi/3);
        end
        value = coefficient * root;
    end

    function renderResult(result)
        cla(axesHandle);
        if strcmp(result.latticeType, 'square')
            imagesc(axesHandle, [0 result.options.tiles], ...
                [0 result.options.tiles], result.imageData);
        else
            [U, V] = meshgrid(result.centers, result.centers);
            X = U + 0.5 * V;
            Y = (sqrt(3)/2) * V;
            surface(axesHandle, X, Y, zeros(size(X)), result.imageData, ...
                'EdgeColor', 'none', 'FaceColor', 'texturemap');
            view(axesHandle, 2);
        end
        axesHandle.YDir = 'normal';
        axesHandle.XTick = [];
        axesHandle.YTick = [];
        axesHandle.Color = [0 0 0];
        axis(axesHandle, 'image');
        axis(axesHandle, 'tight');
        applyColorMap();
        title(axesHandle, sprintf('%s   lambda=%g, alpha=%g, beta=%g, gamma=%g, omega=%g, m=%d', ...
            result.symmetry, result.parameters.lambda, result.parameters.alpha, ...
            result.parameters.beta, result.parameters.gamma, ...
            result.parameters.omega, result.parameters.m), ...
            'Color', [0.12 0.12 0.12], 'Interpreter', 'none');
        drawnow;
    end

    function recolorImage(~, ~)
        if isempty(figureHandle.UserData)
            return
        end
        applyColorMap();
    end

    function applyColorMap()
        switch colorDropDown.Value
            case '火焰'
                colormap(axesHandle, fireColorMap(256));
            case '海洋'
                colormap(axesHandle, oceanColorMap(256));
            case 'turbo'
                colormap(axesHandle, turbo(256));
            case 'parula'
                colormap(axesHandle, parula(256));
            case '灰度'
                colormap(axesHandle, gray(256));
        end
    end

    function saveImage(~, ~)
        if isempty(figureHandle.UserData)
            return
        end
        [fileName, directory] = uiputfile({'*.png', 'PNG 图像 (*.png)'}, ...
            '导出 Symmetry Quilt', 'symmetry_quilt.png');
        if isequal(fileName, 0)
            return
        end
        outputPath = fullfile(directory, fileName);
        exportgraphics(axesHandle, outputPath, 'Resolution', 300, ...
            'BackgroundColor', [0 0 0]);
        statusLabel.Text = ['已导出：' outputPath];
    end
end

function presets = squarePresets()
    presets = struct('label', {}, 'lambda', {}, 'alpha', {}, 'beta', {}, ...
        'gamma', {}, 'omega', {}, 'shift', {}, 'm', {});
    presets(end+1) = makePreset('Figure 2.6 - Emerald Mosaic', -0.59, 0.2, 0.1, -0.33, 0, [0;0], 2);
    presets(end+1) = makePreset('Figure 2.12 - Sugar and Spice', -0.59, 0.2, 0.1, -0.27, 0, [0.5;0.5], 0);
    presets(end+1) = makePreset('Figure 3.20 - Sicilian Tile', -0.2, -0.1, 0.1, -0.25, 0, [0;0], 0);
    presets(end+1) = makePreset('Figure 3.22 - Roses', 0.25, -0.3, 0.2, 0.3, 0, [0;0], 1);
    presets(end+1) = makePreset('Figure 3.23 - Wagonwheels', -0.28, 0.25, 0.05, -0.24, 0, [0;0], -1);
    presets(end+1) = makePreset('Figure 3.26 - Victorian Tiles', -0.12, -0.36, 0.18, -0.14, 0, [0.5;0.5], 1);
    presets(end+1) = makePreset('Figure 3.27 - Mosque', 0.1, 0.2, 0.1, 0.39, 0, [0;0], -1);
    presets(end+1) = makePreset('Figure 3.28 - Brown Tiles', -0.589, 0.2, 0.04, -0.2, 0, [0.5;0.5], 0);
    presets(end+1) = makePreset('Figure 3.29 - Cathedral Attractor', -0.28, 0.08, 0.45, 0.05, 0, [0.5;0.5], 0);
    presets(end+1) = makePreset('Figure 6.1 - Gyroscopes', -0.59, 0.2, 0.2, 0.3, 0, [0;0], 2);
    presets(end+1) = makePreset('Figure 6.2 - Cats Eyes', -0.28, 0.25, 0.05, -0.24, 0, [0.5;0.5], -1);
    presets(end+1) = makePreset('Figure 6.3 - Flowers with Ribbons', -0.11, -0.26, 0.19, -0.059, 0.07, [0.5;0.5], 2);
end

function presets = hexagonalPresets()
    presets = struct('label', {}, 'lambda', {}, 'alpha', {}, 'beta', {}, ...
        'gamma', {}, 'omega', {}, 'shift', {}, 'm', {});
    presets(end+1) = makePreset('Figure 6.4 - Sundial Mosaic', 0.02, -0.1, 0.14, 0.052, 0, [0;0], 0);
    presets(end+1) = makePreset('Figure 2.9 - Dutch Quilt', 0.1, -0.076, -0.6, 0.1, 0, [0;0], 0);
    presets(end+1) = makePreset('Figure 2.13 - Crown of Thorns', 0.2, 0.04, 0.1, 0.1, 0, [0;0], 1);
    presets(end+1) = makePreset('Figure 3.32 - Hexagonal Design', -0.105, -0.15, 0.06, -0.03, 0, [0;0], 0);
    presets(end+1) = makePreset('Figure 6.5 - Fractured Symmetry', 0.02, -0.1, 0.14, 0.052, 0.04, [0;0], 0);
    presets(end+1) = makePreset('Figure C.8 - Hex Nuts', 0.02, -0.1, 0.14, 0.052, 0, [0;0], exp(1i*pi/3));
    presets(end+1) = makePreset('Figure C.9 - Marching Troupe', 0.1, -0.076, -0.06, 0.1, 0.101, [0;0], 0);
end

function [coefficient, rootName] = decomposeHexMultiplier(value)
    roots = [1, exp(1i*pi/3), exp(2i*pi/3)];
    names = {'1', 'exp(i*pi/3)', 'exp(2i*pi/3)'};
    for k = 1:numel(roots)
        candidate = value / roots(k);
        if abs(imag(candidate)) < 1e-10 && ...
                abs(real(candidate) - round(real(candidate))) < 1e-10
            coefficient = round(real(candidate));
            rootName = names{k};
            return
        end
    end
    error('symmetry_quilt_designer:InvalidHexMultiplier', ...
        'm is not an integer multiple of a supported sixth root of unity.');
end

function p = makePreset(label, lambda, alpha, beta, gamma, omega, shift, m)
    p = struct('label', label, 'lambda', lambda, 'alpha', alpha, ...
        'beta', beta, 'gamma', gamma, 'omega', omega, ...
        'shift', shift, 'm', m);
end

function map = fireColorMap(count)
    anchors = [0.00 0.00 0.00; 0.04 0.01 0.12; 0.22 0.02 0.38; ...
               0.62 0.04 0.32; 0.95 0.22 0.08; 1.00 0.70 0.05; ...
               1.00 0.98 0.72];
    positions = linspace(0, 1, size(anchors, 1));
    map = interp1(positions, anchors, linspace(0, 1, count), 'pchip');
    map = min(max(map, 0), 1);
end

function map = oceanColorMap(count)
    anchors = [0.00 0.00 0.00; 0.01 0.05 0.18; 0.00 0.22 0.45; ...
               0.00 0.60 0.72; 0.40 0.92 0.88; 0.94 1.00 0.88];
    positions = linspace(0, 1, size(anchors, 1));
    map = interp1(positions, anchors, linspace(0, 1, count), 'pchip');
    map = min(max(map, 0), 1);
end
