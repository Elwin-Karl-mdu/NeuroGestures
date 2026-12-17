
clear;
clc;
close all;

%% =========================================================
%  MODE SELECTION
% ==========================================================

mode = "live";       % "train" or "live"

%% =========================================================
%  ADD PATHS
% ==========================================================

scriptFolder = fileparts(mfilename('fullpath'));

addpath(fullfile(scriptFolder, 'Filtering'));
addpath(fullfile(scriptFolder, 'Feature Extraction'));

%% =========================================================
%  LIVE MODE
% ==========================================================

if mode == "live"

    fprintf('Starting live Shimmer mode...\n');

    liveShimmer;

%% =========================================================
%  TRAINING MODE
% ==========================================================

elseif mode == "train"

    fprintf('Starting NinaPro training pipeline...\n');

    %% SETTINGS

    fs = 2000;

    inputFolder = fullfile(scriptFolder, 'Reduced_dataset');
    filteredFolder = fullfile(scriptFolder, 'Filtered_dataset');
    outputFolder = fullfile(scriptFolder, 'Segmented_Filtered');

    thresholdZC = 0.01;
    thresholdSSC = 0.01;

%% Find segmented files
files = dir(fullfile(outputFolder, '**', '*.mat'));
%% Initialize training data
allFeatures = [];
allLabels = [];
allTypes = strings(0,1);
allSubjects = strings(0,1);

    files = dir(fullfile(inputFolder, '*_E1_A1_reduced.mat'));

    for i = 1:length(files)

    emg = data.signal;
    fs = data.Fs;
    gesture = data.label;
    type = data.type;

    %% Windowing
    [windows, labels] = Windowing(emg, fs, gesture, type);

    %% Feature extraction
    numWindows = numel(windows);
    features = zeros(numWindows, 24);

    for i = 1:numWindows

        x = windows{i};

        features(i, :) = ExtractFeatures( ...
            x, thresholdZC, thresholdSSC, fs);

    end
    % Efter att features (numWindows x 19) har beräknats för aktuell person/fil:
    features = AddDeltaFeatures(features);   % Nu [numWindows x 30]
    %% Collect features and labels
    allFeatures = [allFeatures; features];
    allLabels = [allLabels; labels(:)];
    allTypes = [allTypes; repmat(type, numWindows, 1)];
    allSubjects = [allSubjects; ...
    repmat(string(data.subject), numWindows, 1)];

    [totalActive, totalRest] = segment_dataset( ...
        filteredFolder, outputFolder);

    fprintf('Active segments: %d\n', totalActive);
    fprintf('Rest segments: %d\n', totalRest);

    %% FIND SEGMENTED FILES

    files = dir(fullfile(outputFolder, '**', '*.mat'));

    %% INITIALIZE TRAINING DATA

    allFeatures = [];
    allLabels = [];

%% AI training
%[model, results] = Train_AI(allFeatures, allLabels, allTypes, "Filtered");
%% LOSO Test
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
