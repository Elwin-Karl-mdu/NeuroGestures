%% LOSO - Reduced feature experiment

clear;
clc;
close all;

rng(42);

%% Select electrode configuration

numChannels = 8;

%% Load saved features

filename = fullfile('AI_Results', ...
    sprintf('Features_%dch.mat', numChannels));

load(filename);

%% Calculate feature indices

n = numChannels;
p = n*(n-1)/2;

numBaseFeatures = 8*n + 7*p + 1;

% Individual channel features
MAVcols = 1:n;
RMScols = n+1:2*n;
WLcols  = 2*n+1:3*n;
ZCcols  = 3*n+1:4*n;
SSCcols = 4*n+1:5*n;

LogVarcols = 5*n+2*p+1:6*n+2*p;

LogEnergycol = 6*n+2*p+1;

MNFcols = 6*n+2*p+2:7*n+2*p+1;
MDFcols = 7*n+2*p+2:8*n+2*p+1;

%% Delta features

deltaMAVcols = numBaseFeatures+1: ...
               numBaseFeatures+n;

deltaWLcols = numBaseFeatures+n+1: ...
              numBaseFeatures+2*n;

deltaEnergycol = numBaseFeatures+2*n+p+1;

%% Select features

keepCols = [MAVcols, RMScols, WLcols, ...
            ZCcols, SSCcols, LogVarcols, ...
            LogEnergycol, MNFcols, MDFcols, ...
            deltaMAVcols, deltaWLcols, ...
            deltaEnergycol];

reducedFeatures = allFeatures(:, keepCols);

%% Verify feature reduction

fprintf('Channels: %d\n', numChannels);
fprintf('Original features: %d\n', size(allFeatures,2));
fprintf('Reduced features: %d\n', size(reducedFeatures,2));
fprintf('Windows: %d\n', size(reducedFeatures,1));
fprintf('Subjects: %d\n', numel(unique(allSubjects)));

assert(size(allFeatures,2) == numBaseFeatures+2*n+p+1);
assert(size(reducedFeatures,2) == 10*n+2);
assert(all(isfinite(reducedFeatures(:))));

%% Save command window output

logFile = fullfile('AI_Results', ...
    sprintf('LOSO_%dch_reduced_results.txt', numChannels));

diary(logFile);

%% LOSO training

LOSO(reducedFeatures, allLabels, allSubjects, fs, ...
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