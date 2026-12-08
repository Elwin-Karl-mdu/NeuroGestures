clear;
clc;
close all;

%% Add paths
addpath('Filtering');
addpath('Feature Extraction');



%% Load gesture
data = load('S1_M1_R1.mat');
emg = data.emg;
fs  = data.Fs;

%% Filtering
filteredEMG = filterEMG(emg, fs, [], "realtime");

%% Windowing
[windows, labels] = Windowing(filteredEMG, fs, data.movement);

%% Feature extraction
thresholdZC = 1e-6;
thresholdSSC = 1e-6;

numWindows = numel(windows);

for i = 1:numWindows
    x = windows{i};

    features(i, :) = ExtractFeatures(x, thresholdZC, thresholdSSC);
end

%% Feature analysis
featureMin = min(features, [], 1);
featureMax = max(features, [], 1);
featureMean = mean(features, 1);
featureStd = std(features, 0, 1);

featureStats = table(featureMin', featureMax', ...
    featureMean', featureStd', ...
    'VariableNames', {'Min', 'Max', 'Mean', 'Std'});

disp(featureStats);

