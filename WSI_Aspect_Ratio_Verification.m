%% WSI Aspect Ratio Verification
% Verify the aspect ratio of the main TIFF directories and SubIFDs
% in a whole-slide image (WSI).
%
% This script uses MATLAB's built-in Tiff class. 
%
% Note:
% Main IFDs and SubIFDs are reported as TIFF directories. Depending on
% the WSI format, some main IFDs may be associated with auxiliary images
% (for example, label or macro images), not pyramid levels.

%% 1. Select the TIFF file

clear;
clc;
close all;

[fileName, filePath] = uigetfile( ...
    {'*.tif;*.tiff', 'TIFF images (*.tif, *.tiff)'}, ...
    'Select WSI file');

if isequal(fileName, 0)
    error('No file selected.');
end

fullFileName = fullfile(filePath, fileName);

%% 2. Open the TIFF file and collect directory dimensions

t = Tiff(fullFileName, 'r');

heights = zeros(0, 1);
widths = zeros(0, 1);
aspectRatios = zeros(0, 1);
levelNames = cell(0, 1);

try
    dirNum = 1;

    while true
        % Select the current main Image File Directory (IFD).
        setDirectory(t, dirNum);

        % Determine whether this is the last main directory.
        isLast = lastDirectory(t);

        % Read the dimensions of the main IFD.
        h = double(getTag(t, 'ImageLength'));
        w = double(getTag(t, 'ImageWidth'));

        heights(end+1, 1) = h;
        widths(end+1, 1) = w;
        aspectRatios(end+1, 1) = h / w;
        levelNames{end+1, 1} = sprintf('IFD %d', dirNum);

        %% 2a. Read any SubIFDs associated with the current IFD

        try
            offsets = getTag(t, 'SubIFD');
        catch
            offsets = [];
        end

        for k = 1:numel(offsets)
            % Return to the parent IFD before selecting its SubIFD.
            setDirectory(t, dirNum);
            setSubDirectory(t, double(offsets(k)));

            h = double(getTag(t, 'ImageLength'));
            w = double(getTag(t, 'ImageWidth'));

            heights(end+1, 1) = h;
            widths(end+1, 1) = w;
            aspectRatios(end+1, 1) = h / w;
            levelNames{end+1, 1} = ...
                sprintf('IFD %d - SubIFD %d', dirNum, k);
        end

        if isLast
            break;
        end

        dirNum = dirNum + 1;
    end

    close(t);

catch ME
    close(t);
    rethrow(ME);
end

%% 3. Create and display the results table

numLevels = numel(heights);

if numLevels == 0
    error('No readable TIFF directories were found.');
end

aspectTable = table( ...
    (1:numLevels)', ...
    levelNames, ...
    heights, ...
    widths, ...
    aspectRatios, ...
    'VariableNames', ...
    {'Level', 'Directory', 'Height', 'Width', 'AspectRatio'});

disp('WSI Aspect Ratio Verification:');
disp(aspectTable);

%% 4. Verify aspect-ratio consistency

tolerance = 1e-6;
referenceRatio = aspectRatios(1);

if all(abs(aspectRatios - referenceRatio) < tolerance)
    fprintf('\nAspect ratio is consistent across all directories.\n');
else
    warning('Aspect ratio differs across directories.');
end

%% 5. Plot aspect ratio across TIFF directories

figure( ...
    'Name', 'WSI Aspect Ratio Verification', ...
    'Color', 'w');

plot(1:numLevels, aspectRatios, '-o', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 7);

xlabel('Image Directory');
ylabel('Aspect Ratio (Height / Width)');
title('WSI Aspect Ratio Verification');
xticks(1:numLevels);
grid on;

% Use directory names as tick labels when the number of directories
% is small enough to keep the plot readable.
if numLevels <= 20
    xticklabels(levelNames);
    xtickangle(45);
end

%% 6. Save the results table (optional)

% Uncomment the following line to export the results to an Excel file:
% writetable(aspectTable, fullfile(filePath, 'WSI_Aspect_Ratio_Results.xlsx'));

% Uncomment the following line to save the results in a MAT-file:
% save(fullfile(filePath, 'WSI_Aspect_Ratio_Results.mat'), 'aspectTable');
