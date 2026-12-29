%% Create arrays of normal and tumor images
% Load normal and tumor training images into separate cell arrays.
% Each cell contains one image read from disk.

clear;
clc;
close all;

%% 1. Define input directories

% Replace these paths with the folders containing your images.
trainNormalDir = 'path_to_normal_images';
trainTumorDir  = 'path_to_tumor_images';

% Check that both directories exist.
if ~isfolder(trainNormalDir)
    error('Normal-image directory does not exist: %s', trainNormalDir);
end

if ~isfolder(trainTumorDir)
    error('Tumor-image directory does not exist: %s', trainTumorDir);
end

%% 2. Find normal and tumor image files

% Use the following filename patterns.
normalDirListing = dir(fullfile(trainNormalDir, 'normal*'));
tumorDirListing  = dir(fullfile(trainTumorDir, 'tumor*'));

%% 3. Remove folders from the file listings

normalDirListing = normalDirListing(~[normalDirListing.isdir]);
tumorDirListing  = tumorDirListing(~[tumorDirListing.isdir]);

% Stop if no files match either pattern.
if isempty(normalDirListing)
    warning('No normal image files matching "normal*" were found.');
end

if isempty(tumorDirListing)
    warning('No tumor image files matching "tumor*" were found.');
end

%% 4. Build full file paths

normalFilenames = fullfile( ...
    {normalDirListing.folder}, ...
    {normalDirListing.name});

tumorFilenames = fullfile( ...
    {tumorDirListing.folder}, ...
    {tumorDirListing.name});

% Convert path lists to column cell arrays.
normalFilenames = normalFilenames(:);
tumorFilenames  = tumorFilenames(:);

%% 5. Read normal images

normalImages = cell(numel(normalFilenames), 1);

for k = 1:numel(normalFilenames)
    try
        normalImages{k} = imread(normalFilenames{k});
    catch ME
        error('Could not read normal image "%s": %s', ...
            normalFilenames{k}, ME.message);
    end
end

%% 6. Read tumor images

tumorImages = cell(numel(tumorFilenames), 1);

for k = 1:numel(tumorFilenames)
    try
        tumorImages{k} = imread(tumorFilenames{k});
    catch ME
        error('Could not read tumor image "%s": %s', ...
            tumorFilenames{k}, ME.message);
    end
end

%% 7. Display the number of loaded images

fprintf('Number of normal images: %d\n', numel(normalImages));
fprintf('Number of tumor images:  %d\n', numel(tumorImages));

%% 8. Display the first normal image, if available

if ~isempty(normalImages)
    figure('Name', 'First Normal Image', 'Color', 'w');
    imshow(normalImages{1});
    title('First Normal Image', 'Interpreter', 'none');
end

%% 9. Display the first tumor image, if available

if ~isempty(tumorImages)
    figure('Name', 'First Tumor Image', 'Color', 'w');
    imshow(tumorImages{1});
    title('First Tumor Image', 'Interpreter', 'none');
end

%% 10. Optional: save the loaded image arrays

% Uncomment this section to save the image arrays and their file paths.
% save('Normal_Tumor_Image_Arrays.mat', ...
%     'normalImages', 'tumorImages', ...
%     'normalFilenames', 'tumorFilenames', '-v7.3');
