%% LOSO - Discussion experiment

clear;
clc;
close all;

rng(42);

%% Select electrode configuration

numChannels = 2;

%% Load saved features

filename = fullfile('AI_Results', ...
    sprintf('Features_%dch.mat', numChannels));

load(filename);

fprintf('Channels: %d\n', numChannels);
fprintf('Features: %d\n', size(allFeatures, 2));
fprintf('Windows: %d\n', size(allFeatures, 1));
fprintf('Subjects: %d\n', numel(unique(allSubjects)));

%% Save command window output

logFile = fullfile('AI_Results', ...
    sprintf('LOSO_%dch_results.txt', numChannels));

diary(logFile);

%% LOSO training

LOSO(allFeatures, allLabels, allSubjects, fs, ...
    'NormMethod', 'meanstd', ...
    'CostPower', 0, ...
    'NumTrees', 100, ...
    'MinLeafSize', 10, ...
    'VoteWindow', 3, ...
    'TrimEdges', 2, ...
    'RestThreshold', 0, ...
    'ThresholdZC', 1e-6, ...
    'ThresholdSSC', 1e-6, ...
    'SaveFinalModel', '');

diary off;