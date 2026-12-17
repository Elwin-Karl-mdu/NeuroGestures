clc;
clear;
close all;

%% FILE PATHS
inputFile = 'C:\Users\Emil\Shimmer Recordings\2026-12-15_10.51.08_SecondTest_PC_Session1\SecondTest_Session1_Shimmer_9C65_Calibrated_PC.mat';

outputFolder = 'C:\Users\Emil\OneDrive - Mälardalens universitet\Desktop\EMG Project\Segmented_shimmer_SecondTest';
%% CHECK FILES AND FOLDERS

if ~isfile(inputFile)
    error('Could not find the input MAT-file. Check the path.');
end

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end
% Add the folder containing this script and its functions
scriptFolder = fileparts(mfilename('fullpath'));
addpath(scriptFolder);
if ~isfile('segment_shimmer.m') || ~isfile('filterEMG.m')
    error('Make sure both function files are in the MATLAB Current Folder.');
end

%% STEP 1: SEGMENT SHIMMER DATA
fprintf('Segmenting Shimmer data...\n');

[totalActive, totalRest] = segment_shimmer(inputFile, outputFolder);

fprintf('Segmentation complete!\n');
fprintf('Active segments: %d\n', totalActive);
fprintf('Rest segments: %d\n', totalRest);