%% COMBINED NORMAL AND TUMOR BLOCK SELECTION
% MATLAB implementation for selecting image blocks from
% normal and tumor tissue images using corresponding binary masks.
%
%
% Required workspace variables:
%   normalImages - cell array of normal tissue images
%   tumorImages  - cell array of tumor tissue images
%   normalMasks  - cell array of binary normal-tissue masks
%   tumorMasks   - cell array of binary tumor-tissue masks
%
% Each image must have a corresponding mask with matching height and width.

%% 0. Prepare the workspace

% Preserve the input variables required by this script.
clearvars -except normalImages tumorImages normalMasks tumorMasks
clc;
close all;

%% 1. Define block selection parameters

trainingLevel = 1;                 
networkBlockSize = [299 299 3];    % [height, width, channels]

% Normal tissue sampling parameters
normalOffsetFactor = 3.0;
normalInclusionThreshold = 0.9;

% Tumor tissue sampling parameters
tumorOffsetFactor = 2.0;
tumorInclusionThreshold = 0.9;

% Only complete blocks are considered by the position-generation procedure.
excludeIncompleteBlocks = true;

% Set to false to store only block coordinates and not image pixel data.
storeBlocks = true;

%% 2. Calculate block offsets

normalBlockOffsets = round( ...
    networkBlockSize(1:2) * normalOffsetFactor);

tumorBlockOffsets = round( ...
    networkBlockSize(1:2) * tumorOffsetFactor);

fprintf('Normal block offsets: %d x %d pixels\n', ...
    normalBlockOffsets(1), normalBlockOffsets(2));

fprintf('Tumor block offsets:  %d x %d pixels\n', ...
    tumorBlockOffsets(1), tumorBlockOffsets(2));

%% 3. Validate input data

requiredVariables = {'normalImages', 'tumorImages', ...
                     'normalMasks', 'tumorMasks'};

for k = 1:numel(requiredVariables)
    if ~exist(requiredVariables{k}, 'var')
        error('Required variable "%s" is missing from the workspace.', ...
            requiredVariables{k});
    end
end

if ~iscell(normalImages) || ~iscell(tumorImages) || ...
        ~iscell(normalMasks) || ~iscell(tumorMasks)
    error('Images and masks must be supplied as cell arrays.');
end

if numel(normalImages) ~= numel(normalMasks)
    error('The number of normal images and normal masks must match.');
end

if numel(tumorImages) ~= numel(tumorMasks)
    error('The number of tumor images and tumor masks must match.');
end

if ~excludeIncompleteBlocks
    warning(['This implementation currently considers only complete ' ...
             'blocks, regardless of the excludeIncompleteBlocks setting.']);
end

%% 4. Select blocks from normal tissue

fprintf('\nSelecting normal tissue blocks...\n');

[blsNormalData, normalBlocks] = selectTissueBlocks( ...
    normalImages, ...
    normalMasks, ...
    networkBlockSize, ...
    normalBlockOffsets, ...
    normalInclusionThreshold, ...
    storeBlocks);

%% 5. Select blocks from tumor tissue

fprintf('\nSelecting tumor tissue blocks...\n');

[blsTumorData, tumorBlocks] = selectTissueBlocks( ...
    tumorImages, ...
    tumorMasks, ...
    networkBlockSize, ...
    tumorBlockOffsets, ...
    tumorInclusionThreshold, ...
    storeBlocks);

%% 6. Display selection summaries

fprintf('\n========================================\n');
fprintf('NORMAL TISSUE BLOCK SELECTION\n');
fprintf('========================================\n');

disp(blsNormalData);
fprintf('Total normal blocks selected: %d\n', height(blsNormalData));

fprintf('\n========================================\n');
fprintf('TUMOR TISSUE BLOCK SELECTION\n');
fprintf('========================================\n');

disp(blsTumorData);
fprintf('Total tumor blocks selected: %d\n', height(blsTumorData));

%% 7. Combine normal and tumor selection information

normalSummary = blsNormalData;
tumorSummary = blsTumorData;

normalSummary.TissueType = ...
    repmat("Normal", height(normalSummary), 1);

tumorSummary.TissueType = ...
    repmat("Tumor", height(tumorSummary), 1);

summaryVariableNames = ...
    {'TissueType', 'ImageIndex', 'Row', 'Column', 'InclusionRatio'};

combinedBlockSummary = [ ...
    normalSummary(:, summaryVariableNames); ...
    tumorSummary(:, summaryVariableNames)];

fprintf('\n========================================\n');
fprintf('COMBINED BLOCK SELECTION SUMMARY\n');
fprintf('========================================\n');

disp(combinedBlockSummary);

%% 8. Visualize selected blocks on the first image of each class

figure('Name', 'Normal and Tumor Block Selection', 'Color', 'w');

% Normal tissue
subplot(1, 2, 1);

if ~isempty(normalImages)
    imshow(normalImages{1});
    hold on;

    selectedIdx = find(blsNormalData.ImageIndex == 1);

    for k = selectedIdx'
        rectangle('Position', [ ...
            blsNormalData.Column(k), ...
            blsNormalData.Row(k), ...
            networkBlockSize(2), ...
            networkBlockSize(1)], ...
            'EdgeColor', 'g', ...
            'LineWidth', 1);
    end

    title('Normal tissue blocks');
    hold off;
else
    title('No normal images available');
end

% Tumor tissue
subplot(1, 2, 2);

if ~isempty(tumorImages)
    imshow(tumorImages{1});
    hold on;

    selectedIdx = find(blsTumorData.ImageIndex == 1);

    for k = selectedIdx'
        rectangle('Position', [ ...
            blsTumorData.Column(k), ...
            blsTumorData.Row(k), ...
            networkBlockSize(2), ...
            networkBlockSize(1)], ...
            'EdgeColor', 'r', ...
            'LineWidth', 1);
    end

    title('Tumor tissue blocks');
    hold off;
else
    title('No tumor images available');
end

%% 9. Save selection results

outputFile = 'Selected_Normal_Tumor_Blocks.mat';

save(outputFile, ...
    'blsNormalData', ...
    'blsTumorData', ...
    'combinedBlockSummary', ...
    'normalBlocks', ...
    'tumorBlocks', ...
    'networkBlockSize', ...
    'normalBlockOffsets', ...
    'tumorBlockOffsets', ...
    'normalInclusionThreshold', ...
    'tumorInclusionThreshold', ...
    'normalOffsetFactor', ...
    'tumorOffsetFactor');

fprintf('\nBlock selection completed successfully.\n');
fprintf('Results saved to: %s\n', outputFile);

%% 10. Local function for tissue block selection

function [blockTable, extractedBlocks] = selectTissueBlocks( ...
    images, masks, blockSize, offsets, inclusionThreshold, storeBlocks)

    blockHeight = blockSize(1);
    blockWidth = blockSize(2);

    imageIndex = zeros(0, 1);
    blockRows = zeros(0, 1);
    blockCols = zeros(0, 1);
    inclusionRatios = zeros(0, 1);

    extractedBlocks = cell(0, 1);

    for n = 1:numel(images)

        I = images{n};
        M = masks{n};

        if isempty(I) || isempty(M)
            warning('Image or mask %d is empty. Skipping it.', n);
            continue;
        end

        % Check that image and mask have matching spatial dimensions.
        if size(I, 1) ~= size(M, 1) || size(I, 2) ~= size(M, 2)
            error('Image and mask dimensions differ for image %d.', n);
        end

        % Convert the mask to logical values.
        M = logical(M);

        [imageHeight, imageWidth, ~] = size(I);

        % Skip images smaller than the requested block dimensions.
        if imageHeight < blockHeight || imageWidth < blockWidth
            warning('Image %d is smaller than the requested block. Skipping.', n);
            continue;
        end

        % Generate top-left coordinates for complete candidate blocks.
        rowPositions = 1:offsets(1):(imageHeight - blockHeight + 1);
        colPositions = 1:offsets(2):(imageWidth - blockWidth + 1);

        % Evaluate each candidate block.
        for r = rowPositions
            for c = colPositions

                maskBlock = M( ...
                    r:r + blockHeight - 1, ...
                    c:c + blockWidth - 1);

                % Fraction of mask pixels belonging to the target tissue.
                inclusionRatio = nnz(maskBlock) / numel(maskBlock);

                if inclusionRatio >= inclusionThreshold

                    imageIndex(end + 1, 1) = n;
                    blockRows(end + 1, 1) = r;
                    blockCols(end + 1, 1) = c;
                    inclusionRatios(end + 1, 1) = inclusionRatio;

                    if storeBlocks
                        imageBlock = I( ...
                            r:r + blockHeight - 1, ...
                            c:c + blockWidth - 1, :);

                        extractedBlocks{end + 1, 1} = imageBlock;
                    end
                end
            end
        end
    end

    % Return selected block locations and mask coverage.
    blockTable = table( ...
        imageIndex, ...
        blockRows, ...
        blockCols, ...
        inclusionRatios, ...
        'VariableNames', ...
        {'ImageIndex', 'Row', 'Column', 'InclusionRatio'});
end
