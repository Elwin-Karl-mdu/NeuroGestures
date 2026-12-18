%% Diskusison main
clear;
clc;
close all;

fs = 2000;

%% Add paths
addpath('Filtering');
addpath('Feature Extraction');

%% Settings
fs = 2000;

inputFolder = 'Reduced_dataset_12ch';
filteredFolder = 'Filtered_dataset_12ch';
outputFolder = 'Segmented_Filtered_12ch';

channels = [9 10]; % Armband electrodes

numChannels = numel(channels);
numPairs = numChannels*(numChannels-1)/2;

numFeatures = 8*numChannels + 7*numPairs + 1;
numDeltaFeatures = 2*numChannels + numPairs + 1;

thresholdZC = 1e-6;
thresholdSSC = 1e-6;

%% Filtering

if ~exist(filteredFolder, 'dir')
    mkdir(filteredFolder);
end

files = dir(fullfile(inputFolder, '*_E1_A1_reduced.mat'));

for i = 1:length(files)

    data = load(fullfile(files(i).folder, files(i).name));

    data.emg = filterEMG(double(data.emg), fs, [], "realtime");

    save(fullfile(filteredFolder, files(i).name), '-struct', 'data');

    fprintf('Filtered %d/%d subjects\n', i, length(files));

end

%% Segmentation

[totalActive, totalRest] = segment_dataset_diskussion( ...
    filteredFolder, outputFolder);

%% Find segmented files
files = dir(fullfile(outputFolder, '**', '*.mat'));
%% Initialize training data
allFeatures = [];
allLabels = [];
allTypes = strings(0,1);
allSubjects = strings(0,1);

%% Process all segments
for fileIdx = 1:length(files)

    %% Load segment
    data = load(fullfile(files(fileIdx).folder, ...
        files(fileIdx).name));

    emg = data.signal(:, channels);
    fs = data.Fs;
    gesture = data.label;
    type = data.type;

    %% Windowing
    [windows, labels] = Windowing(emg, fs, gesture, type);

   %% Feature extraction

    numWindows = numel(windows);
    if numWindows == 0
        continue;
    end
    features = zeros(numWindows, numFeatures);
    
    for i = 1:numWindows
    
        x = windows{i};
    
        features(i, :) = ExtractFeatures_diskussion( ...
            x, thresholdZC, thresholdSSC, fs);
    
    end
    
    %% Delta features
    
    features = AddDeltaFeatures_diskussion( ...
        features, numChannels);
    %% Collect features and labels
    allFeatures = [allFeatures; features];
    allLabels = [allLabels; labels(:)];
    allTypes = [allTypes; repmat(type, numWindows, 1)];
    allSubjects = [allSubjects; ...
    repmat(string(data.subject), numWindows, 1)];

    if mod(fileIdx, 50) == 0 || fileIdx == length(files)

    fprintf('Processed %d/%d segments (%.1f %%)\n', ...
        fileIdx, length(files), ...
        100*fileIdx/length(files));

    end
end

%% Verify training data
disp(size(allFeatures));
disp(size(allLabels));

disp(unique(allLabels));

tabulate(allLabels);

any(isnan(allFeatures(:)))
any(isinf(allFeatures(:)))

fprintf('Number of windows: %d\n', size(allFeatures, 1));

fprintf('Expected features: %d\n', ...
    numFeatures + numDeltaFeatures);

fprintf('Actual features: %d\n', size(allFeatures, 2));

fprintf('Constant feature columns: %d\n', ...
    sum(std(allFeatures, 0, 1) == 0));

fprintf('NaN values: %d\n', sum(isnan(allFeatures(:))));

fprintf('Inf values: %d\n', sum(isinf(allFeatures(:))));
%% Save extracted features

if ~exist('AI_Results', 'dir')
    mkdir('AI_Results');
end

filename = fullfile('AI_Results', ...
    sprintf('Features_%dch.mat', numChannels));

save(filename, ...
    'allFeatures', ...
    'allLabels', ...
    'allTypes', ...
    'allSubjects', ...
    'channels', ...
    'fs', ...
    '-v7.3');

fprintf('Features saved to %s\n', filename);

%% AI training
%[model, results] = Train_AI(allFeatures, allLabels, allTypes, "Filtered");
%% LOSO Test
%{
LOSO(allFeatures, allLabels, allSubjects, fs, ...
    'NormMethod', 'meanstd', ...
    'CostPower', 0, ...
    'NumTrees', 100, ...
    'MinLeafSize', 10, ...
    'VoteWindow', 3, ...
    'TrimEdges', 2, ...
    'RestThreshold', 0, ...
    'ThresholdZC', thresholdZC, ...
    'ThresholdSSC', thresholdSSC, ...
    'SaveFinalModel', 'emgModel.mat');
%}