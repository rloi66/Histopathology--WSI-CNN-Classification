%% Spatial Reference Visualization of WSI
% 
% Uses native MATLAB Tiff functionality.

clear;
clc;
close all;

%% 1. Select the TIFF image

[fileName, filePath] = uigetfile( ...
    {'*.tif;*.tiff', 'TIFF Images (*.tif, *.tiff)'}, ...
    'Select a Whole Slide Image');

if isequal(fileName, 0)
    error('No file selected.');
end

fullFileName = fullfile(filePath, fileName);

%% 2. Open TIFF file and collect image dimensions

t = Tiff(fullFileName, 'r');

pixelDims = zeros(0, 2);
levelNames = {};

try
    dirNum = 1;

    while true
        % Read the current main TIFF directory (IFD).
        setDirectory(t, dirNum);

        h = double(getTag(t, 'ImageLength'));
        w = double(getTag(t, 'ImageWidth'));

        pixelDims(end+1, :) = [h, w];
        levelNames{end+1, 1} = sprintf('IFD %d', dirNum);

        % Check for reduced-resolution SubIFDs.
        try
            subOffsets = getTag(t, 'SubIFD');
        catch
            subOffsets = [];
        end

        % Read dimensions of each SubIFD.
        for k = 1:numel(subOffsets)
            setDirectory(t, dirNum);
            setSubDirectory(t, double(subOffsets(k)));

            h = double(getTag(t, 'ImageLength'));
            w = double(getTag(t, 'ImageWidth'));

            pixelDims(end+1, :) = [h, w];
            levelNames{end+1, 1} = ...
                sprintf('IFD %d - SubIFD %d', dirNum, k);
        end

        if lastDirectory(t)
            break;
        end

        dirNum = dirNum + 1;
    end

    close(t);

catch ME
    close(t);
    rethrow(ME);
end

%% 3. Identify finest and coarsest levels

numLevels = size(pixelDims, 1);

if numLevels == 0
    error('No readable TIFF directories were found.');
end

% Sort levels from finest to coarsest according to pixel count.
[~, sortIdx] = sort(prod(pixelDims, 2), 'descend');

pixelDims = pixelDims(sortIdx, :);
levelNames = levelNames(sortIdx);

finestLevel = 1;
coarsestLevel = numLevels;

%% 4. Define world-coordinate extents

% Assume unit pixel spacing at the finest resolution.
% World coordinates are expressed in pixel-equivalent units.

finestStart = [0, 0];

finestEnd = [pixelDims(finestLevel, 2), ...
             pixelDims(finestLevel, 1)];

% Use the same spatial extent for the coarsest level.
coarsestStart = finestStart;
coarsestEnd = finestEnd;

fprintf('Finest Level World Extents:\n');
disp(table(finestStart, finestEnd));

fprintf('Coarsest Level World Extents:\n');
disp(table(coarsestStart, coarsestEnd));

fprintf('\nNumber of pyramid levels: %d\n', numLevels);

%% 5. Compute pixel dimensions at each level

totalPixels = prod(pixelDims, 2);

%% 6. Compute world extent and approximate pixel size

worldExtent = finestEnd - finestStart;

worldWidth = worldExtent(1);
worldHeight = worldExtent(2);

worldArea = worldWidth * worldHeight;

pixelArea = worldArea ./ totalPixels;
pixelSize = sqrt(pixelArea);

%% 7. Generate visualization

figure( ...
    'Name', 'Pyramid Resolution Visualization', ...
    'Color', 'w');

yyaxis left;

plot(1:numLevels, totalPixels / 1e6, ...
    'o-b', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 8);

ylabel('Total Pixels (millions)');
xlabel('Pyramid Level');

title('Change in Resolution Across WSI Levels');
grid on;

yyaxis right;

plot(1:numLevels, pixelSize, ...
    's--r', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 8);

ylabel('Pixel Size (approx. world units)');

legend({'Total Pixels', 'Pixel Size'}, ...
    'Location', 'best');

%% 8. Generate and display summary table

summaryTable = table( ...
    (1:numLevels)', ...
    pixelDims(:, 1), ...
    pixelDims(:, 2), ...
    repmat(worldWidth, numLevels, 1), ...
    repmat(worldHeight, numLevels, 1), ...
    totalPixels, ...
    pixelSize, ...
    'VariableNames', ...
    {'Level', 'Rows', 'Cols', ...
     'WorldWidth', 'WorldHeight', ...
     'TotalPixels', 'PixelSize'});

disp('WSI Spatial Reference Summary:');
disp(summaryTable);

%% 9. Optional: save results

% Uncomment the following line to save the summary table as an Excel file:
% writetable(summaryTable, fullfile(filePath, 'WSI_Spatial_Reference_Summary.xlsx'));

% Uncomment the following line to save the results in a MAT-file:
% save(fullfile(filePath, 'WSI_Spatial_Reference_Summary.mat'), ...
%     'summaryTable', 'pixelDims', 'levelNames', 'pixelSize');
