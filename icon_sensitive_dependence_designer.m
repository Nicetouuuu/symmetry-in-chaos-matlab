function app = icon_sensitive_dependence_designer(autoGenerate)
%ICON_SENSITIVE_DEPENDENCE_DESIGNER Animate separation of nearby icon orbits.
%
%   icon_sensitive_dependence_designer
%   app = icon_sensitive_dependence_designer(false)

    if nargin < 1
        autoGenerate = true;
    end

    figureHandle = uifigure('Name', 'Symmetry Icon 初值敏感性实验', ...
        'Position', [35 30 1500 920], 'Color', [0.10 0.10 0.12]);
    mainGrid = uigridlayout(figureHandle, [1 2]);
    mainGrid.ColumnWidth = {390, '1x'};
    mainGrid.RowHeight = {'1x'};
    mainGrid.Padding = [12 12 12 12];
    mainGrid.ColumnSpacing = 12;

    controlPanel = uipanel(mainGrid, 'Title', '映射、近点与动画设置', ...
        'FontWeight', 'bold');
    controlPanel.Layout.Row = 1;
    controlPanel.Layout.Column = 1;
    controlGrid = uigridlayout(controlPanel, [24 2]);
    controlGrid.ColumnWidth = {150, '1x'};
    rowHeights = repmat({'fit'}, 1, 24);
    rowHeights{12} = 40;
    rowHeights{24} = 60;
    controlGrid.RowHeight = rowHeights;
    controlGrid.Padding = [12 9 12 9];
    controlGrid.RowSpacing = 5;

    currentPresets = iconPresets();
    uilabel(controlGrid, 'Text', '示例参数');
    presetDropDown = uidropdown(controlGrid, ...
        'Items', [{currentPresets.label}, {'自定义'}], ...
        'Value', currentPresets(1).label);

    lambdaField = addNumericField('lambda', -2.7);
    alphaField = addNumericField('alpha', 5.0);
    betaField = addNumericField('beta', 1.5);
    gammaField = addNumericField('gamma', 1.0);
    omegaField = addNumericField('omega', 0.0);

    uilabel(controlGrid, 'Text', 'n（对称阶数）');
    nSpinner = uispinner(controlGrid, 'Limits', [2 100], ...
        'Step', 1, 'Value', 6, 'RoundFractionalValues', 'on');

    z1RealField = addPreciseField('z1 实部', -0.2663785920993562);
    z1ImagField = addPreciseField('z1 虚部', 0.1539823295034087);

    uilabel(controlGrid, 'Text', '初始距离 |z2-z1|');
    separationField = uieditfield(controlGrid, 'numeric', ...
        'Value', 1e-9, 'Limits', [1e-15 1], ...
        'ValueDisplayFormat', '%.6g');

    uilabel(controlGrid, 'Text', '扰动方向（度）');
    directionField = uieditfield(controlGrid, 'numeric', ...
        'Value', 0.37*180/pi, 'Limits', [-360 360], ...
        'ValueDisplayFormat', '%.6g');

    z2Label = uilabel(controlGrid, 'Text', '', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top', ...
        'FontColor', [0.25 0.25 0.25]);
    z2Label.Layout.Column = [1 2];

    attractorPointButton = uibutton(controlGrid, 'push', ...
        'Text', '从当前吸引子重新选取 z1');
    attractorPointButton.Layout.Column = [1 2];

    uilabel(controlGrid, 'Text', '演示迭代次数');
    iterationSpinner = uispinner(controlGrid, 'Limits', [1 2000], ...
        'Step', 1, 'Value', 80, 'RoundFractionalValues', 'on');

    uilabel(controlGrid, 'Text', '每帧停顿（秒）');
    frameDelayField = uieditfield(controlGrid, 'numeric', ...
        'Value', 0.04, 'Limits', [0 2], 'ValueDisplayFormat', '%.3g');

    uilabel(controlGrid, 'Text', '背景暂态点数');
    burnInField = uieditfield(controlGrid, 'numeric', ...
        'Value', 5000, 'Limits', [0 1e7], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '背景绘制点数');
    backgroundPointsField = uieditfield(controlGrid, 'numeric', ...
        'Value', 250000, 'Limits', [1000 2e7], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    uilabel(controlGrid, 'Text', '背景分辨率');
    resolutionField = uieditfield(controlGrid, 'numeric', ...
        'Value', 600, 'Limits', [64 2500], 'RoundFractionalValues', 'on', ...
        'ValueDisplayFormat', '%.0f');

    symmetryLabel = uilabel(controlGrid, ...
        'Text', '映射对称性：D_6（旋转 + 反射）', 'FontWeight', 'bold');
    symmetryLabel.Layout.Column = [1 2];

    startButton = uibutton(controlGrid, 'push', ...
        'Text', '生成背景并开始演示', 'FontWeight', 'bold', ...
        'BackgroundColor', [0.20 0.55 0.90], 'FontColor', [1 1 1]);
    startButton.Layout.Column = [1 2];

    replayButton = uibutton(controlGrid, 'push', ...
        'Text', '重新播放', 'Enable', 'off');
    stopButton = uibutton(controlGrid, 'push', ...
        'Text', '停止', 'Enable', 'off');

    uilabel(controlGrid, 'Text', '查看第 k 次迭代');
    iterationSelector = uispinner(controlGrid, 'Limits', [0 80], ...
        'Step', 1, 'Value', 0, 'Enable', 'off', ...
        'RoundFractionalValues', 'on');

    exportButton = uibutton(controlGrid, 'push', ...
        'Text', '导出当前界面 PNG', 'Enable', 'off');
    exportButton.Layout.Column = [1 2];

    statusLabel = uilabel(controlGrid, ...
        'Text', '生成后可用“查看第 k 次迭代”逐次检查 F^k(z1) 与 F^k(z2)。', ...
        'WordWrap', 'on', 'VerticalAlignment', 'top');
    statusLabel.Layout.Column = [1 2];

    displayPanel = uipanel(mainGrid, 'Title', '双轨道与分离距离', ...
        'FontWeight', 'bold');
    displayPanel.Layout.Row = 1;
    displayPanel.Layout.Column = 2;
    displayGrid = uigridlayout(displayPanel, [2 1]);
    displayGrid.RowHeight = {500, '1x'};
    displayGrid.Padding = [6 6 6 6];
    displayGrid.RowSpacing = 7;

    iconAxes = uiaxes(displayGrid, 'Color', [0 0 0]);
    iconAxes.Layout.Row = 1;
    iconAxes.Layout.Column = 1;
    iconAxes.XTick = [];
    iconAxes.YTick = [];
    title(iconAxes, '等待生成', 'Color', [0.12 0.12 0.12]);

    distanceAxes = uiaxes(displayGrid, 'Color', [0.97 0.97 0.97]);
    distanceAxes.Layout.Row = 2;
    distanceAxes.Layout.Column = 1;
    distanceAxes.FontSize = 10;
    xlabel(distanceAxes, '迭代次数 k');
    ylabel(distanceAxes, '|F^k(z_2)-F^k(z_1)|');
    grid(distanceAxes, 'on');
    title(distanceAxes, '两点距离（半对数坐标）');

    state = emptyState();
    figureHandle.UserData = state;

    presetDropDown.ValueChangedFcn = @applyPreset;
    lambdaField.ValueChangedFcn = @parameterChanged;
    alphaField.ValueChangedFcn = @parameterChanged;
    betaField.ValueChangedFcn = @parameterChanged;
    gammaField.ValueChangedFcn = @parameterChanged;
    omegaField.ValueChangedFcn = @parameterChanged;
    nSpinner.ValueChangedFcn = @parameterChanged;
    z1RealField.ValueChangedFcn = @pointChanged;
    z1ImagField.ValueChangedFcn = @pointChanged;
    separationField.ValueChangedFcn = @pointChanged;
    directionField.ValueChangedFcn = @pointChanged;
    attractorPointButton.ButtonPushedFcn = @chooseAttractorPoint;
    startButton.ButtonPushedFcn = @generateExperiment;
    replayButton.ButtonPushedFcn = @replayAnimation;
    stopButton.ButtonPushedFcn = @stopAnimation;
    exportButton.ButtonPushedFcn = @exportSnapshot;
    iterationSelector.ValueChangedFcn = @selectorChanged;

    app = struct();
    app.Figure = figureHandle;
    app.IconAxes = iconAxes;
    app.DistanceAxes = distanceAxes;
    app.PresetDropDown = presetDropDown;
    app.StartButton = startButton;
    app.ReplayButton = replayButton;
    app.StopButton = stopButton;
    app.IterationSelector = iterationSelector;
    app.ParameterFields = struct('lambda', lambdaField, 'alpha', alphaField, ...
        'beta', betaField, 'gamma', gammaField, 'omega', omegaField, ...
        'n', nSpinner, 'z1Real', z1RealField, 'z1Imag', z1ImagField, ...
        'separation', separationField, 'direction', directionField, ...
        'iterations', iterationSpinner, 'frameDelay', frameDelayField);

    updateZ2Label();
    if autoGenerate
        drawnow;
        generateExperiment([], []);
    end

    function field = addNumericField(labelText, defaultValue)
        uilabel(controlGrid, 'Text', labelText);
        field = uieditfield(controlGrid, 'numeric', ...
            'Value', defaultValue, 'ValueDisplayFormat', '%.8g');
    end

    function field = addPreciseField(labelText, defaultValue)
        uilabel(controlGrid, 'Text', labelText);
        field = uieditfield(controlGrid, 'numeric', ...
            'Value', defaultValue, 'ValueDisplayFormat', '%.15g');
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
        nSpinner.Value = p.n;
        updateSymmetryLabel();
        chooseAttractorPoint([], []);
        statusLabel.Text = '示例参数与吸引子上的 z1 已载入，点击开始演示。';
    end

    function parameterChanged(~, ~)
        if ~strcmp(presetDropDown.Value, '自定义')
            presetDropDown.Value = '自定义';
        end
        updateSymmetryLabel();
        statusLabel.Text = '映射参数已修改；建议先点击“从当前吸引子重新选取 z1”。';
    end

    function pointChanged(~, ~)
        updateZ2Label();
        statusLabel.Text = '近点设置已修改，点击开始演示。';
    end

    function updateSymmetryLabel()
        if omegaField.Value == 0
            description = sprintf('D_%d（旋转 + 反射）', round(nSpinner.Value));
        else
            description = sprintf('Z_%d（仅旋转）', round(nSpinner.Value));
        end
        symmetryLabel.Text = ['映射对称性：' description];
    end

    function updateZ2Label()
        z1 = z1RealField.Value + 1i*z1ImagField.Value;
        z2 = z1 + separationField.Value*exp(1i*pi*directionField.Value/180);
        z2Label.Text = sprintf('计算得到 z2 = %.14g %+.14gi', real(z2), imag(z2));
    end

    function chooseAttractorPoint(~, ~)
        p = readParameters();
        z = 0.01 + 0.02i;
        try
            for k = 1:round(burnInField.Value)
                z = iconStep(z, p);
                if ~(isfinite(real(z)) && isfinite(imag(z)) && abs(z) <= 1e6)
                    error('轨道在第 %d 次预热迭代时发散。', k);
                end
            end
            z1RealField.Value = real(z);
            z1ImagField.Value = imag(z);
            updateZ2Label();
            statusLabel.Text = sprintf('已从吸引子选取 z1 = %.8g %+.8gi。', ...
                real(z), imag(z));
        catch exception
            uialert(figureHandle, exception.message, '无法选取吸引子点', ...
                'Icon', 'warning');
        end
    end

    function generateExperiment(~, ~)
        p = readParameters();
        z1 = z1RealField.Value + 1i*z1ImagField.Value;
        numIterations = round(iterationSpinner.Value);
        backgroundOptions = struct();
        backgroundOptions.initialPoint = 0.01 + 0.02i;
        backgroundOptions.numPoints = round(backgroundPointsField.Value);
        backgroundOptions.burnIn = round(burnInField.Value);
        backgroundOptions.resolution = round(resolutionField.Value);

        setBusy(true);
        statusLabel.Text = '正在生成吸引子背景并计算两条轨道...';
        drawnow;
        progressDialog = uiprogressdlg(figureHandle, ...
            'Title', '初值敏感性实验', 'Message', '正在计算，请稍候...', ...
            'Indeterminate', 'on');

        try
            trajectory = icon_sensitive_trajectory(p, z1, ...
                separationField.Value, directionField.Value, numIterations);
            background = symmetric_icon_density(p, backgroundOptions);
            viewLimit = max([background.coordinateLimit; ...
                1.05*abs(real(trajectory.orbit1)); ...
                1.05*abs(imag(trajectory.orbit1)); ...
                1.05*abs(real(trajectory.orbit2)); ...
                1.05*abs(imag(trajectory.orbit2))]);
            pixelWidth = 2*background.coordinateLimit/backgroundOptions.resolution;
            handles = initializePlots(background, trajectory, viewLimit, pixelWidth);

            newState = emptyState();
            newState.background = background;
            newState.trajectory = trajectory;
            newState.handles = handles;
            newState.viewLimit = viewLimit;
            newState.pixelWidth = pixelWidth;
            figureHandle.UserData = newState;

            iterationSelector.Limits = [0 numIterations];
            iterationSelector.Value = 0;
            iterationSelector.Enable = 'on';
            replayButton.Enable = 'on';
            exportButton.Enable = 'on';
            if isvalid(progressDialog)
                delete(progressDialog);
            end
            setBusy(false);
            animateTrajectory();
        catch exception
            if isvalid(progressDialog)
                delete(progressDialog);
            end
            setBusy(false);
            statusLabel.Text = '实验生成失败，请检查参数与初始点。';
            uialert(figureHandle, exception.message, '无法生成实验', ...
                'Icon', 'warning');
        end
    end

    function p = readParameters()
        p = struct();
        p.lambda = lambdaField.Value;
        p.alpha = alphaField.Value;
        p.beta = betaField.Value;
        p.gamma = gammaField.Value;
        p.omega = omegaField.Value;
        p.n = round(nSpinner.Value);
    end

    function handles = initializePlots(background, trajectory, viewLimit, pixelWidth)
        cla(iconAxes);
        imagesc(iconAxes, background.centers, background.centers, ...
            background.imageData);
        iconAxes.YDir = 'normal';
        iconAxes.Color = [0 0 0];
        iconAxes.XTick = [];
        iconAxes.YTick = [];
        axis(iconAxes, 'image');
        xlim(iconAxes, [-viewLimit viewLimit]);
        ylim(iconAxes, [-viewLimit viewLimit]);
        colormap(iconAxes, fireColorMap(256));
        hold(iconAxes, 'on');

        handles.trail1 = plot(iconAxes, NaN, NaN, '-', ...
            'Color', [0.00 0.90 1.00], 'LineWidth', 1.1, 'Marker', '.', ...
            'MarkerSize', 7);
        handles.trail2 = plot(iconAxes, NaN, NaN, '-', ...
            'Color', [1.00 0.30 0.85], 'LineWidth', 1.1, 'Marker', '.', ...
            'MarkerSize', 7);
        handles.connector = plot(iconAxes, NaN, NaN, '--', ...
            'Color', [0.95 0.95 0.95], 'LineWidth', 1.0);
        handles.current1 = plot(iconAxes, NaN, NaN, 'o', ...
            'MarkerSize', 9, 'MarkerFaceColor', [0.00 0.90 1.00], ...
            'MarkerEdgeColor', [0 0 0], 'LineWidth', 1.2);
        handles.current2 = plot(iconAxes, NaN, NaN, 'd', ...
            'MarkerSize', 9, 'MarkerFaceColor', [1.00 0.30 0.85], ...
            'MarkerEdgeColor', [0 0 0], 'LineWidth', 1.2);
        handles.text1 = text(iconAxes, 0, 0, '', ...
            'Color', [0.00 0.90 1.00], 'FontWeight', 'bold');
        handles.text2 = text(iconAxes, 0, 0, '', ...
            'Color', [1.00 0.45 0.90], 'FontWeight', 'bold');
        hold(iconAxes, 'off');

        cla(distanceAxes);
        safeDistance = max(trajectory.distance, 1e-18);
        handles.fullDistance = semilogy(distanceAxes, trajectory.iterations, ...
            safeDistance, '-', 'Color', [0.72 0.72 0.72], 'LineWidth', 1.0);
        hold(distanceAxes, 'on');
        handles.currentDistance = semilogy(distanceAxes, NaN, NaN, '-', ...
            'Color', [0.05 0.45 0.90], 'LineWidth', 2.2);
        handles.distanceMarker = semilogy(distanceAxes, NaN, NaN, 'o', ...
            'MarkerFaceColor', [1.0 0.25 0.15], 'MarkerEdgeColor', [0 0 0], ...
            'MarkerSize', 7);
        handles.pixelLine = yline(distanceAxes, pixelWidth, '--', ...
            '约一个背景像素', 'Color', [0.55 0.20 0.10], ...
            'LabelHorizontalAlignment', 'left');
        hold(distanceAxes, 'off');
        distanceAxes.YScale = 'log';
        distanceAxes.XLim = [0 max(1, trajectory.iterations(end))];
        yMinimum = max(min(safeDistance)*0.5, 1e-18);
        yMaximum = max(max(safeDistance)*2, yMinimum*10);
        distanceAxes.YLim = [yMinimum yMaximum];
        xlabel(distanceAxes, '迭代次数 k');
        ylabel(distanceAxes, '|F^k(z_2)-F^k(z_1)|');
        grid(distanceAxes, 'on');

        if isfinite(trajectory.lyapunovEstimate)
            title(distanceAxes, sprintf( ...
                '初期拟合增长率 %.4f/次；估计翻倍时间 %.2f 次', ...
                trajectory.lyapunovEstimate, trajectory.doublingTime));
        else
            title(distanceAxes, '未能可靠估计初期指数增长率');
        end
    end

    function animateTrajectory()
        currentState = figureHandle.UserData;
        if isempty(currentState.trajectory)
            return
        end
        currentState.stopRequested = false;
        figureHandle.UserData = currentState;
        startButton.Enable = 'off';
        replayButton.Enable = 'off';
        stopButton.Enable = 'on';

        totalIterations = currentState.trajectory.iterations(end);
        stopped = false;
        for k = 0:totalIterations
            latestState = figureHandle.UserData;
            if latestState.stopRequested
                stopped = true;
                break
            end
            iterationSelector.Value = k;
            renderFrame(k);
            delay = frameDelayField.Value;
            if delay > 0
                pause(delay);
            else
                drawnow limitrate;
            end
        end

        startButton.Enable = 'on';
        replayButton.Enable = 'on';
        stopButton.Enable = 'off';
        if stopped
            statusLabel.Text = '动画已停止；可修改“查看第 k 次迭代”检查任意一次迭代。';
        end
    end

    function renderFrame(k)
        currentState = figureHandle.UserData;
        if isempty(currentState.trajectory)
            return
        end
        trajectory = currentState.trajectory;
        k = max(0, min(round(k), trajectory.iterations(end)));
        index = k + 1;
        z1 = trajectory.orbit1(index);
        z2 = trajectory.orbit2(index);
        handles = currentState.handles;

        handles.trail1.XData = real(trajectory.orbit1(1:index));
        handles.trail1.YData = imag(trajectory.orbit1(1:index));
        handles.trail2.XData = real(trajectory.orbit2(1:index));
        handles.trail2.YData = imag(trajectory.orbit2(1:index));
        handles.connector.XData = [real(z1), real(z2)];
        handles.connector.YData = [imag(z1), imag(z2)];
        handles.current1.XData = real(z1);
        handles.current1.YData = imag(z1);
        handles.current2.XData = real(z2);
        handles.current2.YData = imag(z2);

        offset = 0.025*currentState.viewLimit;
        handles.text1.Position = [real(z1)+offset, imag(z1)+offset, 0];
        handles.text1.String = sprintf('z_1^{(%d)}', k);
        handles.text2.Position = [real(z2)-offset, imag(z2)-offset, 0];
        handles.text2.String = sprintf('z_2^{(%d)}', k);

        safeDistance = max(trajectory.distance(1:index), 1e-18);
        handles.currentDistance.XData = trajectory.iterations(1:index);
        handles.currentDistance.YData = safeDistance;
        handles.distanceMarker.XData = k;
        handles.distanceMarker.YData = safeDistance(end);

        distance = trajectory.distance(index);
        factor = trajectory.separationFactor(index);
        pixelSeparation = distance/currentState.pixelWidth;
        title(iconAxes, sprintf( ...
            'k=%d    距离=%.3e    放大倍数=%.3e    约 %.2f 个背景像素', ...
            k, distance, factor, pixelSeparation), ...
            'Color', [0.12 0.12 0.12], 'Interpreter', 'none');
        statusLabel.Text = sprintf( ...
            ['青色：F^k(z1)，粉色：F^k(z2)。当前距离 %.4e，' ...
             '是初始距离的 %.4e 倍。'], distance, factor);
        drawnow limitrate;
    end

    function replayAnimation(~, ~)
        animateTrajectory();
    end

    function stopAnimation(~, ~)
        currentState = figureHandle.UserData;
        currentState.stopRequested = true;
        figureHandle.UserData = currentState;
    end

    function selectorChanged(source, ~)
        renderFrame(round(source.Value));
    end

    function exportSnapshot(~, ~)
        [fileName, directory] = uiputfile({'*.png', 'PNG 图像 (*.png)'}, ...
            '导出初值敏感性实验', 'icon_sensitive_dependence.png');
        if isequal(fileName, 0)
            return
        end
        outputPath = fullfile(directory, fileName);
        exportapp(figureHandle, outputPath);
        statusLabel.Text = ['已导出：' outputPath];
    end

    function setBusy(isBusy)
        if isBusy
            startButton.Enable = 'off';
            replayButton.Enable = 'off';
            attractorPointButton.Enable = 'off';
        else
            startButton.Enable = 'on';
            attractorPointButton.Enable = 'on';
        end
    end
end

function state = emptyState()
    state = struct('background', [], 'trajectory', [], 'handles', [], ...
        'viewLimit', 1, 'pixelWidth', 1, 'stopRequested', false);
end

function next = iconStep(z, p)
    coefficient = p.lambda + p.alpha*abs(z)^2 ...
        + p.beta*real(z^p.n) + 1i*p.omega;
    next = coefficient*z + p.gamma*conj(z)^(p.n - 1);
end

function presets = iconPresets()
    presets = struct('label', {}, 'lambda', {}, 'alpha', {}, 'beta', {}, ...
        'gamma', {}, 'omega', {}, 'n', {});
    presets(end+1) = makePreset('Halloween (D6)', -2.7, 5.0, 1.5, 1.0, 0.0, 6);
    presets(end+1) = makePreset('Mayan Bracelet (D7)', -2.08, 1.0, -0.1, 0.167, 0.0, 7);
    presets(end+1) = makePreset('Clam Triple (Z3)', 1.56, -1.0, 0.1, -0.82, 0.12, 3);
    presets(end+1) = makePreset('Chaotic Flower (Z5)', -2.5, 5.0, -1.9, 1.0, 0.188, 5);
    presets(end+1) = makePreset('Kachina Dolls (D23)', 2.409, -2.5, 0.0, 0.9, 0.0, 23);
    presets(end+1) = makePreset('French Glass (D9)', -2.05, 3.0, -16.79, 1.0, 0.0, 9);
end

function p = makePreset(label, lambda, alpha, beta, gamma, omega, n)
    p = struct('label', label, 'lambda', lambda, 'alpha', alpha, ...
        'beta', beta, 'gamma', gamma, 'omega', omega, 'n', n);
end

function map = fireColorMap(count)
    anchors = [0.00 0.00 0.00; 0.04 0.01 0.12; 0.22 0.02 0.38; ...
               0.62 0.04 0.32; 0.95 0.22 0.08; 1.00 0.70 0.05; ...
               1.00 0.98 0.72];
    positions = linspace(0, 1, size(anchors, 1));
    map = interp1(positions, anchors, linspace(0, 1, count), 'pchip');
    map = min(max(map, 0), 1);
end
