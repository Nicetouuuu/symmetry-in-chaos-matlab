function result = appendixA_plot(category, figureId, userOptions)
%APPENDIXA_PLOT Reconstruct pictures from Appendix A of Symmetry in Chaos.
%
%   appendixA_plot('list')
%   appendixA_plot('icon', '1.1')
%   appendixA_plot('square', '6.1')
%   appendixA_plot('hex', '6.4')
%   appendixA_plot('fractal', '7.14')
%
%   result = appendixA_plot(..., options) accepts an options struct. Useful
%   fields are:
%       numPoints   Number of plotted post-transient iterates.
%       burnIn      Number of transient iterates to discard.
%       resolution  Number of bins along each fundamental direction.
%       tiles       Number of repetitions for quilt plots.
%       seed        Random seed used by fractal iteration.
%       visible     true or false.
%       savePath    PNG/PDF path passed to exportgraphics.
%       initialPoint Complex starting point for icons, or [x;y] for quilts.
%
% The program implements Tables A.1-A.5. Geometry follows the formulas in
% Appendices A and C. Color represents log(1 + pixel visit count).

    if nargin < 1 || isempty(category)
        category = 'list';
    end
    if nargin < 2
        figureId = '';
    end
    if nargin < 3 || isempty(userOptions)
        userOptions = struct();
    end

    category = lower(strtrim(char(category)));
    figureId = strtrim(char(figureId));

    if strcmp(category, 'list')
        printPresetList();
        result = struct();
        return
    end

    switch category
        case {'icon', 'icons'}
            preset = findPreset(iconPresets(), normalizeIconId(figureId), 'icon');
            defaults = commonDefaults(1200000, 5000, 900);
            options = mergeOptions(defaults, userOptions);
            result = drawIcon(preset, options);

        case {'square', 'square-quilt', 'square_quilt'}
            preset = findPreset(squareQuiltPresets(), figureId, 'square quilt');
            defaults = commonDefaults(1200000, 5000, 700);
            defaults.tiles = 3;
            options = mergeOptions(defaults, userOptions);
            result = drawSquareQuilt(preset, options);

        case {'hex', 'hex-quilt', 'hex_quilt', 'hexagonal'}
            preset = findPreset(hexQuiltPresets(), upperSpecialId(figureId), 'hexagonal quilt');
            defaults = commonDefaults(1200000, 5000, 650);
            defaults.tiles = 3;
            options = mergeOptions(defaults, userOptions);
            result = drawHexQuilt(preset, options);

        case {'fractal', 'fractals'}
            preset = findPreset(fractalPresets(), normalizeFractalId(figureId), 'fractal');
            defaults = commonDefaults(1000000, 100, 900);
            options = mergeOptions(defaults, userOptions);
            result = drawFractal(preset, options);

        otherwise
            error('appendixA_plot:UnknownCategory', ...
                'Unknown category "%s". Use icon, square, hex, fractal, or list.', category);
    end
end

function defaults = commonDefaults(numPoints, burnIn, resolution)
    defaults = struct();
    defaults.numPoints = numPoints;
    defaults.burnIn = burnIn;
    defaults.resolution = resolution;
    defaults.tiles = 1;
    defaults.seed = 399;
    defaults.visible = true;
    defaults.savePath = '';
    defaults.exportDPI = 240;
    defaults.initialPoint = [];
    defaults.omegaConvention = 'equivariant';
    defaults.groupProbabilities = [];
    defaults.colorMode = 'density';
end

function options = mergeOptions(defaults, supplied)
    options = defaults;
    suppliedNames = fieldnames(supplied);
    validNames = fieldnames(defaults);
    for k = 1:numel(suppliedNames)
        name = suppliedNames{k};
        if ~ismember(name, validNames)
            error('appendixA_plot:UnknownOption', 'Unknown option "%s".', name);
        end
        options.(name) = supplied.(name);
    end

    validateattributes(options.numPoints, {'numeric'}, {'scalar','integer','positive'});
    validateattributes(options.burnIn, {'numeric'}, {'scalar','integer','nonnegative'});
    validateattributes(options.resolution, {'numeric'}, {'scalar','integer','>=',64});
    validateattributes(options.tiles, {'numeric'}, {'scalar','integer','positive'});
    validateattributes(options.seed, {'numeric'}, {'scalar','integer','nonnegative'});
    options.omegaConvention = lower(char(string(options.omegaConvention)));
    if ~ismember(options.omegaConvention, {'equivariant','strict','book','printed'})
        error('appendixA_plot:InvalidOmegaConvention', ...
            'omegaConvention must be ''equivariant'' or ''book''.');
    end
    options.colorMode = lower(char(string(options.colorMode)));
    if ~ismember(options.colorMode, {'density','book-bands','probability-classes'})
        error('appendixA_plot:InvalidColorMode', ...
            'colorMode must be density, book-bands, or probability-classes.');
    end
    if ~isempty(options.groupProbabilities)
        validateattributes(options.groupProbabilities, {'numeric'}, ...
            {'real','vector','nonnegative','finite'});
        if sum(options.groupProbabilities) <= 0
            error('appendixA_plot:InvalidProbabilities', ...
                'groupProbabilities must contain a positive value.');
        end
    end
end

function result = drawIcon(preset, options)
    if isempty(options.initialPoint)
        if strcmpi(preset.id, '1.7')
            error('appendixA_plot:MissingPublishedInitialPoint', ...
                ['Figure 1.7 (Wild Chaos) needs a special initial point that Appendix A does ' ...
                 'not publish. The printed map is transversely escaping for ordinary initial ' ...
                 'points. Supply the original initial point if it is known.']);
        end
        z0 = preset.initialPoint;
    else
        validateattributes(options.initialPoint, {'numeric'}, {'scalar','finite'});
        z0 = complex(options.initialPoint);
    end

    [points, usedInitialPoint] = iconOrbit(preset, z0, options);
    radius = max(abs([real(points); imag(points)]));
    if ~(isfinite(radius) && radius > 0)
        error('appendixA_plot:DegenerateOrbit', 'The icon orbit is empty or degenerate.');
    end
    radius = 1.035 * radius;
    edges = linspace(-radius, radius, options.resolution + 1);
    density = histcounts2(imag(points), real(points), edges, edges);

    titleText = sprintf('Figure %s - %s', preset.id, preset.name);
    [fig, ax] = newFigure(options, titleText);
    centers = (edges(1:end-1) + edges(2:end)) / 2;
    imageData = mapDensity(density, options);
    imagesc(ax, centers, centers, imageData);
    set(ax, 'YDir', 'normal');
    finishAxes(fig, ax, options, true);

    result = struct('figure', fig, 'axes', ax, 'density', density, ...
        'imageData', imageData, 'parameters', preset, ...
        'initialPoint', usedInitialPoint);
end

function [points, usedInitialPoint] = iconOrbit(preset, requestedInitialPoint, options)
    candidatePoints = [requestedInitialPoint, defaultIconCandidates()];
    usedInitialPoint = NaN + 1i * NaN;

    for candidate = candidatePoints
        [ok, z] = settleIcon(candidate, preset, options.burnIn);
        if ok
            usedInitialPoint = candidate;
            break
        end
    end

    if ~isfinite(real(usedInitialPoint))
        error('appendixA_plot:EscapingOrbit', ...
            ['No bounded orbit was found for Figure %s. Supply an initial point, for example ' ...
             'struct(''initialPoint'', 0.2+0.1i).'], preset.id);
    end

    points = complex(zeros(options.numPoints, 1));
    for k = 1:options.numPoints
        z = symmetric_icon_step(z, preset);
        if ~isfinite(real(z)) || ~isfinite(imag(z)) || abs(z) > 1e6
            error('appendixA_plot:EscapingOrbit', ...
                'The orbit escaped after %d recorded points. Try another initialPoint.', k);
        end
        points(k) = z;
    end
end

function [ok, z] = settleIcon(z, preset, burnIn)
    ok = true;
    checkLength = max(burnIn, 1000);
    for k = 1:checkLength
        z = symmetric_icon_step(z, preset);
        if ~isfinite(real(z)) || ~isfinite(imag(z)) || abs(z) > 1e6
            ok = false;
            return
        end
    end
end

function candidates = defaultIconCandidates()
    radii = [0.005, 0.02, 0.08, 0.2, 0.45, 0.75, 1.0];
    angles = [0.173, 0.619, 1.137, 1.911, 2.437];
    candidates = complex(zeros(1, numel(radii) * numel(angles)));
    index = 1;
    for radius = radii
        for angle = angles
            candidates(index) = radius * exp(1i * angle);
            index = index + 1;
        end
    end
end

function result = drawSquareQuilt(preset, options)
    if isempty(options.initialPoint)
        point = [0.173; 0.419];
    else
        point = options.initialPoint(:);
        validateattributes(point, {'numeric'}, {'numel',2,'finite'});
    end
    point = mod(point, 1);
    initialPoint = point;

    for k = 1:options.burnIn
        point = symmetry_quilt_square_step(point, preset, options.omegaConvention);
    end

    density = zeros(options.resolution, options.resolution);
    for k = 1:options.numPoints
        point = symmetry_quilt_square_step(point, preset, options.omegaConvention);
        column = min(options.resolution, floor(point(1)*options.resolution) + 1);
        row = min(options.resolution, floor(point(2)*options.resolution) + 1);
        density(row, column) = density(row, column) + 1;
    end
    tiledDensity = repmat(density, options.tiles, options.tiles);
    imageData = mapDensity(tiledDensity, options);

    titleText = sprintf('Figure %s - %s', preset.id, preset.name);
    [fig, ax] = newFigure(options, titleText);
    imagesc(ax, [0 options.tiles], [0 options.tiles], imageData);
    set(ax, 'YDir', 'normal');
    finishAxes(fig, ax, options, true);

    result = struct('figure', fig, 'axes', ax, 'density', density, ...
        'imageData', imageData, 'parameters', preset, ...
        'initialPoint', initialPoint, 'finalPoint', point);
end

function result = drawHexQuilt(preset, options)
    geometry = symmetry_quilt_hex_geometry();
    lattice = geometry.lattice;
    if isempty(options.initialPoint)
        uv = [0.173; 0.419];
        point = lattice * uv;
    else
        point = options.initialPoint(:);
        validateattributes(point, {'numeric'}, {'numel',2,'finite'});
        point = lattice * mod(geometry.latticeInverse * point, 1);
    end
    initialPoint = point;

    for k = 1:options.burnIn
        point = symmetry_quilt_hex_step(point, preset, geometry);
    end

    density = zeros(options.resolution, options.resolution);
    for k = 1:options.numPoints
        [point, uv] = symmetry_quilt_hex_step(point, preset, geometry);
        column = min(options.resolution, floor(uv(1)*options.resolution) + 1);
        row = min(options.resolution, floor(uv(2)*options.resolution) + 1);
        density(row, column) = density(row, column) + 1;
    end
    tiledDensity = repmat(density, options.tiles, options.tiles);
    imageData = mapDensity(tiledDensity, options);

    centers = ((0:size(tiledDensity, 1)-1) + 0.5) / options.resolution;
    [U, V] = meshgrid(centers, centers);
    X = U + 0.5 * V;
    Y = (sqrt(3)/2) * V;

    titleText = sprintf('Figure %s - %s', preset.id, preset.name);
    [fig, ax] = newFigure(options, titleText);
    surface(ax, X, Y, zeros(size(X)), imageData, ...
        'EdgeColor', 'none', 'FaceColor', 'texturemap');
    view(ax, 2);
    finishAxes(fig, ax, options, true);

    result = struct('figure', fig, 'axes', ax, 'density', density, ...
        'imageData', imageData, 'parameters', preset, ...
        'initialPoint', initialPoint, 'finalPoint', point);
end

function result = drawFractal(preset, options)
    rng(options.seed, 'twister');
    point = [0; 0];
    groupSize = preset.n * (1 + double(preset.isDihedral));
    probabilities = preset.groupProbabilities;
    if ~isempty(options.groupProbabilities)
        probabilities = options.groupProbabilities(:).';
    end
    if isempty(probabilities)
        probabilities = ones(1, groupSize) / groupSize;
    end
    if numel(probabilities) ~= groupSize
        error('appendixA_plot:ProbabilityCount', ...
            'Expected %d group probabilities but received %d.', ...
            groupSize, numel(probabilities));
    end
    probabilities = probabilities / sum(probabilities);

    for k = 1:options.burnIn
        point = fractalStep(point, preset, probabilities);
    end

    points = zeros(2, options.numPoints);
    groupIndices = zeros(options.numPoints, 1, 'uint16');
    for k = 1:options.numPoints
        [point, groupIndex] = fractalStep(point, preset, probabilities);
        points(:, k) = point;
        groupIndices(k) = groupIndex;
    end

    radius = max(abs(points), [], 'all');
    if ~(isfinite(radius) && radius > 0)
        error('appendixA_plot:DegenerateOrbit', 'The fractal orbit is empty or degenerate.');
    end
    radius = 1.035 * radius;
    edges = linspace(-radius, radius, options.resolution + 1);
    density = histcounts2(points(2,:), points(1,:), edges, edges);
    centers = (edges(1:end-1) + edges(2:end)) / 2;
    switch options.colorMode
        case 'density'
            imageData = toneMap(density);
            classDensity = [];
        case 'book-bands'
            imageData = bookBandMap(density, options.numPoints);
            classDensity = [];
        case 'probability-classes'
            odd = mod(double(groupIndices), 2) == 1;
            classDensity = cat(3, ...
                histcounts2(points(2,odd), points(1,odd), edges, edges), ...
                histcounts2(points(2,~odd), points(1,~odd), edges, edges));
            first = toneMap(classDensity(:,:,1));
            second = toneMap(classDensity(:,:,2));
            imageData = cat(3, first, 0.35*(first + second), second);
            imageData = min(imageData, 1);
    end

    titleText = sprintf('Figure %s - %s', preset.id, preset.name);
    [fig, ax] = newFigure(options, titleText);
    imagesc(ax, centers, centers, imageData);
    set(ax, 'YDir', 'normal');
    finishAxes(fig, ax, options, true);

    result = struct('figure', fig, 'axes', ax, 'density', density, ...
        'imageData', imageData, 'classDensity', classDensity, ...
        'groupProbabilities', probabilities, 'parameters', preset, ...
        'initialPoint', [0;0]);
end

function [next, selected] = fractalStep(point, p, probabilities)
    next = p.A * point + p.b;
    selected = weightedIndex(probabilities);
    index = selected - 1;
    if p.isDihedral
        if index >= p.n
            next(2) = -next(2);
            index = index - p.n;
        end
    end

    angle = 2*pi*index/p.n;
    rotation = [cos(angle), -sin(angle); sin(angle), cos(angle)];
    next = rotation * next;
end

function index = weightedIndex(probabilities)
    cumulative = cumsum(probabilities);
    index = find(rand <= cumulative, 1);
    if isempty(index)
        index = numel(probabilities);
    end
end

function [fig, ax] = newFigure(options, titleText)
    if options.visible
        visibility = 'on';
    else
        visibility = 'off';
    end
    fig = figure('Color', [0 0 0], 'Visible', visibility, ...
        'Name', titleText, 'NumberTitle', 'off');
    ax = axes(fig, 'Color', [0 0 0]);
end

function finishAxes(fig, ax, options, equalAxes)
    if equalAxes
        axis(ax, 'equal');
    end
    axis(ax, 'tight');
    axis(ax, 'off');
    colormap(ax, chaosColorMap(256));
    drawnow;

    if ~isempty(options.savePath)
        outputPath = char(options.savePath);
        outputDirectory = fileparts(outputPath);
        if ~isempty(outputDirectory) && ~exist(outputDirectory, 'dir')
            mkdir(outputDirectory);
        end
        exportgraphics(ax, outputPath, 'Resolution', options.exportDPI, ...
            'BackgroundColor', [0 0 0]);
    end

    if ~options.visible && isempty(options.savePath)
        drawnow;
    end
    set(fig, 'InvertHardcopy', 'off');
end

function mapped = toneMap(density)
    mapped = log1p(double(density));
    positive = sort(mapped(mapped > 0));
    if isempty(positive)
        error('appendixA_plot:EmptyDensity', ...
            'No points landed in the plotting window. Try more points or a new initialPoint.');
    end
    clipIndex = max(1, round(0.997 * numel(positive)));
    clipValue = positive(clipIndex);
    mapped = min(mapped, clipValue) / clipValue;
end

function mapped = mapDensity(density, options)
    switch options.colorMode
        case 'density'
            mapped = toneMap(density);
        case 'book-bands'
            mapped = bookBandMap(density, options.numPoints);
        case 'probability-classes'
            error('appendixA_plot:ColorModeCategory', ...
                'probability-classes is available only for symmetric fractals.');
    end
end

function mapped = bookBandMap(density, numPoints)
% Approximate the Figure 1.13 hit-count bands after normalizing the book's
% 667-million-iterate thresholds into visit probabilities.
    referenceIterations = 667e6;
    thresholds = [0 1 10 30 270 600 900 1350 2370 Inf] / referenceIterations;
    probability = double(density) / numPoints;
    mapped = zeros(size(probability));
    for band = 1:numel(thresholds)-1
        mask = probability >= thresholds(band) & probability < thresholds(band+1);
        mapped(mask) = (band - 1) / (numel(thresholds) - 2);
    end
end

function map = chaosColorMap(count)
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

function preset = findPreset(presets, figureId, categoryName)
    if isempty(figureId)
        error('appendixA_plot:MissingFigure', ...
            'Supply a figure ID for the %s category. Run appendixA_plot(''list'') first.', categoryName);
    end
    index = find(strcmpi({presets.id}, figureId), 1);
    if isempty(index)
        error('appendixA_plot:UnknownFigure', ...
            'Figure "%s" is not in the %s preset table. Run appendixA_plot(''list'').', ...
            figureId, categoryName);
    end
    preset = presets(index);
end

function id = normalizeIconId(id)
    id = strrep(id, '(a)', 'a');
    id = strrep(id, '(b)', 'b');
    if any(strcmpi(id, {'1.15', '1.16', '1.15/16'}))
        id = '1.15/1.16';
    elseif strcmpi(id, '5.14')
        id = '5.14-D6';
    elseif any(strcmpi(id, {'5.13-nonpoly', '5.13-np'}))
        id = '5.13-NP';
    end
end

function id = upperSpecialId(id)
    if startsWith(lower(id), 'c.')
        id = ['C.' id(3:end)];
    end
end

function id = normalizeFractalId(id)
    id = strrep(id, '(a)', 'a');
    id = strrep(id, '(c)', 'c');
end

function printPresetList()
    groups = {iconPresets(), squareQuiltPresets(), hexQuiltPresets(), fractalPresets()};
    headings = {'Icons (Tables A.1-A.2)', 'Square quilts (Table A.3)', ...
        'Hexagonal quilts (Table A.4)', 'Symmetric fractals (Table A.5)'};

    for groupIndex = 1:numel(groups)
        fprintf('\n%s\n', headings{groupIndex});
        fprintf('%-12s %-12s %s\n', 'Figure', 'Symmetry', 'Name');
        fprintf('%s\n', repmat('-', 1, 60));
        presets = groups{groupIndex};
        for k = 1:numel(presets)
            fprintf('%-12s %-12s %s\n', presets(k).id, presets(k).symmetry, presets(k).name);
        end
    end
    fprintf('\nExamples:\n');
    fprintf('  appendixA_plot(''icon'', ''1.1'')\n');
    fprintf('  appendixA_plot(''square'', ''6.1'')\n');
    fprintf('  appendixA_plot(''hex'', ''6.4'')\n');
    fprintf('  appendixA_plot(''fractal'', ''7.14'')\n');
    fprintf('\nNote: Figure 1.7 is listed, but its special original initial point is not published.\n');
end

function p = iconPresets()
    p = struct('id', {}, 'name', {}, 'symmetry', {}, 'n', {}, ...
        'lambda', {}, 'alpha', {}, 'beta', {}, 'gamma', {}, 'omega', {}, ...
        'delta', {}, 'p', {}, 'formula', {}, 'initialPoint', {});

    p(end+1) = icon('1.1', 'Halloween', 'D6', 6, -2.7, 5.0, 1.5, 1.0, 0.0);
    p(end+1) = icon('1.2', 'Mayan Bracelet', 'D7', 7, -2.08, 1.0, -0.1, 0.167, 0.0);
    p(end+1) = icon('1.8', 'Clam Triple', 'Z3', 3, 1.56, -1.0, 0.1, -0.82, 0.12);
    p(end+1) = icon('1.13', 'Emperor''s Cloak', 'D5', 5, -1.806, 1.806, 0.0, 1.0, 0.0);
    p(end+1) = icon('1.15/1.16', 'The Trampoline', 'D3', 3, 1.56, -1.0, 0.1, -0.82, 0.0);
    p(end+1) = icon('1.17a', 'Fish and Eye', 'Z2 attractor (D3 map)', 3, -2.18, 10.0, -12.0, 1.0, 0.0);
    p(end+1) = icon('1.17b', 'Fish', 'D3', 3, -2.195, 10.0, -12.0, 1.0, 0.0);
    p(end+1) = icon('2.3', 'Swirling Streamers', 'Z4', 4, -1.86, 2.0, 0.0, 1.0, 0.1);
    p(end+1) = icon('3.5', 'The Sand Dollar', 'D5', 5, -2.34, 2.0, 0.2, 0.1, 0.0);
    p(end+1) = icon('3.6', 'Pentagon Attractor', 'D5', 5, 2.6, -2.0, 0.0, -0.5, 0.0);
    p(end+1) = icon('3.7', 'Chaotic Flower', 'Z5', 5, -2.5, 5.0, -1.9, 1.0, 0.188);
    p(end+1) = icon('3.11', 'Kachina Dolls', 'D23', 23, 2.409, -2.5, 0.0, 0.9, 0.0);
    p(end+1) = icon('3.14', 'Santa Chiara Icon', 'D24', 24, 2.409, -2.5, -0.2, 0.81, 0.0);
    p(end+1) = icon('3.15', 'French Glass', 'D9', 9, -2.05, 3.0, -16.79, 1.0, 0.0);
    p(end+1) = icon('3.16', 'The Pentacle', 'D5', 5, -2.32, 2.32, 0.0, 0.75, 0.0);
    p(end+1) = icon('5.6', 'Golden Flintstone', 'D3', 3, 2.5, -2.5, 0.0, 0.9, 0.0);
    p(end+1) = icon('5.13', 'IMA Logo', 'D3', 3, 1.455, -1.0, 0.03, -0.8, 0.0);
    p(end+1) = icon('5.14-D6', 'Figure 5.14 (omega = 0)', 'D6', 6, 2.39, -2.5, -0.1, 0.9, 0.0);
    p(end+1) = icon('5.14-Z6', 'Figure 5.14 (omega = -0.15)', 'Z6', 6, 2.39, -2.5, -0.1, 0.9, -0.15);
    p(end+1) = icon('5.15', 'Three conjugate attractors', 'Z2 attractor (D3 map)', 3, 1.5, -1.0, 0.1, -0.8, 0.0);
    p(end+1) = icon('5.16', 'Trinity in Red', 'D3', 3, 1.5, -1.0, 0.1, -0.805, 0.0);

    p(end+1) = nonpolyIcon('1.7', 'Wild Chaos', 'D3', 3, 24, 1.5, -1.0, -0.2, -0.75, 0.04);
    p(end+1) = nonpolyIcon('2.5', 'Lace by Nine', 'D9', 9, 0, -2.5, 8.0, -0.7, 1.0, -0.9);
    p(end+1) = nonpolyIcon('3.4', 'Gothic Medallion', 'D5', 5, 1, -2.38, 10.0, -12.3, 0.75, 0.02);
    p(end+1) = nonpolyIcon('3.9', 'Mercedes-Benz', 'D3', 3, 1, 1.0, -2.1, 0.0, 1.0, 1.0);
    p(end+1) = nonpolyIcon('3.12', 'Sunflower', 'D57', 57, 0, -2.225, 1.5, -0.014, 0.002, -0.02);
    p(end+1) = nonpolyIcon('3.17', 'Star of David', 'D6', 6, 0, -2.42, 1.0, -0.04, 0.14, 0.088);
    p(end+1) = nonpolyIcon('5.13-NP', 'IMA Logo with nonpolynomial term', 'D3', 3, 0, 1.455, -1.0, 0.03, -0.8, -0.025);
end

function s = icon(id, name, symmetry, n, lambda, alpha, beta, gamma, omega)
    s = struct('id', id, 'name', name, 'symmetry', symmetry, 'n', n, ...
        'lambda', lambda, 'alpha', alpha, 'beta', beta, 'gamma', gamma, ...
        'omega', omega, 'delta', 0, 'p', 0, 'formula', 'standard', ...
        'initialPoint', 0.01 + 0.02i);
end

function s = nonpolyIcon(id, name, symmetry, n, exponentP, lambda, alpha, beta, gamma, delta)
    s = struct('id', id, 'name', name, 'symmetry', symmetry, 'n', n, ...
        'lambda', lambda, 'alpha', alpha, 'beta', beta, 'gamma', gamma, ...
        'omega', 0, 'delta', delta, 'p', exponentP, 'formula', 'nonpolynomial', ...
        'initialPoint', 0.01 + 0.02i);
end

function p = squareQuiltPresets()
    p = struct('id', {}, 'name', {}, 'symmetry', {}, 'lambda', {}, ...
        'alpha', {}, 'beta', {}, 'gamma', {}, 'omega', {}, 'shift', {}, 'm', {});
    p(end+1) = square('2.6', -0.59, 0.2, 0.1, -0.33, 0.0, [0;0], 2, 'Emerald Mosaic');
    p(end+1) = square('2.12', -0.59, 0.2, 0.1, -0.27, 0.0, [0.5;0.5], 0, 'Sugar and Spice');
    p(end+1) = square('3.20', -0.2, -0.1, 0.1, -0.25, 0.0, [0;0], 0, 'Sicilian tile');
    p(end+1) = square('3.22', 0.25, -0.3, 0.2, 0.3, 0.0, [0;0], 1, 'Roses');
    p(end+1) = square('3.23', -0.28, 0.25, 0.05, -0.24, 0.0, [0;0], -1, 'Wagonwheels');
    p(end+1) = square('3.26', -0.12, -0.36, 0.18, -0.14, 0.0, [0.5;0.5], 1, 'Victorian Tiles');
    p(end+1) = square('3.27', 0.1, 0.2, 0.1, 0.39, 0.0, [0;0], -1, 'Mosque');
    p(end+1) = square('3.28', -0.589, 0.2, 0.04, -0.2, 0.0, [0.5;0.5], 0, 'Brown Tiles');
    p(end+1) = square('3.29', -0.28, 0.08, 0.45, 0.05, 0.0, [0.5;0.5], 0, 'Cathedral Attractor');
    p(end+1) = square('6.1', -0.59, 0.2, 0.2, 0.3, 0.0, [0;0], 2, 'Gyroscopes');
    p(end+1) = square('6.2', -0.28, 0.25, 0.05, -0.24, 0.0, [0.5;0.5], -1, 'Cats Eyes');
    p(end+1) = square('6.3', -0.11, -0.26, 0.19, -0.059, 0.07, [0.5;0.5], 2, 'Flowers with Ribbons');
end

function s = square(id, lambda, alpha, beta, gamma, omega, shift, m, name)
    if omega == 0
        symmetry = 'D4';
    else
        symmetry = 'Z4';
    end
    s = struct('id', id, 'name', name, 'symmetry', symmetry, ...
        'lambda', lambda, 'alpha', alpha, 'beta', beta, 'gamma', gamma, ...
        'omega', omega, 'shift', shift, 'm', m);
end

function p = hexQuiltPresets()
    p = struct('id', {}, 'name', {}, 'symmetry', {}, 'lambda', {}, ...
        'alpha', {}, 'beta', {}, 'gamma', {}, 'omega', {}, 'm', {});
    p(end+1) = hex('2.9', 0.1, -0.076, -0.6, 0.1, 0.0, 0, 'Dutch Quilt');
    p(end+1) = hex('2.13', 0.2, 0.04, 0.1, 0.1, 0.0, 1, 'Crown of Thorns');
    p(end+1) = hex('3.32', -0.105, -0.15, 0.06, -0.03, 0.0, 0, 'Hexagonal Design');
    p(end+1) = hex('6.4', 0.02, -0.1, 0.14, 0.052, 0.0, 0, 'Sundial Mosaic');
    p(end+1) = hex('6.5', 0.02, -0.1, 0.14, 0.052, 0.04, 0, 'Fractured Symmetry');
    p(end+1) = hex('C.8', 0.02, -0.1, 0.14, 0.052, 0.0, exp(1i*pi/3), 'Hex Nuts');
    p(end+1) = hex('C.9', 0.1, -0.076, -0.06, 0.1, 0.101, 0, 'Marching Troupe');
end

function s = hex(id, lambda, alpha, beta, gamma, omega, m, name)
    if omega == 0 && isreal(m)
        symmetry = 'D6';
    else
        symmetry = 'Z6';
    end
    s = struct('id', id, 'name', name, 'symmetry', symmetry, ...
        'lambda', lambda, 'alpha', alpha, 'beta', beta, 'gamma', gamma, ...
        'omega', omega, 'm', m);
end

function p = fractalPresets()
    p = struct('id', {}, 'name', {}, 'symmetry', {}, 'n', {}, ...
        'isDihedral', {}, 'A', {}, 'b', {}, 'groupProbabilities', {});
    p(end+1) = fractal('7.1', -0.4, 0.75, 0.2, -0.3, 0.0, 0.4, 'Z55', 'Whipper-snipper');
    p(end+1) = fractal('7.2', 0.5, 0.0, 0.0, 0.5, 0.5, 0.0, 'Z3', 'Sierpinski Triangle');
    p(end+1) = fractal('7.4', 0.5, 0.0, 0.0, 0.5, 0.5, 0.0, 'Z5', 'Sierpinski Pentagon');
    p(end+1) = fractal('7.5', 0.5, 0.0, 0.0, 0.5, 0.5, 0.0, 'Z6', 'Sierpinski Hexagon');
    p(end+1) = fractal('7.8a', 0.45, 0.0, 0.0, 0.45, 0.55, 0.0, 'Z3', 'strict fractal');
    p(end+1) = fractal('7.8c', 0.55, 0.0, 0.0, 0.55, 0.45, 0.0, 'Z3', 'overlaid fractal');
    p(end+1) = fractal('7.9', 0.45, -0.1, -0.31, 0.45, 0.1, 0.2, 'Z11', 'Circular Saw');
    p(end+1) = fractal('7.10', 0.4, -0.1, -0.35, 0.4, 0.01, 0.2, 'Z9', 'Catherine Wheel');
    p(end+1) = fractal('7.11', -0.1, 0.35, 0.2, 0.5, 0.5, 0.4, 'D3', 'The Bee');
    p(end+1) = fractal('7.13', 0.46, 0.0, 0.0, 0.46, 0.54, 0.0, 'Z4', 'Variation on the Sierpinski square');
    p(end+1) = fractal('7.14', -0.25, -0.3, 0.3, -0.26, 0.5, 0.5, 'D8', 'Snowflake');
    p(end+1) = fractal('7.15', -0.25, -0.3, 0.3, -0.34, 0.5, 0.5, 'D4', 'Astigmatism');
    p(end+1) = fractal('7.16', -0.25, -0.3, 0.14, -0.26, 0.5, 0.5, 'Z12', 'Fifty Nations');
    p(end+1) = fractal('7.17', 0.4, -0.1, -0.31, 0.45, 0.01, 0.0, 'Z5', 'magnifying fractal');
    p(end+1) = fractal('7.18', 0.45, -0.1, 0.3, -0.4, 0.15, 0.1, 'Z8', 'asymmetric coloring');
    p(end).groupProbabilities = repmat([1 2], 1, 4);
    p(end+1) = fractal('7.19', -0.15, 0.75, 0.2, -0.3, 0.075, 0.4, 'Z50', 'Cashmere');
end

function s = fractal(id, a11, a12, a21, a22, b1, b2, symmetry, name)
    n = sscanf(symmetry(2:end), '%d');
    s = struct('id', id, 'name', name, 'symmetry', symmetry, 'n', n, ...
        'isDihedral', upper(symmetry(1)) == 'D', ...
        'A', [a11, a12; a21, a22], 'b', [b1; b2], ...
        'groupProbabilities', []);
    if norm(s.A, 2) >= 1
        error('appendixA_plot:NonContractiveFractal', ...
            'Figure %s does not define a Euclidean contraction.', id);
    end
end
