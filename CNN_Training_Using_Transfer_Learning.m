%% CNN TRAINING USING TRANSFER LEARNING
% Classification of normal and tumor histopathological images
%
% Required variables:
%   net             : pretrained CNN
%   dsTrainLabeled  : labeled training datastore
%   dsValLabeled    : labeled validation datastore
%   dataDir         : project directory

clearvars -except net dsTrainLabeled dsValLabeled dataDir
clc;

%% 1. Define output directories

checkpointsDir = fullfile(dataDir, 'checkpoints');

if ~isfolder(checkpointsDir)
    mkdir(checkpointsDir);
end

%% 2. Define classification parameters

classNames = categorical(["Normal"; "Tumor"]);

numClasses = numel(classNames);

%% 3. Convert pretrained network into a layer graph

if isa(net, 'SeriesNetwork')
    lgraph = layerGraph(net.Layers);

elseif isa(net, 'DAGNetwork')
    lgraph = layerGraph(net);

elseif isa(net, 'nnet.cnn.LayerGraph')
    lgraph = net;

else
    error('Unsupported network type.');
end

%% 4. Identify final classification layers

layers = lgraph.Layers;

fcLayerName = '';
classificationLayerName = '';

for k = 1:numel(layers)

    if isa(layers(k), ...
            'nnet.cnn.layer.FullyConnectedLayer')

        fcLayerName = layers(k).Name;

    elseif isa(layers(k), ...
            'nnet.cnn.layer.ClassificationOutputLayer')

        classificationLayerName = layers(k).Name;
    end
end

if isempty(fcLayerName) || isempty(classificationLayerName)
    error(['The network must contain a fully connected layer ' ...
           'and a classification output layer.']);
end

%% 5. Replace the classification head

newFCLayer = fullyConnectedLayer(numClasses, ...
    'Name', 'fc_new', ...
    'WeightLearnRateFactor', 10, ...
    'BiasLearnRateFactor', 10);

newClassificationLayer = classificationLayer( ...
    'Name', classificationLayerName);

lgraph = replaceLayer( ...
    lgraph, fcLayerName, newFCLayer);

lgraph = replaceLayer( ...
    lgraph, classificationLayerName, newClassificationLayer);

%% 6. Define training options

options = trainingOptions('adam', ...
    'ExecutionEnvironment', 'auto', ...
    'MaxEpochs', 30, ...
    'MiniBatchSize', 64, ...
    'InitialLearnRate', 1e-4, ...
    'Shuffle', 'every-epoch', ...
    'ValidationData', dsValLabeled, ...
    'ValidationFrequency', 50, ...
    'Verbose', true, ...
    'Plots', 'training-progress', ...
    'CheckpointPath', checkpointsDir);

%% 7. Train the CNN

fprintf('\nStarting CNN training...\n');

trainedNet = trainNetwork( ...
    dsTrainLabeled, ...
    lgraph, ...
    options);

fprintf('\nCNN training completed.\n');

%% 8. Save trained network

modelDateTime = string(datetime('now', ...
    'Format', 'yyyy-MM-dd-HH-mm-ss'));

modelFileName = fullfile(dataDir, ...
    "trainedCamelyonNet-" + modelDateTime + ".mat");

save(modelFileName, ...
    'trainedNet', ...
    'classNames', ...
    'options');

fprintf('\nTrained model saved to:\n%s\n', modelFileName);
