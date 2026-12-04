%% Reduce NinaPro dataset

clear;
clc;

%% Settings

inputFolder = 'Raw_dataset';
outputFolder = 'Reduced_dataset';

Fs = 2000;
channels = [9 10];

%% Create output folder

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% Find dataset files from Exersice B

files = dir(fullfile(inputFolder, '**', '*_E1_*.mat'));

fprintf('Found %d files.\n', length(files));

%% Process dataset

for i = 1:length(files)

    % Get input file path
    inputFile = fullfile(files(i).folder, files(i).name);

    % Load relevant variables
    data = load(inputFile, ...
        'subject', ...
        'exercise', ...
        'emg', ...
        'stimulus', ...
        'restimulus', ...
        'repetition', ...
        'rerepetition');

    % Select EMG channels
    data.emg = data.emg(:, channels);

    % Add sampling frequency and channel information
    data.Fs = Fs;
    data.channels = channels;

    % Generate output filename
    [~, name, ~] = fileparts(files(i).name);

    outputFile = fullfile(outputFolder, ...
        [name '_reduced.mat']);

    % Save reduced dataset
    save(outputFile, '-struct', 'data');

    % Print progress
    fprintf('[%d/%d] Processed: %s\n', ...
        i, length(files), files(i).name);

end

%% Finished

fprintf('\nDataset reduction completed!\n');
fprintf('Total files processed: %d\n', length(files));