clear;
clc;
close all;

fs = 2000;

%% Add paths
addpath('Filtering');
addpath('Feature Extraction');



%% Load gesture
data = load('S1_M1_R1.mat');
emg = data.emg;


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

%% AI training
model = Train_AI(features, labels);


