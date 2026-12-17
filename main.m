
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

    %% FILTERING

    if ~exist(filteredFolder, 'dir')
        mkdir(filteredFolder);
    end

    files = dir(fullfile(inputFolder, '*_E1_A1_reduced.mat'));

    for i = 1:length(files)

        data = load(fullfile(files(i).folder, files(i).name));

        data.emg = filterEMG( ...
            double(data.emg), fs, [], "realtime");

        save(fullfile(filteredFolder, files(i).name), ...
            '-struct', 'data');

        fprintf('Filtered %d/%d subjects\n', ...
            i, length(files));

    end

    %% SEGMENTATION

    [totalActive, totalRest] = segment_dataset( ...
        filteredFolder, outputFolder);

    fprintf('Active segments: %d\n', totalActive);
    fprintf('Rest segments: %d\n', totalRest);

    %% FIND SEGMENTED FILES

    files = dir(fullfile(outputFolder, '**', '*.mat'));

    %% INITIALIZE TRAINING DATA

    allFeatures = [];
    allLabels = [];

    %% PROCESS ALL SEGMENTS

    for fileIdx = 1:length(files)

        % Load segment
        data = load(fullfile(files(fileIdx).folder, ...
            files(fileIdx).name));

        emg = data.signal;
        fs = data.Fs;
        gesture = data.label;

        % Windowing
        [windows, labels] = Windowing(emg, fs, gesture);

        % Feature extraction
        numWindows = numel(windows);
        features = zeros(numWindows, 10);

        for i = 1:numWindows

            x = windows{i};

            features(i,:) = ExtractFeatures( ...
                x, thresholdZC, thresholdSSC);

        end

        % Collect features and labels
        allFeatures = [allFeatures; features];
        allLabels = [allLabels; labels(:)];

    end

    %% VERIFY TRAINING DATA

    disp('Training data dimensions:');
    disp(size(allFeatures));
    disp(size(allLabels));

    disp('Available labels:');
    disp(unique(allLabels));

    tabulate(allLabels);

    fprintf('Contains NaN: %d\n', any(isnan(allFeatures(:))));
    fprintf('Contains Inf: %d\n', any(isinf(allFeatures(:))));

    disp('Feature standard deviations:');
    disp(std(allFeatures, 0, 1));

    disp('Zero values per feature:');
    disp(sum(allFeatures == 0, 1));

    %% AI TRAINING

   % model = Train_AI(allFeatures, allLabels);

    %fprintf('Training completed.\n');

%else

    %error('Unknown mode. Choose "train" or "live".');

%end
