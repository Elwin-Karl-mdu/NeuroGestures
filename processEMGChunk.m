
function [features, state] = processEMGChunk(rawChunk, fs, state)
% PROCESSEMGCHUNK
% Processes incoming two-channel EMG data for live classification.
%
% Input:
%   rawChunk - New EMG samples, samples x 2
%   fs       - Sampling frequency
%   state    - Persistent processing state
%
% Output:
%   features - N x 10 feature matrix
%   state    - Updated state for the next incoming chunk

    %% Settings
    WindowDuration = 0.2;
    Overlap = 0.5;

    kZC = 0.01;
    kSSC = 0.01;

    windowSize = round(WindowDuration * fs);
    stepSize = round(windowSize * (1 - Overlap));

    %% Initialize state on first call
    if nargin < 3 || isempty(state)
        state.filterState = [];
        state.buffer = zeros(0, 2);
    end

    %% Validate input
    if size(rawChunk, 2) ~= 2
        error('Expected EMG data with exactly two channels.');
    end

    %% Filter incoming samples
    [filteredChunk, state.filterState] = ...
        filterEMG(rawChunk, fs, state.filterState, "realtime");

    %% Add filtered samples to rolling buffer
    state.buffer = [state.buffer; filteredChunk];

    %% Extract features from completed windows
    features = zeros(0, 10);

    while size(state.buffer, 1) >= windowSize

        currentWindow = state.buffer(1:windowSize, :);

        currentFeatures = ExtractFeatures( ...
            currentWindow, kZC, kSSC);

        features(end+1, :) = currentFeatures;

        % Advance by 50%, retaining the overlap
        state.buffer(1:stepSize, :) = [];
    end
end
