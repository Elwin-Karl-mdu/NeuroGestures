
clear;
clc;

%% Paths
projectFolder = ...
    'C:\Users\Emil\OneDrive - Mälardalens universitet\Desktop\EMG Project';

addpath(fullfile(projectFolder, 'NeuroGestures', 'Filtering'));
addpath(fullfile(projectFolder, 'NeuroGestures', 'Feature Extraction'));

%% Test settings
fs = 2048;
duration = 3;

t = (0:1/fs:duration-1/fs)';

% Artificial two-channel EMG-like test signal
rawEMG = 0.01 * randn(length(t), 2);

% Add a stronger signal during the middle of the recording
active = t >= 1 & t < 2;

rawEMG(active, 1) = rawEMG(active, 1) + ...
    0.03 * randn(sum(active), 1);

rawEMG(active, 2) = rawEMG(active, 2) + ...
    0.03 * randn(sum(active), 1);

%% Simulate incoming chunks
chunkSize = 100;
state = [];

allFeatures = [];

for i = 1:chunkSize:length(rawEMG)

    lastIndex = min(i + chunkSize - 1, length(rawEMG));

    chunk = rawEMG(i:lastIndex, :);

    [newFeatures, state] = ...
        processEMGChunk(chunk, fs, state);

    allFeatures = [allFeatures; newFeatures];
end

%% Display results
fprintf('Processing test completed.\n');
fprintf('Number of feature windows: %d\n', size(allFeatures, 1));
fprintf('Features per window: %d\n', size(allFeatures, 2));

disp('First feature row:');
disp(allFeatures(1, :));


%% Test different chunk sizes

chunkSizes = [50, 100, 256, 512];

for c = 1:length(chunkSizes)

    chunkSize = chunkSizes(c);
    state = [];
    testFeatures = [];

    for i = 1:chunkSize:length(rawEMG)

        lastIndex = min(i + chunkSize - 1, length(rawEMG));
        chunk = rawEMG(i:lastIndex, :);

        [newFeatures, state] = ...
            processEMGChunk(chunk, fs, state);

        testFeatures = [testFeatures; newFeatures];
    end

    fprintf('Chunk size %d: %d windows\n', ...
        chunkSize, size(testFeatures, 1));

    if c == 1
        referenceFeatures = testFeatures;
    else
        difference = max(abs( ...
            referenceFeatures(:) - testFeatures(:)));

        fprintf('Maximum feature difference: %.12g\n', ...
            difference);
    end
end

