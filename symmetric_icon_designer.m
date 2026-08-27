function app = symmetric_icon_designer(autoGenerate)
%SYMMETRIC_ICON_DESIGNER Interactive parameter editor for symmetric icons.
%
%   symmetric_icon_designer
%   app = symmetric_icon_designer(false)  % create UI without first render

    if nargin < 1
        autoGenerate = true;
    end

    figureHandle = uifigure('Name', 'Symmetric Icon 参数设计器', ...
        'Position', [80 80 1240 780], 'Color', [0.10 0.10 0.12]);
    mainGrid = uigridlayout(figureHandle, [1 2]);
    mainGrid.ColumnWidth = {350, '1x'};
    mainGrid.RowHeight = {'1x'};
    mainGrid.Padding = [12 12 12 12];
    mainGrid.ColumnSpacing = 12;

    controlPanel = uipanel(mainGrid, 'Title', '参数与计算设置', ...
        'FontWeight', 'bold');
    controlPanel.Layout.Row = 1;
    controlPanel.Layout.Column = 1;
    controlGrid = uigridlayout(controlPanel, [17 2]);
    controlGrid.ColumnWidth = {135, '1x'};
    controlGrid.RowHeight = repmat({'fit'}, 1, 17);
    controlGrid.Padding = [12 10 12 10];
    controlGrid.RowSpacing = 7;

    uilabel(controlGrid, 'Text', '示例参数');
    presetDropDown = uidropdown(controlGrid, ...
        'Items', {'Halloween (D6)', 'Mayan Bracelet (D7)', ...
                  'Clam Triple (Z3)', 'Chaotic Flower (Z5)', ...
                  'Kachina Dolls (D23)', 'French Glass (D9)', '自定义'}, ...
        'Value', 'Halloween (D6)');

    lambdaField = addNumericField('lambda', -2.7);
    alphaField = addNumericField('alpha', 5.0);
    betaField = addNumericField('beta', 1.5);
    gammaField = addNumericField('gamma', 1.0);
    omegaField = addNumericField('omega', 0.0);

    uilabel(controlGrid, 'Text', 'n（对称阶数）');
    nSpinner = uispinner(controlGrid, 'Limits', [2 100], ...
        'Step', 1, 'Value', 6, 'RoundFractionalValues', 'on');

    initialXField = addNumericField('初始点 Re(z0)', 0.01);
    initialYField = addNumericField('初始点 Im(z0)', 0.02);

    uilabel(controlGrid, 'Text', '丢弃暂态点数');
    burnInField = uieditfield(controlGrid, 'numeric', ...
        'Value', 5000, 'Limits', [0 1e7], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '绘制迭代点数');
    pointCountField = uieditfield(controlGrid, 'numeric', ...
        'Value', 350000, 'Limits', [1000 2e7], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '图像分辨率');
    resolutionField = uieditfield(controlGrid, 'numeric', ...
        'Value', 700, 'Limits', [64 3000], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '颜色');
    colorDropDown = uidropdown(controlGrid, ...
        'Items', {'火焰', 'turbo', 'parula', '灰度'}, 'Value', '火焰');

    symmetryLabel = uilabel(controlGrid, ...
        'Text', '映射对称性：D_6', 'FontWeight', 'bold');
    symmetryLabel.Layout.Column = [1 2];

    generateButton = uibutton(controlGrid, 'push', ...
        'Text', '生成图案', 'FontWeight', 'bold', ...
        'BackgroundColor', [0.20 0.55 0.90], ...
        'FontColor', [1 1 1]);
    generateButton.Layout.Column = [1 2];

    saveButton = uibutton(controlGrid, 'push', ...
        'Text', '导出 PNG', 'Enable', 'off');
    saveButton.Layout.Column = [1 2];

    statusLabel = uilabel(controlGrid, ...
        'Text', '修改参数后点击“生成图案”。', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top');
    statusLabel.Layout.Column = [1 2];

    plotPanel = uipanel(mainGrid, 'Title', '访问频率图像', ...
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

    presetDropDown.ValueChangedFcn = @applyPreset;
    omegaField.ValueChangedFcn = @parameterChanged;
    nSpinner.ValueChangedFcn = @parameterChanged;
    lambdaField.ValueChangedFcn = @parameterChanged;
    alphaField.ValueChangedFcn = @parameterChanged;
    betaField.ValueChangedFcn = @parameterChanged;
    gammaField.ValueChangedFcn = @parameterChanged;
    initialXField.ValueChangedFcn = @parameterChanged;
    initialYField.ValueChangedFcn = @parameterChanged;
    generateButton.ButtonPushedFcn = @generateImage;
    saveButton.ButtonPushedFcn = @saveImage;
    colorDropDown.ValueChangedFcn = @recolorImage;

    app = struct();
    app.Figure = figureHandle;
    app.Axes = axesHandle;
    app.GenerateButton = generateButton;
    app.SaveButton = saveButton;

    if autoGenerate
        drawnow;
        generateImage([], []);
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
        statusLabel.Text = '参数已修改，点击“生成图案”更新右侧图像。';
    end

    function applyPreset(~, ~)
        if strcmp(presetDropDown.Value, '自定义')
            return
        end

        switch presetDropDown.Value
            case 'Halloween (D6)'
                values = [-2.7, 5.0, 1.5, 1.0, 0.0, 6];
            case 'Mayan Bracelet (D7)'
                values = [-2.08, 1.0, -0.1, 0.167, 0.0, 7];
            case 'Clam Triple (Z3)'
                values = [1.56, -1.0, 0.1, -0.82, 0.12, 3];
            case 'Chaotic Flower (Z5)'
                values = [-2.5, 5.0, -1.9, 1.0, 0.188, 5];
            case 'Kachina Dolls (D23)'
                values = [2.409, -2.5, 0.0, 0.9, 0.0, 23];
            case 'French Glass (D9)'
                values = [-2.05, 3.0, -16.79, 1.0, 0.0, 9];
        end

        lambdaField.Value = values(1);
        alphaField.Value = values(2);
        betaField.Value = values(3);
        gammaField.Value = values(4);
        omegaField.Value = values(5);
        nSpinner.Value = values(6);
        updateSymmetryLabel();
        statusLabel.Text = '示例参数已载入，点击“生成图案”。';
    end

    function updateSymmetryLabel()
        if omegaField.Value == 0
            groupName = sprintf('D_%d（旋转 + 反射）', round(nSpinner.Value));
        else
            groupName = sprintf('Z_%d（仅旋转）', round(nSpinner.Value));
        end
        symmetryLabel.Text = ['映射对称性：' groupName];
    end

    function generateImage(~, ~)
        parameters = readParameters();
        options = struct();
        options.initialPoint = initialXField.Value + 1i * initialYField.Value;
        options.numPoints = round(pointCountField.Value);
        options.burnIn = round(burnInField.Value);
        options.resolution = round(resolutionField.Value);

        generateButton.Enable = 'off';
        saveButton.Enable = 'off';
        statusLabel.Text = '正在迭代并统计像素访问频率...';
        drawnow;
        progressDialog = uiprogressdlg(figureHandle, ...
            'Title', '生成对称图案', 'Message', '正在计算，请稍候...', ...
            'Indeterminate', 'on');

        try
            result = symmetric_icon_density(parameters, options);
            figureHandle.UserData = result;
            renderResult(result);
            statusLabel.Text = sprintf( ...
                '完成：%s，访问 %d 个像素，单像素最高 %d 次。', ...
                result.symmetry, result.occupiedPixels, result.maxPixelHits);
            saveButton.Enable = 'on';
        catch exception
            figureHandle.UserData = [];
            cla(axesHandle);
            axesHandle.Color = [0 0 0];
            title(axesHandle, '当前参数没有产生可绘制的有界轨道', ...
                'Color', [1.0 0.55 0.45]);
            statusLabel.Text = '生成失败：轨道可能发散或退化。';
            uialert(figureHandle, exception.message, '无法生成图案', ...
                'Icon', 'warning');
        end

        if isvalid(progressDialog)
            delete(progressDialog);
        end
        generateButton.Enable = 'on';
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
        cla(axesHandle);
        imagesc(axesHandle, result.centers, result.centers, result.imageData);
        axesHandle.YDir = 'normal';
        axesHandle.XTick = [];
        axesHandle.YTick = [];
        axesHandle.Color = [0 0 0];
        axis(axesHandle, 'image');
        axis(axesHandle, 'tight');
        applyColorMap();
        title(axesHandle, sprintf('%s   n=%d, omega=%g', ...
            result.symmetry, result.parameters.n, result.parameters.omega), ...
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
            '导出对称图案', 'symmetric_icon.png');
        if isequal(fileName, 0)
            return
        end
        outputPath = fullfile(directory, fileName);
        exportgraphics(axesHandle, outputPath, 'Resolution', 300, ...
            'BackgroundColor', [0 0 0]);
        statusLabel.Text = ['已导出：' outputPath];
    end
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
